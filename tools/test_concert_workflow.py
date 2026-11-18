"""End-to-end checks against a dedicated QA database and a running backend.

CONCERT_TEST_DB must start with cinema_concert_qa_. Never runs against DB.
Uses Python standard library and the installed mysql client only.
"""
import concurrent.futures
import datetime as dt
import json
import os
import subprocess
import urllib.error
import urllib.parse
import urllib.request

BASE = os.environ.get('CONCERT_TEST_URL', 'http://127.0.0.1:18080/api')
DATABASE = os.environ['CONCERT_TEST_DB']
assert DATABASE.startswith('cinema_concert_qa_') and DATABASE.replace('_', '').isalnum()
MYSQL = os.environ.get('MYSQL_EXE', 'D:/MySQL/MySQL Server 8.0/bin/mysql.exe')
checks = []
def sql(statement):
    out = subprocess.run([MYSQL, '-uroot', '-h127.0.0.1', '--default-character-set=utf8mb4', '-N', DATABASE], input=statement, text=True, encoding='utf-8', capture_output=True, check=True)
    return out.stdout.strip()
def call(method, path, body=None, token=None):
    headers = {'Content-Type': 'application/json'}
    if token: headers['Authorization'] = 'Bearer ' + token
    req = urllib.request.Request(BASE + path, data=None if body is None else json.dumps(body).encode(), method=method, headers=headers)
    try:
        with urllib.request.urlopen(req, timeout=30) as response: return json.load(response)
    except urllib.error.HTTPError as e: return json.load(e)
def ok(result, label):
    assert result['code'] == 200, (label, result)
    checks.append(label)
    return result.get('data')
def denied(result, label):
    assert result['code'] != 200, (label, result)
    checks.append(label)
def user(name):
    ok(call('POST', '/auth/register', {'username': name, 'password': 'qa-password'}), 'register '+name)
    data = ok(call('POST', '/auth/login', {'username': name, 'password': 'qa-password', 'role': 'user'}), 'login '+name)
    return data['token'], data['user']['id']
