-- 更新课程演示可购买场次，不删除历史排片、订单或用户数据。可重复执行。
USE DB;
SET NAMES utf8mb4;
DROP TEMPORARY TABLE IF EXISTS demo_schedule_movie;
CREATE TEMPORARY TABLE demo_schedule_movie AS
SELECT id,base_price,ROW_NUMBER() OVER(ORDER BY id) AS position
FROM (SELECT id,base_price FROM movie WHERE status=1 AND release_date<=CURDATE()
      AND COALESCE(duration,120)<=220 ORDER BY id LIMIT 6) selected;
UPDATE movie m JOIN demo_schedule_movie d ON d.id=m.id
SET m.offline_date=GREATEST(COALESCE(m.offline_date,CURDATE()),DATE_ADD(CURDATE(),INTERVAL 14 DAY));
SET @demo_movie_count=(SELECT COUNT(*) FROM demo_schedule_movie);
INSERT INTO session(movie_id,hall_id,show_time,price,status)
WITH RECURSIVE days AS (SELECT 1 AS n UNION ALL SELECT n+1 FROM days WHERE n<7),
slots AS (SELECT 10 AS hour UNION ALL SELECT 14 UNION ALL SELECT 18),
selected_halls AS (SELECT id FROM hall ORDER BY id LIMIT 4)
SELECT m.id,h.id,DATE_ADD(DATE_ADD(CURDATE(),INTERVAL d.n DAY),INTERVAL t.hour HOUR),COALESCE(m.base_price,45),1
FROM days d CROSS JOIN slots t CROSS JOIN selected_halls h JOIN demo_schedule_movie m
ON m.position=1+MOD(h.id+d.n+t.hour,NULLIF(@demo_movie_count,0))
WHERE NOT EXISTS(
 SELECT 1 FROM session old JOIN movie om ON om.id=old.movie_id
 WHERE old.hall_id=h.id AND old.status=1
 AND old.show_time<DATE_ADD(DATE_ADD(DATE_ADD(CURDATE(),INTERVAL d.n DAY),INTERVAL t.hour HOUR),INTERVAL 230 MINUTE)
 AND DATE_ADD(old.show_time,INTERVAL (COALESCE(om.duration,120)+10) MINUTE)>DATE_ADD(DATE_ADD(CURDATE(),INTERVAL d.n DAY),INTERVAL t.hour HOUR)
);
DROP TEMPORARY TABLE demo_schedule_movie;
INSERT INTO reward_task(title,description,task_type,reward_type,reward_amount,min_amount,target_count,start_date,end_date,status)
SELECT '体验任务：完善个人资料','填写姓名、邮箱、性别和年龄后领取演示满减券。','PROFILE_COMPLETE','CASH',10,30,1,CURDATE(),DATE_ADD(CURDATE(),INTERVAL 60 DAY),1
WHERE NOT EXISTS(SELECT 1 FROM reward_task WHERE title='体验任务：完善个人资料' AND status=1 AND end_date>=CURDATE());
INSERT INTO reward_task(title,description,task_type,reward_type,reward_amount,min_amount,target_count,start_date,end_date,status)
SELECT '体验任务：完成一次购票','完成一笔电影或演唱会订单后领取演示满减券。','PURCHASE_COUNT','CASH',5,20,1,CURDATE(),DATE_ADD(CURDATE(),INTERVAL 60 DAY),1
WHERE NOT EXISTS(SELECT 1 FROM reward_task WHERE title='体验任务：完成一次购票' AND status=1 AND end_date>=CURDATE());
