# -*- coding: utf-8 -*-
import random, datetime

random.seed(2026)
lines = []
def out(s): lines.append(s)

out("-- ===== 影院系统示例数据 ===== 实体>=30 关联>=200")
out("USE DB;")
out("SET NAMES utf8mb4;")

# ---------- 影片 12 部 ----------
movies = [
    ("流浪地球3","科幻",173,"郭帆","吴京/刘德华/李雪健","2026-01-22",45.0,"人类带着地球寻找新家园，太阳系流浪计划最终章。",1),
    ("满江红","喜剧/悬疑",159,"张艺谋","沈腾/易烊千玺/张译","2025-12-30",42.0,"南宋绍兴年间，一桩谜案牵动满江红。",1),
    ("长津湖之水门桥","战争/历史",149,"徐克","吴京/易烊千玺/段奕宏","2025-11-20",40.0,"志愿军三炸水门桥，钢铁意志铸就奇迹。",1),
    ("独行月球","喜剧/科幻",122,"张吃鱼","沈腾/马丽/常远","2025-10-15",38.0,"人类在月球上留下最后一人。",1),
    ("唐人街探案3","喜剧/悬疑",136,"陈思诚","王宝强/刘昊然/妻夫木聪","2025-09-25",42.0,"唐探组合东京破奇案。",1),
    ("你好，李焕英","喜剧/家庭",128,"贾玲","贾玲/张小斐/沈腾","2025-08-20",35.0,"穿越时空回到母亲的青春。",1),
    ("哪吒之魔童降世","动画/奇幻",110,"饺子","（配音）吕艳婷/囧森瑟夫","2025-07-15",32.0,"我命由我不由天。",1),
    ("战狼2","动作/战争",123,"吴京","吴京/弗兰克·格里罗/吴刚","2025-06-10",36.0,"孤胆英雄海外撤侨。",1),
    ("红海行动","动作/战争",138,"林超贤","张译/黄景瑜/海清","2025-05-18",36.0,"蛟龙突击队也门撤侨行动。",1),
    ("消失的她","悬疑/犯罪",121,"崔睿/刘翔","朱一龙/倪妮/文咏珊","2025-04-25",34.0,"妻子失踪背后的惊天骗局。",1),
    ("八角笼中","剧情/体育",117,"王宝强","王宝强/陈永胜/史彭元","2025-03-12",30.0,"大山孩子靠格斗改变命运。",1),
    ("封神第一部","奇幻/史诗",148,"乌尔善","费翔/李雪健/黄渤","2025-02-05",39.0,"朝歌风云，封神榜开篇。",1),
    ("流浪地球4·纪元重启","科幻",175,"郭帆","吴京/刘德华","2026-12-18",48.0,"太阳系流浪计划迎来新的篇章。",0),
    ("深海救援","动作/灾难",128,"林超贤","黄景瑜/张译","2026-11-06",42.0,"深海突发险情，救援队展开生死营救。",0),
    ("宇宙探索编辑部2","喜剧/科幻",118,"孔大山","杨皓宇/艾丽娅","2026-10-01",36.0,"继续寻找宇宙信号背后的答案。",0),
    ("雪域雄鹰","剧情/冒险",135,"陈可辛","吴京/胡歌","2026-09-10",40.0,"攀登者们挑战雪域之巅的壮举。",0),
    ("时光机","爱情/奇幻",112,"张子枫","易烊千玺/张子枫","2026-12-25",38.0,"一次穿越时光的浪漫之旅。",0),
]
for i,(t,g,d,dr,ac,rd,p,de,st) in enumerate(movies,1):
    out(f"INSERT INTO movie (id,title,genre,duration,director,actors,release_date,base_price,description,poster_url,status) VALUES ({i},'{t}','{g}',{d},'{dr}','{ac}','{rd}',{p},'{de}','/posters/m{i}.svg',{st});")

# ---------- 影厅 4 个 ----------
halls = [("1号IMAX厅","IMAX",10,12),("2号3D厅","3D",9,11),("3号普通厅","普通",8,10),("4号普通厅","普通",8,8)]
for i,(n,ht,r,c) in enumerate(halls,1):
    out(f"INSERT INTO hall (id,name,hall_type,rows_no,cols_no,capacity) VALUES ({i},'{n}','{ht}',{r},{c},{r*c});")

# ---------- 座位 ----------
seat_id = 1
seat_map = {}  # hall_id -> list of seat ids
for hi,(n,ht,r,c) in enumerate(halls,1):
    ids = []
    for row in range(1,r+1):
        for col in range(1,c+1):
            stype = "无障碍" if (row==1 and col==1) else ("情侣座" if (row==r and col in (1,2)) else "普通")
            out(f"INSERT INTO seat (id,hall_id,row_no,col_no,seat_type) VALUES ({seat_id},{hi},{row},{col},'{stype}');")
            ids.append(seat_id)
            seat_id += 1
    seat_map[hi] = ids

