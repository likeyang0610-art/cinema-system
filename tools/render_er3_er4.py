from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

BASE = Path(r"D:/Codex/cinema-system/diagrams")
FONT = r"C:\Windows\Fonts\msyh.ttc"
TITLE = ImageFont.truetype(FONT, 48)
HEAD = ImageFont.truetype(FONT, 30)
BODY = ImageFont.truetype(FONT, 24)
SMALL = ImageFont.truetype(FONT, 22)

def render(filename, title, cards, relations, note, note_x=1830):
    W, H = 2800, 1550
    im = Image.new("RGB", (W, H), "#f8fafc")
    d = ImageDraw.Draw(im)
    d.text((70, 35), title, fill="#0f172a", font=TITLE)
    d.text((72, 98), "实体、主键/外键与基数关系（主要属性展示）", fill="#64748b", font=SMALL)
    pos = {k: v for k, v in cards.items()}
    def p(k, side):
        x,y,w,h,*_ = pos[k]
        return {"L":(x,y+h//2),"R":(x+w,y+h//2),"T":(x+w//2,y),"B":(x+w//2,y+h)}[side]
    for pts, label, dx, dy in relations:
        d.line(pts, fill="#475569", width=4, joint="curve")
        tx,ty=pts[-1]
        d.line((tx,ty,tx+18,ty-12), fill="#475569", width=3)
        d.line((tx,ty,tx+18,ty+12), fill="#475569", width=3)
        mx=sum(q[0] for q in pts)//len(pts)+dx; my=sum(q[1] for q in pts)//len(pts)+dy
        d.rounded_rectangle((mx-48,my-2,mx+48,my+32), radius=6, fill="#fff", outline="#cbd5e1", width=2)
        d.text((mx-25,my+2), label, fill="#334155", font=SMALL)
    for x,y,w,h,t,fields,fill,stroke in cards.values():
        d.rounded_rectangle((x,y,x+w,y+h), radius=14, fill=fill, outline=stroke, width=4)
        d.text((x+24,y+18), t, fill="#0f172a", font=HEAD)
        yy=y+72
        for f in fields:
            d.text((x+24,yy), f, fill="#1e293b", font=BODY); yy += 35
    d.rounded_rectangle((note_x, 1120, 2720, 1370), radius=14, fill="#fff", outline="#94a3b8", width=3)
    d.text((note_x + 30,1150), "设计说明", fill="#0f172a", font=HEAD)
    yy=1210
    for line in note:
        d.text((note_x + 30,yy), line, fill="#334155", font=SMALL); yy+=35
    d.text((70, 1450), "注：完整字段、类型和约束以 schema.sql 为准。", fill="#64748b", font=SMALL)
    im.save(BASE/filename, "PNG", optimize=True)

def card(x,y,w,h,t,fields,fill,stroke): return (x,y,w,h,t,fields,fill,stroke)

# ER-3 影院排片
c3 = {
 "movie":card(70,180,500,300,"影片  MOVIE",["PK  id","title","status","release_date","offline_date"],"#fef9c3","#ca8a04"),
 "cinema":card(70,760,500,300,"影院  CINEMA",["PK  id","city","district","name","address","phone"],"#dbeafe","#3b82f6"),
 "session":card(820,180,560,335,"场次  SESSION",["PK  id","FK  movie_id","FK  hall_id","show_time","price","status","schedule_source"],"#fee2e2","#ef4444"),
 "hall":card(820,760,560,335,"影厅  HALL",["PK  id","FK  cinema_id","name","hall_type","rows_no","cols_no","capacity"],"#dcfce7","#65a30d"),
 "seat":card(1510,760,500,300,"座位  SEAT",["PK  id","FK  hall_id","row_no","col_no","seat_type"],"#ede9fe","#8b5cf6")}
r3 = [
 ([(570,330),(700,330),(820,330)],"1:N",0,-35),
 ([(570,910),(820,910)],"1:N",0,-35),
 ([(1100,515),(1100,760)],"1:N",55,-5),
 ([(1380,910),(1510,910)],"1:N",0,-35)]
render("ER-3-cinema-schedule.png","ER-3  影院排片 ER 图",c3,r3,["影院包含多个影厅", "影厅包含多个座位", "影片和影厅通过场次关联", "场次记录放映时间与票价"])

# ER-4 购票与订单
c4 = {
 "user":card(70,470,430,300,"用户  USER",["PK  id","username","balance","points","status"],"#dbeafe","#3b82f6"),
 "session":card(70,1050,430,280,"场次  SESSION",["PK  id","FK  movie_id","FK  hall_id","show_time","price"],"#fee2e2","#ef4444"),
 "order":card(760,400,570,450,"订单  ORDERS",["PK  id","UK  order_no","FK  user_id","FK  session_id","original_price","discount_amount","total_price","payment_method","coupon_id","status","pay_time"],"#ffedd5","#ea580c"),
 "item":card(1590,400,500,300,"订单明细  ORDER_ITEM",["PK  id","FK  order_id","FK  seat_id","price","(每张票一条)"],"#ede9fe","#8b5cf6"),
 "coupon":card(760,1000,570,335,"优惠券  COUPON",["PK  id","FK  user_id","name","coupon_type","amount","expire_time","status"],"#dcfce7","#65a30d"),
 "wallet":card(1590,1000,500,350,"钱包流水  WALLET_TRANSACTION",["PK  id","FK  user_id","order_id","transaction_type","amount","balance_after","create_time"],"#fef3c7","#d97706")}
r4 = [
 ([(500,620),(630,620),(760,620)],"1:N",0,-35),
 ([(500,1190),(630,1190),(630,730),(760,730)],"1:N",0,-35),
 ([(1330,595),(1590,595)],"1:N",0,-35),
 ([(1045,790),(1045,1000)],"1:0..1",70,-5),
 ([(500,670),(610,670),(610,1430),(1810,1430),(1810,1300)],"1:N",0,-35),
 ([(1330,700),(1450,700),(1450,1130),(1590,1130)],"1:N",0,-35)]
render("ER-4-booking-orders.png","ER-4  购票与订单 ER 图",c4,r4,["一个订单可包含多张票", "一个订单最多使用一张优惠券", "订单支付/退款产生钱包流水", "order_item 记录具体座位和成交价"], note_x=2140)

print(BASE/"ER-3-cinema-schedule.png")
print(BASE/"ER-4-booking-orders.png")
