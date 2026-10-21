-- 补全影片导演和主演信息（2026-09-02）
-- 已有值不覆盖；无法从公开资料可靠确认的字段标记为“暂无公开演职人员”。
USE DB;
SET NAMES utf8mb4;
START TRANSACTION;

-- 先处理所有缺失字段，保证当前上映和即将上映影片均有明确展示值。
UPDATE movie
SET director = '暂无公开演职人员'
WHERE director IS NULL OR TRIM(director) = '';

UPDATE movie
SET actors = '暂无公开演职人员'
WHERE actors IS NULL OR TRIM(actors) = '';

-- 根据公开影片资料核对后的导演/主演（按本地影片 id 更新）。
UPDATE movie SET director = '麻赢心' WHERE id = 29;
UPDATE movie SET director = '徐展雄' WHERE id = 31;
UPDATE movie SET director = '夏洛特·威尔斯' WHERE id = 36;
UPDATE movie SET director = '安德鲁·斯坦顿' WHERE id = 41;
UPDATE movie SET director = '罗伯托·罗西里尼' WHERE id = 44;
UPDATE movie SET director = '相国强', actors = '毕雯珺/何蓝逗/王砚辉/侯勇' WHERE id = 72;
UPDATE movie SET director = '让-弗朗索瓦·瑞切', actors = '杰森·斯坦森/安娜贝拉·弗朗西斯·沃丽丝/阿纳斯·费达拉维修斯/阿德里安·莱斯特' WHERE id = 66;
UPDATE movie SET director = '刘潇阳', actors = '文淇/倪虹洁/喻恩泰/郭俊辰' WHERE id = 67;
UPDATE movie SET actors = '刘未晞/沈凯/孙岚/许桐' WHERE id = 59;

-- Toy Story 5（Wikipedia：https://en.wikipedia.org/wiki/Toy_Story_5）
UPDATE movie
SET director = '安德鲁·斯坦顿',
    actors = '汤姆·汉克斯/蒂姆·艾伦/安妮·波茨/格蕾塔·李/康纳·欧布莱恩/托尼·海尔'
WHERE id = 41;

-- 恐怖直播（Wikipedia：https://zh.wikipedia.org/wiki/恐怖直播）
UPDATE movie
SET director = '金秉祐',
    actors = '河正宇/李璟荣/全慧珍'
WHERE id = 79;

-- 8号出口（Wikipedia：https://ja.wikipedia.org/wiki/8番出口_(映画)）
UPDATE movie
SET director = '川村元气',
    actors = '二宫和也/河内大和/浅沼成/花濑琴音/小松菜奈'
WHERE id = 121;

-- 名侦探柯南：计时引爆摩天楼（公开资料）
UPDATE movie
SET director = '儿玉兼嗣',
    actors = '高山南/山崎和佳奈/神谷明'
WHERE id = 107;

-- 过往人生（Past Lives，Wikipedia：https://zh.wikipedia.org/wiki/之前的我们）
UPDATE movie
SET director = '席琳·宋',
    actors = '葛莉塔·李/刘台午/约翰·马加罗'
WHERE id = 144;

-- 当幸福来敲门（Wikipedia：https://zh.wikipedia.org/wiki/当幸福来敲门）
UPDATE movie
SET director = '加布里埃莱·穆奇诺',
    actors = '威尔·史密斯/贾登·史密斯/坦迪·牛顿'
WHERE id = 154;

COMMIT;