# ---------- 场次 36 个 ----------
base = datetime.date(2026,8,12)
hall_price_factor = {1:1.5, 2:1.2, 3:1.0, 4:1.0}
session_map = []  # (session_id, movie_id, hall_id, show_time)
sid = 1
for mi in range(1,13):
    for k in range(3):
        hall = (mi + k) % 4 + 1
        day = base + datetime.timedelta(days=k)
        hour = 10 + k*5
        st = datetime.datetime(day.year, day.month, day.day, hour, 0)
        et = st + datetime.timedelta(minutes=movies[mi-1][2]+15)
        price = round(movies[mi-1][6] * hall_price_factor[hall], 2)
        out(f"INSERT INTO session (id,movie_id,hall_id,show_time,price,status) VALUES ({sid},{mi},{hall},'{st:%Y-%m-%d %H:%M:%S}',{price},1);")
        session_map.append((sid, mi, hall, st))
        sid += 1

# ---------- 用户 15 个 ----------
for i in range(1,16):
    bal = round(random.uniform(50, 500), 2)
    pts = random.randint(0, 2000)
    gender = 'NULL' if i == 15 else ("'男'" if i % 2 == 1 else "'女'")
    out(f"INSERT INTO `user` (id,username,password,real_name,phone,email,balance,points,register_time,status,gender) VALUES ({i},'u{i:03d}','123456','用户{i}','1380000{i:04d}','u{i:03d}@example.com',{bal},{pts},'2026-0{random.randint(1,6)}-{random.randint(1,28):02d} 10:00:00',1,{gender});")

# ---------- 订单 + 明细 ----------
oid = 1
item_id = 1
used_seats = {}  # session_id -> set of used seat ids
total_items = 0
# 保证关联数据 >= 200: 生成 ~70 个订单，每单1~4张票
n_orders = 95
for o in range(1, n_orders+1):
    user = random.randint(1,15)
    sess = random.randint(1, len(session_map))
    s_movie, s_hall, s_time = session_map[sess-1][1], session_map[sess-1][2], session_map[sess-1][3]
    n = random.randint(1,5)
    used = used_seats.setdefault(sess, set())
    avail = [s for s in seat_map[s_hall] if s not in used]
    if len(avail) < n:
        n = len(avail)
    if n == 0:
        continue
    chosen = random.sample(avail, n)
    used.update(chosen)
    # 从 session 取票价
    price = 0
    status = random.choices([0,1,2,3],[5,80,8,7])[0]
    ct = s_time - datetime.timedelta(days=random.randint(0,2), hours=random.randint(0,10), minutes=random.randint(0,59))
    ct = ct.strftime("%Y-%m-%d %H:%M:%S")
    pt = ("'" + (datetime.datetime.strptime(ct,"%Y-%m-%d %H:%M:%S") + datetime.timedelta(minutes=2)).strftime("%Y-%m-%d %H:%M:%S") + "'") if status==1 else "NULL"
    order_no = f"DB{ct[:10].replace('-','')}{o:06d}"
    # 先取单价
    unit = session_map[sess-1][0]  # placeholder
    # 我们重新从数据库语义: session 的 price = 该场单价; 这里直接查询 session price 通过 movie 定价, 简化: 用 movie base * factor
    # 用之前计算的 price 无法直接拿到, 这里按场次顺序重算
    sid2 = sess
    mi2 = (sid2 - 1) // 3 + 1
    k2 = (sid2 - 1) % 3
    hall2 = (mi2 + k2) % 4 + 1
    unit_price = round(movies[mi2-1][6] * hall_price_factor[hall2], 2)
    total = round(unit_price * n, 2)
    out(f"INSERT INTO orders (id,order_no,user_id,session_id,total_price,status,create_time,pay_time) VALUES ({oid},'{order_no}',{user},{sess},{total},{status},'{ct}',{pt});")
    for s in chosen:
        out(f"INSERT INTO order_item (id,order_id,seat_id,price) VALUES ({item_id},{oid},{s},{unit_price});")
        item_id += 1
        total_items += 1
    oid += 1

# ---------- 优惠券 20 ----------
for i in range(1,21):
    u = random.randint(1,15)
    amt = random.choice([10,15,20,25,30])
    out(f"INSERT INTO coupon (id,user_id,name,amount,min_amount,expire_time,status) VALUES ({i},{u},'观影立减券',{amt},{amt*2},'2026-12-31',0);")

# ---------- 评价 15 ----------
revs = [("很好看，特效炸裂！",5),("剧情不错，值得二刷。",4),("一般般，有点拖沓。",3),("画面一流，推荐！",5),("没想象中好。",2)]
for i in range(1,601):
    u = random.randint(1,15)
    m = random.randint(1,12)
    txt, r = random.choice(revs)
    out(f"INSERT INTO review (id,user_id,movie_id,rating,content,create_time) VALUES ({i},{u},{m},{r},'{txt}','2026-08-0{random.randint(1,9)} 12:00:00');")

out(f"-- 订单明细总条数: {total_items}")
out("SELECT 'movies' t, COUNT(*) c FROM movie UNION ALL SELECT 'halls', COUNT(*) FROM hall UNION ALL SELECT 'seats', COUNT(*) FROM seat UNION ALL SELECT 'sessions', COUNT(*) FROM session UNION ALL SELECT 'users', COUNT(*) FROM `user` UNION ALL SELECT 'orders', COUNT(*) FROM orders UNION ALL SELECT 'order_items', COUNT(*) FROM order_item UNION ALL SELECT 'coupons', COUNT(*) FROM coupon UNION ALL SELECT 'reviews', COUNT(*) FROM review;")

with open(r"D:\Codex\cinema-system\sql\data.sql","w",encoding="utf-8") as f:
    f.write("\n".join(lines))
print("data.sql generated, lines:", len(lines))

