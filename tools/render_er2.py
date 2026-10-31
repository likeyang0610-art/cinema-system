from PIL import Image, ImageDraw, ImageFont
from pathlib import Path

OUT = Path(r'D:/Codex/cinema-system/diagrams/ER-2-marketing-wallet-statistics.png')
W, H = 2400, 1450
img = Image.new('RGB', (W, H), '#f8fafc')
d = ImageDraw.Draw(img)
font_path = r'C:\Windows\Fonts\msyh.ttc'
title_font = ImageFont.truetype(font_path, 42)
head_font = ImageFont.truetype(font_path, 27)
body_font = ImageFont.truetype(font_path, 24)
small_font = ImageFont.truetype(font_path, 21)

d.text((70, 35), 'ER-2  营销、钱包与统计 ER 图', fill='#0f172a', font=title_font)
d.text((72, 92), '核心实体、外键与基数关系（与数据库 schema.sql 对应）', fill='#64748b', font=small_font)

cards = {}
def card(key, x, y, w, h, title, fields, fill, stroke):
    d.rounded_rectangle((x, y, x+w, y+h), radius=14, fill=fill, outline=stroke, width=4)
    d.text((x+22, y+18), title, fill='#0f172a', font=head_font)
    yy = y+65
    for f in fields:
        d.text((x+22, yy), f, fill='#1e293b', font=body_font)
        yy += 34
    cards[key] = (x, y, w, h)

def edge(a, b, label, color='#475569', bend=None):
    ax, ay, aw, ah = cards[a]; bx, by, bw, bh = cards[b]
    p1 = (ax+aw, ay+ah//2); p2 = (bx, by+bh//2)
    if bend:
        pts = [p1, (bend, p1[1]), (bend, p2[1]), p2]
    else:
        pts = [p1, p2]
    d.line(pts, fill=color, width=4, joint='curve')
    tx, ty = p2
    d.line((tx,ty,tx+18,ty-12), fill=color, width=3)
    d.line((tx,ty,tx+18,ty+12), fill=color, width=3)
    lx = (p1[0]+p2[0])//2; ly = (p1[1]+p2[1])//2-28
    d.rounded_rectangle((lx-30,ly-3,lx+30,ly+30), radius=6, fill='#ffffff', outline='#cbd5e1')
    d.text((lx-18,ly), label, fill='#334155', font=small_font)

card('user', 70, 245, 340, 190, '用户  USER', ['PK  id', 'balance', 'points', 'role / status'], '#dbeafe', '#3b82f6')
card('task', 580, 150, 380, 220, '奖励任务  REWARD_TASK', ['PK  id', 'reward_type', 'target_count', 'status', 'start_time / end_time'], '#dcfce7', '#65a30d')
card('utask', 580, 490, 380, 220, '用户任务  USER_TASK', ['PK  id', 'FK  user_id', 'FK  task_id', 'progress', 'status'], '#fee2e2', '#ef4444')
card('coupon', 1130, 150, 390, 250, '优惠券  COUPON', ['PK  id', 'FK  user_id', 'source_task_id', 'type / amount', 'valid_until', 'status'], '#ede9fe', '#8b5cf6')
card('wallet', 1130, 500, 420, 260, '钱包流水  WALLET_TRANSACTION', ['PK  id', 'FK  user_id', 'order_id', 'transaction_type', 'amount', 'balance_after'], '#fef3c7', '#d97706')
card('orders', 1700, 515, 350, 190, '订单  ORDERS', ['PK  id', 'UK  order_no', 'pay_amount', 'payment_method', 'status'], '#ffedd5', '#ea580c')

edge('user','utask','1:N', bend=485)
edge('task','utask','1:N', bend=1030)
edge('user','coupon','1:N', bend=470)
edge('task','coupon','1:N')
edge('user','wallet','1:N', bend=520)
edge('orders','wallet','1:N', bend=1640)

card('movie', 70, 930, 340, 170, '影片  MOVIE', ['PK  id', 'title', 'status', 'release_date'], '#fef9c3', '#ca8a04')
card('heat', 580, 900, 390, 210, '影片热度  MOVIE_HEAT', ['PK/FK  movie_id', 'heat_score', 'heat_label', 'update_time'], '#ffedd5', '#f97316')
card('summary', 1130, 900, 520, 270, '每日销售汇总  MOVIE_DAILY_SALES_SUMMARY', ['PK  stat_date', 'PK/FK  movie_id', 'ticket_count', 'box_office', 'refund_count', 'refund_amount'], '#ffedd5', '#f97316')
edge('movie','heat','1:1')
edge('movie','summary','1:N', bend=500)

d.rounded_rectangle((1700, 900, 2240, 1155), radius=14, fill='#ffffff', outline='#94a3b8', width=3)
d.text((1730, 925), '设计说明', fill='#0f172a', font=head_font)
notes = ['• USER_TASK 拆解用户与任务的多对多关系', '• COUPON.source_task_id 指向 REWARD_TASK', '• 钱包流水可通过 order_id 对应订单', '• 每日汇总是受控冗余，用于加速统计查询']
y=980
for n in notes:
    d.text((1730,y), n, fill='#334155', font=small_font); y += 42

d.text((70, 1320), '注：图中仅展示主要属性；完整字段、类型和约束以 schema.sql 为准。', fill='#64748b', font=small_font)
img.save(OUT, 'PNG', optimize=True)
print(OUT)

