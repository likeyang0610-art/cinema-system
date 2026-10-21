-- 为 2026-08-20 猫眼济南热映快照生成演示评分与评价
-- 每部热映影片 45 条，共 1485 条；可重复执行，不会重复累加。

USE DB;
SET NAMES utf8mb4;

-- 标记演示评价来源，避免误删用户真实发表的评价。
SET @review_source_exists = (
  SELECT COUNT(*) FROM information_schema.COLUMNS
  WHERE TABLE_SCHEMA = DATABASE()
    AND TABLE_NAME = 'review'
    AND COLUMN_NAME = 'review_source'
);
SET @review_source_sql = IF(
  @review_source_exists = 0,
  'ALTER TABLE review ADD COLUMN review_source VARCHAR(40) DEFAULT NULL COMMENT ''评价来源'' AFTER create_time',
  'SELECT 1'
);
PREPARE review_source_stmt FROM @review_source_sql;
EXECUTE review_source_stmt;
DEALLOCATE PREPARE review_source_stmt;

START TRANSACTION;

DELETE FROM review WHERE review_source = 'maoyan_seed_20260820';

DROP TEMPORARY TABLE IF EXISTS tmp_review_number;
DROP TEMPORARY TABLE IF EXISTS tmp_review_target;
DROP TEMPORARY TABLE IF EXISTS tmp_review_rows;

CREATE TEMPORARY TABLE tmp_review_number (n INT PRIMARY KEY);
INSERT INTO tmp_review_number (n) VALUES
  (1),(2),(3),(4),(5),(6),(7),(8),(9),(10),
  (11),(12),(13),(14),(15),(16),(17),(18),(19),(20),
  (21),(22),(23),(24),(25),(26),(27),(28),(29),(30),
  (31),(32),(33),(34),(35),(36),(37),(38),(39),(40),
  (41),(42),(43),(44),(45);

-- target_tenths 为系统 5 星制的目标均分 × 10。
-- 有猫眼分数的影片按 10 分制折算；暂无评分影片采用较保守的演示初始分。
CREATE TEMPORARY TABLE tmp_review_target (
  movie_id BIGINT PRIMARY KEY,
  target_tenths INT NOT NULL
);
INSERT INTO tmp_review_target (movie_id, target_tenths) VALUES
  (13,48),(14,49),(15,49),(16,49),(17,49),(18,48),(19,42),(20,47),
  (21,48),(22,41),(23,42),(24,45),(25,48),(26,47),(27,45),(28,44),
  (29,44),(30,49),(31,46),(32,39),(33,39),(34,49),(35,39),(36,40),
  (37,41),(38,35),(39,40),(40,40),(41,47),(42,43),(43,41),(44,38),(45,40);

CREATE TEMPORARY TABLE tmp_review_rows AS
SELECT target.movie_id,
       number.n,
       CASE
         WHEN target.target_tenths >= 40 THEN
           CASE
             WHEN MOD(CRC32(CONCAT('rating-', target.movie_id, '-', number.n)), 12)
                    < ROUND((target.target_tenths - 40) * 1.2)
             THEN 5 ELSE 4
           END
         ELSE
           CASE
             WHEN MOD(CRC32(CONCAT('rating-', target.movie_id, '-', number.n)), 12)
                    < ROUND((target.target_tenths - 30) * 1.2)
             THEN 4 ELSE 3
           END
       END AS rating
FROM tmp_review_target target
JOIN movie m ON m.id = target.movie_id AND m.status = 1
JOIN tmp_review_number number;

