from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

OUT = Path(r"D:/Codex/cinema-system/diagrams/ER-2-marketing-wallet-statistics.png")
W, H = 3000, 1750
img = Image.new("RGB", (W, H), "#f8fafc")
d = ImageDraw.Draw(img)
font_path = r"C:\Windows\Fonts\msyh.ttc"
title_font = ImageFont.truetype(font_path, 48)
head_font = ImageFont.truetype(font_path, 30)
body_font = ImageFont.truetype(font_path, 25)
small_font = ImageFont.truetype(font_path, 22)
d.text((70, 35), "ER-2  营销、钱包与统计 ER 图", fill="#0f172a", font=title_font)
d.text((72, 98), "实体、主键/外键与基数关系（字段按数据库 schema.sql 精简展示）", fill="#64748b", font=small_font)
cards, edges = {}, []
def add_card(k,x,y,w,h,t,fields,fill,stroke): cards[k]=(x,y,w,h,t,fields,fill,stroke)
def point(k,s):
    x,y,w,h,*_=cards[k]
    return {"L":(x,y+h//2),"R":(x+w,y+h//2),"T":(x+w//2,y),"B":(x+w//2,y+h)}[s]
def relation(points,label,dx=0,dy=-36): edges.append((points,label,dx,dy))
def draw_edges():
    for pts,label,dx,dy in edges:
        d.line(pts,fill="#475569",width=4,joint="curve")
        tx,ty=pts[-1]; d.line((tx,ty,tx+18,ty-12),fill="#475569",width=3); d.line((tx,ty,tx+18,ty+12),fill="#475569",width=3)
        mx=sum(p[0] for p in pts)//len(pts)+dx; my=sum(p[1] for p in pts)//len(pts)+dy; tw=48
        d.rounded_rectangle((mx-tw,my-2,mx+tw,my+32),radius=6,fill="#fff",outline="#cbd5e1",width=2); d.text((mx-25,my+2),label,fill="#334155",font=small_font)
def draw_cards():
    for x,y,w,h,t,fields,fill,stroke in cards.values():
        d.rounded_rectangle((x,y,x+w,y+h),radius=14,fill=fill,outline=stroke,width=4); d.text((x+24,y+18),t,fill="#0f172a",font=head_font)
        yy=y+72
        for f in fields: d.text((x+24,yy),f,fill="#1e293b",font=body_font); yy+=35
add_card("user",60,300,380,275,"用户  USER",["PK  id","balance","points","role","status"],"#dbeafe","#3b82f6")
add_card("task",600,90,450,300,"奖励任务  REWARD_TASK",["PK  id","reward_type","target_count","status","start_time","end_time"],"#dcfce7","#65a30d")
add_card("utask",600,510,450,300,"用户任务  USER_TASK",["PK  id","FK  user_id","FK  task_id","progress","status","complete_time"],"#fee2e2","#ef4444")
add_card("coupon",1220,90,450,315,"优惠券  COUPON",["PK  id","FK  user_id","FK  source_task_id","type","amount","valid_until","status"],"#ede9fe","#8b5cf6")
add_card("wallet",1220,530,520,355,"钱包流水  WALLET_TRANSACTION",["PK  id","FK  user_id","order_id","transaction_type","amount","balance_after","description","create_time"],"#fef3c7","#d97706")
add_card("orders",1980,565,450,315,"订单  ORDERS",["PK  id","UK  order_no","pay_amount","payment_method","status","pay_time"],"#ffedd5","#ea580c")
add_card("movie",60,1120,380,270,"影片  MOVIE",["PK  id","title","status","release_date","offline_date"],"#fef9c3","#ca8a04")
add_card("heat",600,1080,450,275,"影片热度  MOVIE_HEAT",["PK/FK  movie_id","heat_score","heat_label","update_time"],"#ffedd5","#f97316")
add_card("summary",1220,1070,700,395,"每日销售汇总  MOVIE_DAILY_SALES_SUMMARY",["PK  stat_date","PK/FK  movie_id","order_count","ticket_count","presale_ticket_count","regular_ticket_count","box_office","refund_count","refund_amount"],"#ffedd5","#f97316")
add_card("note",2050,1070,760,350,"设计说明",["USER_TASK 拆解用户与任务的多对多关系","COUPON.source_task_id 指向 REWARD_TASK","钱包流水通过 order_id 对应订单","每日汇总用于加速统计查询"],"#fff","#94a3b8")
relation([point("user","R"),(500,437),(500,660),point("utask","L")],"1:N",-5,-34)
relation([point("task","B"),(825,450),point("utask","T")],"1:N",60,0)
relation([point("user","T"),(250,45),(1445,45),point("coupon","T")],"1:N",0,-30)
relation([point("task","R"),(1140,240),point("coupon","L")],"1:N",0,-34)
# 用户—钱包流水：从用户下方绕行，避免穿过 USER_TASK 实体框
relation([point("user","R"),(470,437),(470,930),(1170,930),(1170,707),point("wallet","L")],"1:N",0,-34)
relation([point("orders","L"),(1880,702),point("wallet","R")],"1:N",0,-34)
relation([point("movie","R"),point("heat","L")],"1:1",0,-34)
relation([point("movie","B"),(250,1010),(1180,1010),point("summary","L")],"1:N",0,-34)
draw_edges(); draw_cards()
d.text((70,1605),"注：图中展示主要属性；完整字段、类型和约束以 schema.sql 为准。",fill="#64748b",font=small_font)
img.save(OUT,"PNG",optimize=True); print(OUT)
