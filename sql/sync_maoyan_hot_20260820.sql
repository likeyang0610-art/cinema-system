-- 猫眼电影“济南 / 正在热映”同步快照
-- 数据来源：https://www.maoyan.com/films?showType=1
-- 抓取时间：2026-08-20；共 33 部（含系统中已有的《蜘蛛侠：崭新之日》）
-- 原有影片只下架，不删除影片、订单、影评或历史场次。

USE DB;
SET NAMES utf8mb4;

CREATE TABLE IF NOT EXISTS movie_heat (
  movie_id BIGINT PRIMARY KEY,
  heat_score INT NOT NULL,
  heat_label VARCHAR(20) NOT NULL,
  update_time DATETIME DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  CONSTRAINT fk_movie_heat_movie FOREIGN KEY (movie_id) REFERENCES movie(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

START TRANSACTION;

-- 先下架全部影片；下方猫眼热映名单会重新设为上映中。
UPDATE movie SET status = 0;

INSERT INTO movie
  (id, title, genre, duration, director, actors, release_date, base_price, description, poster_url, status)
VALUES
  (14, '八仙！', '神话/喜剧/冒险/动画', 110, NULL, '李绍哲/陈浩/立冬', '2026-07-18', 39.00, '《八仙！》是一部神话、喜剧、冒险动画电影，现于济南院线热映。', '/posters/maoyan-14.jpg', 1),
  (15, '奥德赛', '动作/历史/冒险/奇幻', 150, NULL, '马特·达蒙/汤姆·赫兰德/安妮·海瑟薇', '2026-08-14', 49.00, '《奥德赛》是一部动作、历史、冒险、奇幻电影，现于济南院线热映。', '/posters/maoyan-15.jpg', 1),
  (16, '欢迎来龙餐馆', '剧情/战争', 125, NULL, '沈腾/蒋奇明/奥马尔·谢里夫', '2026-08-11', 45.00, '《欢迎来龙餐馆》是一部剧情、战争电影，现于济南院线热映。', '/posters/maoyan-16.jpg', 1),
  (17, '空枪', '剧情/犯罪', 122, NULL, '朱一龙/檀健次/梁家辉', '2026-08-19', 45.00, '《空枪》是一部剧情、犯罪电影，现于济南院线热映。', '/posters/maoyan-17.jpg', 1),
  (13, '蜘蛛侠：崭新之日', '动作/冒险', 145, NULL, '汤姆·赫兰德/赞达亚·科尔曼/萨迪·辛克', '2026-07-29', 45.00, '彼得·帕克以蜘蛛侠的身份重新出发，在新的城市危机中面对责任、友情与选择。', '/posters/m13.jpg', 1),
  (18, '汪汪队立大功大电影3：勇闯恐龙岛', '动画/喜剧/冒险', 95, NULL, '阿奇/毛毛/天天', '2026-08-08', 36.00, '汪汪队前往恐龙岛展开全新的欢乐冒险。', '/posters/maoyan-18.jpg', 1),
  (19, '牛来', '动画', 92, NULL, '信雨萌/孙丽芳/信雨萌', '2026-08-05', 33.00, '《牛来》是一部动画电影，现于济南院线热映。', '/posters/maoyan-19.jpg', 1),
  (20, '功夫女足', '喜剧', 115, NULL, '张小斐/迪丽热巴/张艺兴', '2026-07-11', 42.00, '《功夫女足》是一部喜剧电影，现于济南院线热映。', '/posters/maoyan-20.jpg', 1),
  (21, '去你的岛', '动画/爱情/奇幻', 105, NULL, '夏天/张福正/何沛褀', '2026-08-07', 36.00, '《去你的岛》是一部动画、爱情、奇幻电影，现于济南院线热映。', '/posters/maoyan-21.jpg', 1),
  (22, '大唐妖探', '动画/喜剧/悬疑/奇幻', 108, NULL, '雷淞然/张呈/蔡海婷', '2026-08-22', 36.00, '《大唐妖探》是一部动画、喜剧、悬疑、奇幻电影，列于猫眼济南正在热映。', '/posters/maoyan-22.jpg', 1),
  (23, '不想失去你', '爱情/喜剧', 110, NULL, '黄曦彦/张祎曈/郑润奇', '2026-08-19', 39.00, '《不想失去你》是一部爱情、喜剧电影，现于济南院线热映。', '/posters/maoyan-23.jpg', 1),
  (24, '痴迷', '惊悚/爱情', 105, NULL, '迈克尔·约翰斯顿/印达·纳瓦雷特/库珀·汤姆林森', '2026-07-24', 40.00, '《痴迷》是一部惊悚、爱情电影，现于济南院线热映。', '/posters/maoyan-24.jpg', 1),
  (25, '年会不能停！2', '喜剧', 120, NULL, '张若昀/白客/高叶', '2026-08-01', 43.00, '熟悉的职场众生再次相聚，在笑声中面对新的工作挑战。', '/posters/maoyan-25.png', 1),
  (26, '机器人总动员', '科幻/动画/冒险', 98, NULL, '本·贝尔特/艾丽莎·奈特/杰夫·格尔林', '2026-08-19', 39.00, '孤独的清洁机器人瓦力遇见伊芙，由此踏上改变人类命运的太空旅程。', '/posters/maoyan-26.png', 1),
  (27, '小黄人与大怪兽', '动画/喜剧/科幻/冒险', 96, NULL, '詹姆斯/皮埃尔·柯芬/艾莉森·珍妮', '2026-07-03', 38.00, '小黄人遭遇神秘大怪兽，展开一场充满笑料的科幻冒险。', '/posters/maoyan-27.jpg', 1),
  (28, '杀死比尔：血色全传', '动作/犯罪', 180, NULL, '乌玛·瑟曼/刘玉玲/薇薇卡·福克斯', '2026-09-04', 46.00, '一名身手非凡的女性踏上复仇之路，直面昔日的强敌。', '/posters/maoyan-28.jpg', 1),
  (29, '想你了', '剧情/友情', 112, NULL, '章若楠/金靖/任彬', '2026-07-17', 39.00, '《想你了》是一部聚焦友情与成长的剧情电影，现于济南院线热映。', '/posters/maoyan-29.jpg', 1),
  (30, '肖申克的救赎', '剧情/犯罪', 142, NULL, '蒂姆·罗宾斯/摩根·弗里曼/鲍勃·冈顿', '2026-08-28', 42.00, '银行家安迪在肖申克监狱中坚守希望，并用漫长岁月寻找自由。', '/posters/maoyan-30.jpg', 1),
  (31, '四渡', '剧情/战争', 130, NULL, '刘烨/王雷/于适', '2026-06-26', 43.00, '《四渡》是一部剧情、战争电影，现于济南院线热映。', '/posters/maoyan-31.jpg', 1),
  (32, '碟仙怪谈', '恐怖/惊悚', 95, NULL, '任子豪/彭慧慧/罗琳', '2026-08-21', 38.00, '《碟仙怪谈》是一部恐怖、惊悚电影，列于猫眼济南正在热映。', '/posters/maoyan-32.jpg', 1),
  (33, '逃出绝命街', '惊悚/冒险/动作', 115, NULL, '安妮·海瑟薇/伊万·麦克格雷格/梅西·斯黛拉', '2026-08-14', 43.00, '《逃出绝命街》是一部惊悚、冒险、动作电影，现于济南院线热映。', '/posters/maoyan-33.jpg', 1),
  (34, '给阿嬷的情书', '剧情/喜剧/爱情/家庭', 118, NULL, '李思潼/王彦桐/吴少卿', '2026-04-30', 39.00, '一封写给阿嬷的情书，串联起家庭、爱情与温暖回忆。', '/posters/maoyan-34.jpg', 1),
  (35, '林家宅37号', '恐怖/惊悚', 98, NULL, '何雨宸/陈浩尔/毕雪', '2026-08-07', 38.00, '围绕林家宅37号展开的惊悚故事，将一段隐秘往事逐渐揭开。', '/posters/maoyan-35.jpg', 1),
  (36, '晒后假日', '剧情', 102, NULL, '保罗·麦斯卡/弗兰基·科里奥/西莉亚·罗森-豪尔', '2022-10-21', 39.00, '成年后的女儿回望与父亲共度的假日，在记忆碎片中理解亲情。', '/posters/maoyan-36.jpg', 1),
  (37, '蓝白红三部曲之红', '剧情/爱情/悬疑', 99, NULL, '伊莲娜·雅各布/让·路易·特兰蒂尼昂/塞缪尔·勒·比汉', '1994-05-27', 39.00, '一场偶然相遇让两个陌生人的生活彼此交织，命运也随之改变。', '/posters/maoyan-37.jpg', 1),
  (38, '独自在夜晚的海边', '剧情/爱情', 101, NULL, '金敏喜/徐永嬅/郑在泳', '2017-03-23', 38.00, '一名演员独自来到海边，在漫长散步和交谈中重新审视爱情与生活。', '/posters/maoyan-38.jpg', 1),
  (39, '密档', '剧情/悬疑', 115, NULL, '袁弘/李妍锡/邵峰', '2026-08-28', 40.00, '一份尘封密档牵出扑朔迷离的往事与真相。', '/posters/maoyan-39.jpg', 1),
  (40, '昏头转向', '喜剧', 105, NULL, '王广源/衣云鹤/陈创', '2026-08-21', 37.00, '一连串阴差阳错让普通人的生活变得昏头转向。', '/posters/maoyan-40.jpg', 1),
  (41, '玩具总动员5', '剧情/喜剧/动画', 105, NULL, '汤姆·汉克斯/布莱克·克拉克/蒂姆·艾伦', '2026-06-19', 42.00, '熟悉的玩具伙伴再次集结，迎接关于陪伴与成长的新冒险。', '/posters/maoyan-41.jpg', 1),
  (42, '恐怖游轮', '悬疑/惊悚', 99, NULL, '梅利莎·乔治/迈克尔·多尔曼/瑞秋·卡帕尼', '2026-07-17', 40.00, '海上遇险者登上一艘神秘游轮，却陷入无法逃离的惊悚循环。', '/posters/maoyan-42.jpg', 1),
  (43, '最小的大片', '儿童/喜剧/家庭', 90, NULL, '郑卫东/杨依依/王蔚', '2026-08-17', 34.00, '《最小的大片》是一部儿童、喜剧、家庭电影，现于济南院线热映。', '/posters/maoyan-43.jpg', 1),
  (44, '火山边缘之恋', '剧情', 107, NULL, '英格丽·褒曼/马里奥·维塔莱/伦佐·切萨纳', '1950-02-15', 38.00, '一名异乡女子来到火山岛，在严酷环境与情感冲突中寻找出路。', '/posters/maoyan-44.jpg', 1),
  (45, '探戈课', '剧情/爱情/音乐', 102, NULL, '莎莉·波特/Morgane Maugran/吉哈汀·玛耶特', '1997-10-09', 38.00, '电影创作者在探戈课堂中寻找灵感，也重新理解舞蹈与爱情。', '/posters/maoyan-45.jpg', 1)
ON DUPLICATE KEY UPDATE
  title = VALUES(title), genre = VALUES(genre), duration = VALUES(duration),
  director = VALUES(director), actors = VALUES(actors), release_date = VALUES(release_date),
  base_price = VALUES(base_price), description = VALUES(description),
  poster_url = VALUES(poster_url), status = 1;

-- 热度按猫眼济南热映页展示顺序分层；越靠前权重越高。
INSERT INTO movie_heat (movie_id, heat_score, heat_label) VALUES
  (14,98,'爆款'),(15,96,'爆款'),(16,94,'爆款'),(17,92,'爆款'),(13,90,'爆款'),
  (18,88,'热门'),(19,86,'热门'),(20,84,'热门'),(21,82,'热门'),(22,75,'热门'),
  (23,78,'热门'),(24,76,'热门'),(25,74,'较热'),(26,72,'较热'),(27,70,'较热'),
  (28,62,'较热'),(29,66,'较热'),(30,58,'一般'),(31,64,'较热'),(32,55,'一般'),
  (33,60,'较热'),(34,58,'一般'),(35,56,'一般'),(36,54,'一般'),(37,52,'一般'),
  (38,50,'一般'),(39,43,'冷门'),(40,41,'冷门'),(41,44,'冷门'),(42,42,'冷门'),
  (43,40,'冷门'),(44,38,'冷门'),(45,36,'冷门')
ON DUPLICATE KEY UPDATE heat_score = VALUES(heat_score), heat_label = VALUES(heat_label);

-- 下架影片的未来场次全部停售，但场次和订单记录仍完整保留。
UPDATE session s
JOIN movie m ON m.id = s.movie_id
SET s.status = 0
WHERE m.status = 0 AND s.show_time >= CURDATE();

-- 删除并重建本脚本生成且没有订单引用的场次，保证脚本可重复执行。
DELETE gen
FROM session AS gen
LEFT JOIN orders o ON o.session_id = gen.id
WHERE gen.schedule_source = 'maoyan_20260820' AND o.id IS NULL;

-- 对仍上映影片的其他无订单未来旧场次先停售，避免与新排片冲突。
UPDATE session s
LEFT JOIN orders o ON o.session_id = s.id
SET s.status = 0
WHERE s.show_time >= CURDATE() AND o.id IS NULL;

DROP TEMPORARY TABLE IF EXISTS tmp_maoyan_number;
DROP TEMPORARY TABLE IF EXISTS tmp_maoyan_movie_cinema;
DROP TEMPORARY TABLE IF EXISTS tmp_maoyan_cinema_pool;
DROP TEMPORARY TABLE IF EXISTS tmp_maoyan_baseline;
DROP TEMPORARY TABLE IF EXISTS tmp_maoyan_hall_rank;
DROP TEMPORARY TABLE IF EXISTS tmp_maoyan_slots;
DROP TEMPORARY TABLE IF EXISTS tmp_maoyan_day;
DROP TEMPORARY TABLE IF EXISTS tmp_maoyan_slot;

CREATE TEMPORARY TABLE tmp_maoyan_number (n INT PRIMARY KEY);
INSERT INTO tmp_maoyan_number (n) VALUES
  (0),(1),(2),(3),(4),(5),(6),(7),(8),(9),(10),(11),(12),(13),
  (14),(15),(16),(17),(18),(19),(20),(21),(22),(23),(24),(25),
  (26),(27),(28),(29),(30),(31),(32),(33),(34),(35),(36),(37),
  (38),(39),(40),(41),(42),(43),(44),(45);

-- 先按热度为每部影片选定影院子集：爆款约 11~13 家，冷门约 2~5 家。
CREATE TEMPORARY TABLE tmp_maoyan_movie_cinema AS
SELECT ranked.movie_id, ranked.heat_score, ranked.cinema_id
FROM (
  SELECT mh.movie_id,
         mh.heat_score,
         c.id AS cinema_id,
         ROW_NUMBER() OVER (
           PARTITION BY mh.movie_id
           ORDER BY CRC32(CONCAT('maoyan-cinema-', mh.movie_id, '-', c.id))
         ) AS cinema_rank,
         GREATEST(
           2,
           LEAST(
             13,
             2 + FLOOR(GREATEST(mh.heat_score - 35, 0) / 5)
             + MOD(CRC32(CONCAT('maoyan-coverage-', mh.movie_id)), 3) - 1
           )
         ) AS cinema_count
  FROM movie_heat mh
  JOIN movie m ON m.id = mh.movie_id AND m.status = 1
  JOIN cinema c ON c.city = '济南'
) ranked
WHERE ranked.cinema_rank <= ranked.cinema_count;

-- 每家影院建立独立候选池；热门影片在池中重复 1~5 次，因此场次更多。
CREATE TEMPORARY TABLE tmp_maoyan_cinema_pool AS
SELECT movie_pool.cinema_id,
       ROW_NUMBER() OVER (
         PARTITION BY movie_pool.cinema_id
         ORDER BY movie_pool.repeat_num,
                  CRC32(CONCAT('maoyan-pool-', movie_pool.cinema_id, '-', movie_pool.movie_id, '-', movie_pool.repeat_num))
       ) AS pool_pos,
       COUNT(*) OVER (PARTITION BY movie_pool.cinema_id) AS pool_count,
       movie_pool.movie_id,
       movie_pool.heat_score
FROM (
  SELECT allowed.cinema_id,
         allowed.movie_id,
         allowed.heat_score,
         repeat_no.n AS repeat_num
  FROM tmp_maoyan_movie_cinema allowed
  JOIN tmp_maoyan_number repeat_no
    ON repeat_no.n < GREATEST(1, LEAST(5, 1 + FLOOR((allowed.heat_score - 35) / 15)))
) movie_pool;

-- 13 家影院、每厅每日 4 个时段、未来 14 天。
CREATE TEMPORARY TABLE tmp_maoyan_day AS
SELECT n FROM tmp_maoyan_number WHERE n BETWEEN 0 AND 13;

CREATE TEMPORARY TABLE tmp_maoyan_slot AS
SELECT n FROM tmp_maoyan_number WHERE n BETWEEN 0 AND 3;

CREATE TEMPORARY TABLE tmp_maoyan_hall_rank AS
SELECT h.id AS hall_id,
       h.cinema_id,
       h.hall_type,
       ROW_NUMBER() OVER (PARTITION BY h.cinema_id ORDER BY h.id) AS hall_pos
FROM hall h
JOIN cinema c ON c.id = h.cinema_id AND c.city = '济南';

-- 每个“影片-影院”组合先安排一场保底场次，确保低热影片不会被加权填充跳过。
CREATE TEMPORARY TABLE tmp_maoyan_baseline AS
SELECT allowed.*,
       ROW_NUMBER() OVER (
         PARTITION BY allowed.cinema_id
         ORDER BY allowed.heat_score DESC,
                  CRC32(CONCAT('maoyan-baseline-', allowed.cinema_id, '-', allowed.movie_id))
       ) AS baseline_pos
FROM tmp_maoyan_movie_cinema allowed;

INSERT INTO session (movie_id, hall_id, show_time, price, status, schedule_source)
SELECT baseline.movie_id,
       hall_rank.hall_id,
       DATE_ADD(
         DATE_ADD(CURDATE(), INTERVAL (1 + FLOOR((baseline.baseline_pos - 1) / 12)) DAY),
         INTERVAL (9 * 60 + 30 + MOD(baseline.baseline_pos - 1, 4) * 210) MINUTE
       ),
       ROUND(
         m.base_price + FLOOR(baseline.heat_score / 20)
         + CASE baseline.cinema_id % 5 WHEN 0 THEN 8 WHEN 1 THEN 3 WHEN 2 THEN 6 WHEN 3 THEN 4 ELSE 7 END
         + CASE
             WHEN hall_rank.hall_type = '4DX' THEN 16
             WHEN hall_rank.hall_type IN ('IMAX', 'Dolby Cinema') THEN 15
             WHEN hall_rank.hall_type IN ('杜比全景声', 'ALPD Pro') THEN 12
             WHEN hall_rank.hall_type IN ('巨幕', '激光') THEN 8
             WHEN hall_rank.hall_type = '儿童' THEN 3
             WHEN hall_rank.hall_type = '3D' THEN 5
             ELSE 0
           END,
         2
       ),
       1,
       'maoyan_20260820'
FROM tmp_maoyan_baseline baseline
JOIN movie m ON m.id = baseline.movie_id
JOIN tmp_maoyan_hall_rank hall_rank
  ON hall_rank.cinema_id = baseline.cinema_id
 AND hall_rank.hall_pos = FLOOR(MOD(baseline.baseline_pos - 1, 12) / 4) + 1
WHERE NOT EXISTS (
  SELECT 1 FROM session existing
  WHERE existing.hall_id = hall_rank.hall_id
    AND existing.status = 1
    AND existing.show_time = DATE_ADD(
      DATE_ADD(CURDATE(), INTERVAL (1 + FLOOR((baseline.baseline_pos - 1) / 12)) DAY),
      INTERVAL (9 * 60 + 30 + MOD(baseline.baseline_pos - 1, 4) * 210) MINUTE
    )
);

CREATE TEMPORARY TABLE tmp_maoyan_slots AS
SELECT ROW_NUMBER() OVER (PARTITION BY h.cinema_id ORDER BY day_no.n, h.id, slot_no.n) AS cinema_slot,
       day_no.n AS day_num,
       slot_no.n AS slot_num,
       h.id AS hall_id,
       h.cinema_id,
       h.hall_type
FROM hall h
JOIN cinema c ON c.id = h.cinema_id AND c.city = '济南'
JOIN tmp_maoyan_day day_no
JOIN tmp_maoyan_slot slot_no;

INSERT INTO session (movie_id, hall_id, show_time, price, status, schedule_source)
SELECT pool.movie_id,
       slots.hall_id,
       DATE_ADD(
         DATE_ADD(CURDATE(), INTERVAL slots.day_num DAY),
         INTERVAL (9 * 60 + 30 + slots.slot_num * 210) MINUTE
       ),
       ROUND(
         m.base_price + FLOOR(pool.heat_score / 20)
         + CASE slots.cinema_id % 5 WHEN 0 THEN 8 WHEN 1 THEN 3 WHEN 2 THEN 6 WHEN 3 THEN 4 ELSE 7 END
         + CASE
             WHEN slots.hall_type = '4DX' THEN 16
             WHEN slots.hall_type IN ('IMAX', 'Dolby Cinema') THEN 15
             WHEN slots.hall_type IN ('杜比全景声', 'ALPD Pro') THEN 12
             WHEN slots.hall_type IN ('巨幕', '激光') THEN 8
             WHEN slots.hall_type = '儿童' THEN 3
             WHEN slots.hall_type = '3D' THEN 5
             ELSE 0
           END,
         2
       ),
       1,
       'maoyan_20260820'
FROM tmp_maoyan_slots slots
JOIN tmp_maoyan_cinema_pool pool
  ON pool.cinema_id = slots.cinema_id
 AND pool.pool_pos = MOD(
       slots.cinema_slot - 1 + MOD(CRC32(CONCAT('maoyan-day-', slots.day_num, '-', slots.cinema_id)), pool.pool_count),
       pool.pool_count
     ) + 1
JOIN movie m ON m.id = pool.movie_id
WHERE NOT EXISTS (
  SELECT 1
  FROM session existing
  WHERE existing.hall_id = slots.hall_id
    AND existing.status = 1
    AND existing.show_time = DATE_ADD(
      DATE_ADD(CURDATE(), INTERVAL slots.day_num DAY),
      INTERVAL (9 * 60 + 30 + slots.slot_num * 210) MINUTE
    )
);

DROP TEMPORARY TABLE tmp_maoyan_slots;
DROP TEMPORARY TABLE tmp_maoyan_slot;
DROP TEMPORARY TABLE tmp_maoyan_day;
DROP TEMPORARY TABLE tmp_maoyan_hall_rank;
DROP TEMPORARY TABLE tmp_maoyan_baseline;
DROP TEMPORARY TABLE tmp_maoyan_cinema_pool;
DROP TEMPORARY TABLE tmp_maoyan_movie_cinema;
DROP TEMPORARY TABLE tmp_maoyan_number;

COMMIT;

SELECT status, COUNT(*) AS movie_count FROM movie GROUP BY status ORDER BY status DESC;
SELECT m.id, m.title, mh.heat_score,
       COUNT(DISTINCT h.cinema_id) AS cinema_count,
       COUNT(s.id) AS future_session_count
FROM movie m
JOIN movie_heat mh ON mh.movie_id = m.id
LEFT JOIN session s ON s.movie_id = m.id AND s.status = 1 AND s.show_time >= NOW()
LEFT JOIN hall h ON h.id = s.hall_id
WHERE m.status = 1
GROUP BY m.id, m.title, mh.heat_score
ORDER BY mh.heat_score DESC, m.id;