stamp = dt.datetime.now().strftime('%H%M%S%f')
owner, owner_id = user('owner_'+stamp)
team, team_id = user('team_'+stamp)
buyer, buyer_id = user('buyer_'+stamp)
stranger, stranger_id = user('other_'+stamp)
sql("INSERT INTO `user`(username,password,role,status,balance,points) VALUES('qa_admin_"+stamp+"','qa-password','admin',1,0,0)")
admin = ok(call('POST', '/auth/login', {'username': 'qa_admin_'+stamp, 'password': 'qa-password', 'role': 'admin'}), 'admin login')['token']
agency_body = {'name': 'QA Live Company', 'licenseNo': 'QA-'+stamp, 'contactName': 'QA', 'contactPhone': '000-0000'}
agency = ok(call('POST', '/concerts/workspace/agencies', agency_body, owner), 'submit agency')
denied(call('POST', f'/concerts/workspace/agencies/{agency}/artists', {'name': 'QA Artist'}, owner), 'pending agency cannot create artist')
denied(call('POST', f'/concerts/workspace/agencies/{agency}/review', {'approved': True}, stranger), 'non-admin review denied')
denied(call('POST', f'/concerts/workspace/agencies/{agency}/review', {'approved': False, 'note': ''}, admin), 'rejection requires note')
ok(call('POST', f'/concerts/workspace/agencies/{agency}/review', {'approved': False, 'note': 'Please complete information'}, admin), 'reject application')
ok(call('POST', '/concerts/workspace/agencies', agency_body, owner), 'resubmit rejected application')
ok(call('POST', f'/concerts/workspace/agencies/{agency}/review', {'approved': True, 'note': 'Approved'}, admin), 'approve agency')
denied(call('POST', f'/concerts/workspace/agencies/{agency}/review', {'approved': True}, admin), 'repeat review rejected')
artist = ok(call('POST', f'/concerts/workspace/agencies/{agency}/artists', {'name': 'QA Artist', 'introduction': 'test'}, owner), 'create artist')
denied(call('POST', f'/concerts/workspace/artists/{artist}/members', {'username': 'team_'+stamp}, stranger), 'only owner grants team')
ok(call('POST', f'/concerts/workspace/artists/{artist}/members', {'username': 'team_'+stamp}, owner), 'authorize team')
event_body = {'artistId': artist, 'title': 'QA Live '+stamp, 'description': 'QA concert', 'posterUrl': ''}
denied(call('POST', '/concerts/workspace/events', event_body, stranger), 'unauthorized event creation denied')
event = ok(call('POST', '/concerts/workspace/events', event_body, team), 'authorized team creates event')
denied(call('GET', f'/concerts/{event}'), 'draft invisible publicly')
denied(call('POST', f'/concerts/workspace/events/{event}/status', {'status': 'PUBLISHED'}, team), 'cannot publish without sessions')
now = dt.datetime.now()
fmt = lambda value: value.isoformat(timespec='seconds')
session_body = {'city': '济南', 'venue': 'QA Live Hall', 'showTime': fmt(now+dt.timedelta(days=3)), 'saleStart': fmt(now-dt.timedelta(days=1)), 'saleEnd': fmt(now+dt.timedelta(days=2)), 'status': 'OPEN'}
bad_session = dict(session_body, saleEnd=fmt(now+dt.timedelta(days=4)))
denied(call('POST', f'/concerts/workspace/events/{event}/sessions', bad_session, team), 'sale end after show rejected')
session = ok(call('POST', f'/concerts/workspace/events/{event}/sessions', session_body, team), 'create session')
denied(call('POST', f'/concerts/workspace/sessions/{session}/tiers', {'name': 'bad', 'price': -1, 'capacity': 1}, team), 'invalid ticket price rejected')
tier_body = {'name': 'Standard', 'price': 80, 'capacity': 20}
tier = ok(call('POST', f'/concerts/workspace/sessions/{session}/tiers', tier_body, team), 'create ticket tier')
ok(call('POST', f'/concerts/workspace/events/{event}/status', {'status': 'PUBLISHED'}, team), 'publish concert')
detail = ok(call('GET', f'/concerts/{event}'), 'public concert detail')
assert detail['sessions'][0]['tiers'][0]['remaining'] == 20
ok(call('DELETE', f'/concerts/workspace/artists/{artist}/members/{team_id}', token=owner), 'revoke team')
denied(call('PUT', f'/concerts/workspace/events/{event}', event_body, team), 'revoked team cannot edit')
ok(call('POST', f'/concerts/workspace/artists/{artist}/members', {'username': 'team_'+stamp}, owner), 'restore team grant')
def create(t=tier, quantity=1): return call('POST', '/orders', {'orderType': 'CONCERT', 'ticketTierId': t, 'quantity': quantity}, buyer)
denied(create(quantity=7), 'purchase limit enforced')
order = ok(create(), 'create concert order')
assert order['orderType'] == 'CONCERT' and order['totalPrice'] == 80
denied(call('POST', f"/orders/{order['id']}/pay", {'paymentMethod': 'ALIPAY'}, stranger), 'cannot pay other users order')
denied(call('PUT', f'/concerts/workspace/tiers/{tier}', dict(tier_body, capacity=0), team), 'capacity cannot become invalid')
denied(call('PUT', f'/concerts/workspace/tiers/{tier}', dict(tier_body, price=90), team), 'sold tier price immutable')
denied(call('PUT', f'/concerts/workspace/sessions/{session}', dict(session_body, venue='changed'), team), 'ordered session venue immutable')
ok(call('POST', f"/orders/{order['id']}/cancel", {}, buyer), 'cancel releases inventory')
assert sql(f'SELECT remaining FROM concert_ticket_tier WHERE id={tier}') == '20'
denied(call('POST', f"/orders/{order['id']}/cancel", {}, buyer), 'repeat cancellation rejected')
order = ok(create(quantity=2), 'reserve two tickets')
denied(call('POST', f"/orders/{order['id']}/pay", {'paymentMethod': 'WALLET'}, buyer), 'insufficient balance rolls back')
assert sql(f'SELECT balance FROM `user` WHERE id={buyer_id}') == '100.00'
ok(call('POST', f"/orders/{order['id']}/cancel", {}, buyer), 'cancel unpaid expensive order')
coupon = sql(f"INSERT INTO coupon(user_id,name,amount,min_amount,expire_time,status) VALUES({buyer_id},'QA Coupon',10,50,CURDATE()+INTERVAL 1 DAY,0); SELECT LAST_INSERT_ID();")
order = ok(create(), 'reserve for coupon payment')
paid = ok(call('POST', f"/orders/{order['id']}/pay", {'paymentMethod': 'WALLET', 'couponId': int(coupon)}, buyer), 'shared wallet and coupon payment')
assert paid['totalPrice'] == 70 and paid['discountAmount'] == 10
assert sql(f'SELECT balance FROM `user` WHERE id={buyer_id}') == '30.00'
denied(call('POST', f"/orders/{order['id']}/pay", {'paymentMethod': 'WALLET'}, buyer), 'repeat payment rejected')
denied(call('POST', f"/orders/{order['id']}/refund-items", {'itemIds': [1]}, buyer), 'concert partial refund rejected')
ok(call('POST', f"/orders/{order['id']}/refund", {}, buyer), 'full refund restores wallet and inventory')
assert sql(f'SELECT balance FROM `user` WHERE id={buyer_id}') == '100.00'
assert sql(f'SELECT remaining FROM concert_ticket_tier WHERE id={tier}') == '20'
assert sql(f'SELECT status FROM coupon WHERE id={coupon}') == '1'
denied(call('POST', f"/orders/{order['id']}/refund", {}, buyer), 'repeat refund rejected')
order = ok(create(), 'reserve for expiration')
sql(f"UPDATE orders SET expire_time=NOW()-INTERVAL 1 SECOND WHERE id={order['id']}")
denied(call('POST', f"/orders/{order['id']}/pay", {'paymentMethod': 'ALIPAY'}, buyer), 'expired payment denied')
listed = ok(call('GET', '/orders/my', token=buyer), 'mixed order list triggers expiration')
assert next(o for o in listed if o['id']==order['id'])['status'] == 2
assert sql(f'SELECT remaining FROM concert_ticket_tier WHERE id={tier}') == '20'
small = ok(call('POST', f'/concerts/workspace/sessions/{session}/tiers', {'name': 'Limited', 'price': 20, 'capacity': 2}, team), 'create limited tier')
with concurrent.futures.ThreadPoolExecutor(max_workers=8) as pool:
    attempts = list(pool.map(lambda _: create(small), range(8)))
