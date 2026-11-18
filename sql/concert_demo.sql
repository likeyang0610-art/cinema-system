-- 可选演示数据；仅在含 u001/u002 的课程示例数据库执行，不创建真实业务公司。
-- 先执行 concert_increment.sql；重复执行不重复添加。
USE DB;
SET NAMES utf8mb4;
SET @demo_owner=(SELECT id FROM `user` WHERE username='u001' LIMIT 1);
SET @demo_member=(SELECT id FROM `user` WHERE username='u002' LIMIT 1);
INSERT INTO concert_agency(owner_id,name,license_no,contact_name,contact_phone,status,review_note,reviewed_at)
SELECT @demo_owner,'星河现场（演示公司）','DEMO-NOT-A-REAL-LICENSE','演示联系人','000-0000','APPROVED','课程示例，非真实入驻审核',NOW()
WHERE @demo_owner IS NOT NULL AND NOT EXISTS(SELECT 1 FROM concert_agency WHERE owner_id=@demo_owner);
SET @demo_agency=(SELECT id FROM concert_agency WHERE owner_id=@demo_owner AND license_no='DEMO-NOT-A-REAL-LICENSE');
INSERT INTO concert_artist(agency_id,name,introduction)
SELECT @demo_agency,'星河乐队','虚构演示艺人，以现场音乐与你相遇。'
WHERE @demo_agency IS NOT NULL AND NOT EXISTS(SELECT 1 FROM concert_artist WHERE agency_id=@demo_agency AND name='星河乐队');
SET @demo_artist=(SELECT id FROM concert_artist WHERE agency_id=@demo_agency AND name='星河乐队' LIMIT 1);
INSERT IGNORE INTO concert_artist_member(artist_id,user_id)
SELECT @demo_artist,@demo_member WHERE @demo_artist IS NOT NULL AND @demo_member IS NOT NULL;
INSERT INTO concert_event(artist_id,title,description,status)
SELECT @demo_artist,'星河 · 今夜有光 巡回演唱会','一场属于城市夜晚的音乐相聚。\n选择喜欢的票档，和朋友一起抵达现场。\n本演出为课程系统演示，不销售真实门票。','PUBLISHED'
WHERE @demo_artist IS NOT NULL AND NOT EXISTS(SELECT 1 FROM concert_event WHERE artist_id=@demo_artist AND title='星河 · 今夜有光 巡回演唱会');
SET @demo_event=(SELECT id FROM concert_event WHERE artist_id=@demo_artist AND title='星河 · 今夜有光 巡回演唱会' LIMIT 1);
INSERT INTO concert_session(event_id,city,venue,show_time,sale_start,sale_end)
SELECT @demo_event,'济南','星河音乐中心（演示场馆）',DATE_ADD(CURDATE(),INTERVAL 14 DAY)+INTERVAL 19 HOUR,DATE_SUB(NOW(),INTERVAL 1 DAY),DATE_ADD(CURDATE(),INTERVAL 14 DAY)+INTERVAL 18 HOUR
WHERE @demo_event IS NOT NULL AND NOT EXISTS(SELECT 1 FROM concert_session WHERE event_id=@demo_event AND city='济南');
INSERT INTO concert_session(event_id,city,venue,show_time,sale_start,sale_end)
SELECT @demo_event,'青岛','海岸音乐馆（演示场馆）',DATE_ADD(CURDATE(),INTERVAL 21 DAY)+INTERVAL 19 HOUR,DATE_SUB(NOW(),INTERVAL 1 DAY),DATE_ADD(CURDATE(),INTERVAL 21 DAY)+INTERVAL 18 HOUR
WHERE @demo_event IS NOT NULL AND NOT EXISTS(SELECT 1 FROM concert_session WHERE event_id=@demo_event AND city='青岛');
INSERT INTO concert_ticket_tier(session_id,name,price,capacity,remaining)
SELECT s.id,'看台票',180,300,300 FROM concert_session s WHERE s.event_id=@demo_event AND NOT EXISTS(SELECT 1 FROM concert_ticket_tier t WHERE t.session_id=s.id AND t.name='看台票');
INSERT INTO concert_ticket_tier(session_id,name,price,capacity,remaining)
SELECT s.id,'内场票',380,120,120 FROM concert_session s WHERE s.event_id=@demo_event AND NOT EXISTS(SELECT 1 FROM concert_ticket_tier t WHERE t.session_id=s.id AND t.name='内场票');
