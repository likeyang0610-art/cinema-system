"""HTTP-only black-box demo. Run against QA, without reading source or database.
CONCERT_TEST_URL defaults to the isolated backend on port 18080.
The QA fixture supplies public movie/concert sessions and active profile tasks.
"""
import datetime as dt
import json
import os
import urllib.request
import urllib.error

BASE=os.environ.get('CONCERT_TEST_URL','http://127.0.0.1:18080/api')
checks=[]
def call(method,path,body=None,token=None):
    headers={'Content-Type':'application/json'}
    if token: headers['Authorization']='Bearer '+token
    req=urllib.request.Request(BASE+path,data=None if body is None else json.dumps(body).encode(),method=method,headers=headers)
    try:
        with urllib.request.urlopen(req,timeout=30) as response:return json.load(response)
    except urllib.error.HTTPError as e:return json.load(e)
def ok(result,name):
    assert result['code']==200,(name,result)
    checks.append(name);return result.get('data')
def denied(result,name):
    assert result['code']!=200,(name,result)
    checks.append(name)
name='blackbox_'+dt.datetime.now().strftime('%H%M%S%f')
ok(call('POST','/auth/register',{'username':name,'password':'qa-password'}),'注册普通用户')
denied(call('POST','/auth/login',{'username':name,'password':'wrong','role':'user'}),'错误密码拒绝登录')
login=ok(call('POST','/auth/login',{'username':name,'password':'qa-password','role':'user'}),'正确凭证登录')
token=login['token']
denied(call('GET','/orders/my'),'未登录不能查询订单')
denied(call('GET','/admin/orders',token=token),'普通用户不能查询管理订单')
for amount in [0,-1,5001]:
    denied(call('POST','/account/wallet/recharge',{'amount':amount,'paymentMethod':'ALIPAY'},token),f'充值边界 {amount} 拒绝')
denied(call('POST','/account/wallet/recharge',{'amount':1,'paymentMethod':'OTHER'},token),'不支持的充值渠道拒绝')
ok(call('POST','/account/wallet/recharge',{'amount':1,'paymentMethod':'WECHAT'},token),'最低充值 1 元成功')
wallet=ok(call('GET','/account/wallet',token=token),'钱包查询')
assert float(wallet['balance'])==101
profile={'realName':'QA测试用户','email':'qa@example.com','gender':'男','age':25}
ok(call('PUT','/account/profile',profile,token),'完善个人资料')
tasks=ok(call('GET','/account/tasks',token=token),'查询可领取任务')
task=next(t for t in tasks if t['taskType']=='PROFILE_COMPLETE')
coupon=ok(call('POST',f"/account/tasks/{task['id']}/complete",{},token),'完成任务领取优惠券')
denied(call('POST',f"/account/tasks/{task['id']}/complete",{},token),'重复领取奖励被拒绝')
movies=ok(call('GET','/movies?status=1'),'查询上映影片')
if isinstance(movies,dict):movies=movies.get('records',[])
session=None
for movie in movies:
    candidates=ok(call('GET',f"/movies/{movie['id']}/sessions"),'查询电影场次')
    if candidates:session=candidates[0];break
assert session,'fixture has no purchasable movie session'
seat_map=ok(call('GET',f"/sessions/{session['id']}/seats"),'查询座位图')
sold=set(seat_map['soldSeatIds']); seat=next(s for s in seat_map['seats'] if s['id'] not in sold)
for seats in [[],[seat['id'],seat['id']],[-1]]:
    denied(call('POST','/orders',{'sessionId':session['id'],'seatIds':seats},token),f'无效座位输入 {seats}')
order=ok(call('POST','/orders',{'sessionId':session['id'],'seatIds':[seat['id']],'totalPrice':0.01},token),'电影选座下单')
assert float(order['totalPrice'])==float(seat_map['session']['price'])
checks.append('订单金额由服务端计算，忽略客户端伪造金额')
paid=ok(call('POST',f"/orders/{order['id']}/pay",{'paymentMethod':'WALLET','couponId':coupon['id']},token),'电影钱包与优惠券结算')
assert float(paid['totalPrice'])==max(0,float(order['originalPrice'])-float(coupon['amount']))
denied(call('POST',f"/orders/{order['id']}/pay",{'paymentMethod':'WALLET'},token),'电影重复支付拒绝')
ok(call('POST',f"/orders/{order['id']}/refund",{},token),'电影整单退票')
denied(call('POST',f"/orders/{order['id']}/refund",{},token),'电影重复退款拒绝')
events=ok(call('GET','/concerts'),'查询已发布演出')
assert events,'fixture has no published concert'
event=ok(call('GET',f"/concerts/{events[0]['id']}"),'查看演出详情')
tier=next(t for s in event['sessions'] for t in s['tiers'] if t['remaining']>0)
for count in [0,7]:denied(call('POST','/orders',{'orderType':'CONCERT','ticketTierId':tier['id'],'quantity':count},token),f'演唱会数量边界 {count} 拒绝')
concert=ok(call('POST','/orders',{'orderType':'CONCERT','ticketTierId':tier['id'],'quantity':1},token),'演唱会下单')
ok(call('POST',f"/orders/{concert['id']}/pay",{'paymentMethod':'ALIPAY'},token),'演唱会普通支付')
all_orders=ok(call('GET','/orders/my',token=token),'统一订单查询')
assert {'MOVIE','CONCERT'} <= {o['orderType'] for o in all_orders}
ok(call('POST',f"/orders/{concert['id']}/refund",{},token),'演唱会退款')
for path,label in [('/cinemas/cities','影院城市列表'),('/movies/1','影片详情'),('/movies/1/reviews','电影评论分页'),('/stats/today-summary','今日统计'),('/stats/box-office','票房统计'),('/stats/movie-rank','电影排行'),('/stats/occupancy','上座率统计'),('/stats/hourly','时段统计'),('/stats/audience','受众统计'),('/stats/heat','热度统计')]:
    ok(call('GET',path),label)
ok(call('POST','/account/favorites/1',{},token),'收藏影片')
favorites=ok(call('GET','/account/favorites',token=token),'查询收藏')
assert favorites
ok(call('DELETE','/account/favorites/1',token=token),'取消收藏')
denied(call('PUT','/account/profile',dict(profile,age=0),token),'资料年龄下界校验')
denied(call('PUT','/account/profile',dict(profile,gender='OTHER'),token),'资料性别校验')
denied(call('POST','/movies/1/reviews',{'rating':6,'content':'QA'},token),'评论评分上界校验')
ok(call('POST','/movies/1/reviews',{'rating':5,'content':'QA integration review'},token),'发布电影评论')
print(json.dumps({'passed':len(checks),'checks':checks},ensure_ascii=False,indent=2))