INSERT INTO review (user_id, movie_id, rating, content, create_time, review_source)
SELECT MOD(rows_data.movie_id + rows_data.n * 7, 15) + 1,
       rows_data.movie_id,
       rows_data.rating,
       CASE
         WHEN rows_data.rating = 5 THEN
           CASE MOD(rows_data.n, 6)
             WHEN 0 THEN CONCAT('《', m.title, '》整体完成度很高，叙事流畅，值得在大银幕观看。')
             WHEN 1 THEN CASE
               WHEN m.genre LIKE '%动画%' THEN '画面色彩和角色设计很亮眼，小朋友和成年人都能找到乐趣。'
               WHEN m.genre LIKE '%战争%' OR m.genre LIKE '%动作%' THEN '动作场面和大银幕视听效果很震撼，临场感非常强。'
               WHEN m.genre LIKE '%恐怖%' OR m.genre LIKE '%惊悚%' THEN '氛围营造很到位，悬念保持到了最后，观影过程很投入。'
               WHEN m.genre LIKE '%爱情%' THEN '情感表达自然细腻，人物之间的关系很有说服力。'
               ELSE '演员表现很有感染力，几个关键场面处理得非常精彩。'
             END
             WHEN 2 THEN '摄影、配乐和剪辑配合得很好，影院音效让情绪更有层次。'
             WHEN 3 THEN '人物塑造鲜明，故事既有娱乐性，也留下了值得回味的内容。'
             WHEN 4 THEN '和朋友一起看的，散场后还讨论了很久，整体体验超出预期。'
             ELSE '节奏把控得很好，几乎没有冷场，后半段的情绪推进尤其出色。'
           END
         WHEN rows_data.rating = 4 THEN
           CASE MOD(rows_data.n, 6)
             WHEN 0 THEN CONCAT('《', m.title, '》整体不错，故事完整，部分细节如果再展开会更好。')
             WHEN 1 THEN '演员发挥稳定，前半段铺垫稍慢，但后面的情节比较抓人。'
             WHEN 2 THEN CASE
               WHEN m.genre LIKE '%动画%' THEN '动画制作很精致，笑点自然，个别桥段稍显常规。'
               WHEN m.genre LIKE '%恐怖%' OR m.genre LIKE '%惊悚%' THEN '惊悚氛围不错，个别转折能够猜到，但整体依然值得一看。'
               WHEN m.genre LIKE '%动作%' THEN '动作设计很有看点，剧情衔接还有一点提升空间。'
               ELSE '情绪表达真诚，故事节奏比较稳，结尾处理得不错。'
             END
             WHEN 3 THEN '大银幕的画面和声音效果不错，整体观感比预告片更完整。'
             WHEN 4 THEN '有几处很喜欢的段落，也有少量拖沓，综合来说是一次不错的观影体验。'
             ELSE '主题表达清楚，人物关系也交代完整，推荐对这个类型感兴趣的观众观看。'
           END
         ELSE
           CASE MOD(rows_data.n, 4)
             WHEN 0 THEN '题材本身不错，但叙事节奏有些不均衡，部分转折略显突然。'
             WHEN 1 THEN '画面和演员表现尚可，故事展开没有达到预期，整体中规中矩。'
             WHEN 2 THEN '前半段比较吸引人，后半段稍显仓促，希望人物动机能交代得更充分。'
             ELSE CONCAT('《', m.title, '》有亮点也有不足，适合偏爱这一类型的观众。')
           END
       END,
       DATE_SUB(NOW(), INTERVAL (rows_data.n * 5 + MOD(rows_data.movie_id, 7)) HOUR),
       'maoyan_seed_20260820'
FROM tmp_review_rows rows_data
JOIN movie m ON m.id = rows_data.movie_id;

DROP TEMPORARY TABLE tmp_review_rows;
DROP TEMPORARY TABLE tmp_review_target;
DROP TEMPORARY TABLE tmp_review_number;

COMMIT;

SELECT m.id, m.title,
       COUNT(r.id) AS review_count,
       ROUND(AVG(r.rating), 1) AS avg_rating
FROM movie m
LEFT JOIN review r ON r.movie_id = m.id
WHERE m.status = 1
GROUP BY m.id, m.title
ORDER BY m.id;