successes = [r['data'] for r in attempts if r['code']==200]
assert len(successes)==2, attempts
assert sql(f'SELECT remaining FROM concert_ticket_tier WHERE id={small}') == '0'
checks.append('concurrent reservations never oversell')
for o in successes: ok(call('POST', f"/orders/{o['id']}/cancel", {}, buyer), 'release concurrent hold')
assert sql(f'SELECT remaining FROM concert_ticket_tier WHERE id={small}') == '2'
concurrent_order = ok(create(small), 'reserve for concurrent payment')
with concurrent.futures.ThreadPoolExecutor(max_workers=2) as pool:
    paid_attempts = list(pool.map(lambda _: call('POST', f"/orders/{concurrent_order['id']}/pay", {'paymentMethod': 'WALLET'}, buyer), range(2)))
assert sum(r['code']==200 for r in paid_attempts)==1, paid_attempts
assert sql(f'SELECT balance FROM `user` WHERE id={buyer_id}') == '80.00'
checks.append('concurrent duplicate pay debits once')
ok(call('POST', f"/orders/{concurrent_order['id']}/refund", {}, buyer), 'refund concurrent payment')
assert sql(f'SELECT balance FROM `user` WHERE id={buyer_id}') == '100.00'
expired_coupon = sql(f"INSERT INTO coupon(user_id,name,amount,min_amount,expire_time,status) VALUES({buyer_id},'Expired',5,0,CURDATE()-INTERVAL 1 DAY,0); SELECT LAST_INSERT_ID();")
foreign_coupon = sql(f"INSERT INTO coupon(user_id,name,amount,min_amount,status) VALUES({stranger_id},'Other user',5,0,0); SELECT LAST_INSERT_ID();")
order = ok(create(small), 'reserve for invalid coupon checks')
denied(call('POST', f"/orders/{order['id']}/pay", {'paymentMethod':'ALIPAY','couponId':int(expired_coupon)}, buyer), 'expired coupon rejected')
denied(call('POST', f"/orders/{order['id']}/pay", {'paymentMethod':'ALIPAY','couponId':int(foreign_coupon)}, buyer), 'other users coupon rejected')
denied(call('POST', f"/orders/{order['id']}/pay", {'paymentMethod':'ALIPAY','couponId':int(coupon)}, buyer), 'used coupon cannot be reused')
ok(call('POST', f"/orders/{order['id']}/pay", {'paymentMethod':'ALIPAY'}, buyer), 'ordinary demonstration payment')
ok(call('POST', f"/orders/{order['id']}/refund", {}, buyer), 'ordinary demonstration refund')
assert sql(f'SELECT balance FROM `user` WHERE id={buyer_id}') == '100.00'
# Existing movie flow must still lock seats, pay, appear beside concert orders, and refund.
sql("UPDATE session SET show_time=NOW()+INTERVAL 5 DAY,status=1 WHERE id=1; UPDATE movie SET release_date=CURDATE()-INTERVAL 1 DAY,offline_date=CURDATE()+INTERVAL 10 DAY,status=1 WHERE id=(SELECT movie_id FROM session WHERE id=1);")
seat = int(sql('SELECT id FROM seat WHERE hall_id=(SELECT hall_id FROM session WHERE id=1) ORDER BY id LIMIT 1'))
movie = ok(call('POST', '/orders', {'sessionId':1,'seatIds':[seat]}, buyer), 'movie order regression')
denied(call('POST', '/orders', {'sessionId':1,'seatIds':[seat]}, stranger), 'movie duplicate seat still rejected')
ok(call('POST', f"/orders/{movie['id']}/pay", {'paymentMethod':'ALIPAY'}, buyer), 'movie payment regression')
mixed = ok(call('GET', '/orders/my', token=buyer), 'movie and concert orders returned together')
assert any(o['orderType']=='MOVIE' and o['id']==movie['id'] for o in mixed)
assert any(o['orderType']=='CONCERT' for o in mixed)
ok(call('POST', f"/orders/{movie['id']}/refund", {}, buyer), 'movie refund regression')
ok(call('POST', f'/concerts/workspace/events/{event}/status', {'status': 'CLOSED'}, team), 'close concert')
denied(create(), 'closed concert rejects new orders')
denied(call('GET', f'/concerts/{event}'), 'closed concert hidden publicly')
assert sql(f'SELECT COUNT(*) FROM wallet_transaction WHERE user_id={buyer_id}') == '4'
checks.append('wallet ledger matches two debits and two refunds')
free_seats=[int(v) for v in sql('SELECT id FROM seat WHERE hall_id=(SELECT hall_id FROM session WHERE id=1) ORDER BY id LIMIT 3').splitlines()]
held=ok(call('POST','/orders',{'sessionId':1,'seatIds':[free_seats[1]]},buyer),'hold one movie seat for rollback fixture')
orders_before=sql('SELECT COUNT(*) FROM orders')
denied(call('POST','/orders',{'sessionId':1,'seatIds':[free_seats[2],free_seats[1]]},stranger),'mixed free and occupied seats fail atomically')
assert sql('SELECT COUNT(*) FROM orders')==orders_before
assert sql(f'SELECT COUNT(*) FROM seat_reservation WHERE session_id=1 AND seat_id={free_seats[2]}')=='0'
checks.append('failed multi-seat order leaves no order, items or partial reservation')
ok(call('POST',f"/orders/{held['id']}/cancel",{},buyer),'release rollback fixture')
ok(call('PUT','/account/profile',{'realName':'QA','email':'qa@example.com','gender':'男','age':25},buyer),'complete profile for concurrent rewards')
tasks=ok(call('GET','/account/tasks',token=buyer),'load reward fixture')
profile_task=next(t for t in tasks if t['taskType']=='PROFILE_COMPLETE')
with concurrent.futures.ThreadPoolExecutor(max_workers=4) as pool:
    claims=list(pool.map(lambda _:call('POST',f"/account/tasks/{profile_task['id']}/complete",{},buyer),range(4)))
assert sum(r['code']==200 for r in claims)==1,claims
assert sql(f"SELECT COUNT(*) FROM coupon WHERE user_id={buyer_id} AND source_task_id={profile_task['id']}")=='1'
checks.append('concurrent reward claims issue exactly one coupon')
with concurrent.futures.ThreadPoolExecutor(max_workers=4) as pool:
    charges=list(pool.map(lambda _:call('POST','/account/wallet/recharge',{'amount':1,'paymentMethod':'WECHAT'},buyer),range(4)))
assert all(r['code']==200 for r in charges),charges
assert sql(f'SELECT balance FROM `user` WHERE id={buyer_id}')=='104.00'
assert sql(f"SELECT COUNT(*) FROM wallet_transaction WHERE user_id={buyer_id} AND transaction_type='RECHARGE'")=='4'
checks.append('concurrent recharge preserves balance and all ledger entries')
print(json.dumps({'passed': len(checks), 'checks': checks, 'database': DATABASE}, ensure_ascii=False, indent=2))
