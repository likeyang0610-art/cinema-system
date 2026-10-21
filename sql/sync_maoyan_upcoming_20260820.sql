-- 猫眼电影“济南 / 即将上映”完整分页同步快照
-- 数据来源：https://www.maoyan.com/films?showType=2
-- 抓取时间：2026-08-20；共 123 部（7 页）
-- status: 0 已下映，1 正在热映，2 即将上映

USE DB;
SET NAMES utf8mb4;
START TRANSACTION;

DROP TEMPORARY TABLE IF EXISTS tmp_maoyan_upcoming;
CREATE TEMPORARY TABLE tmp_maoyan_upcoming (
  sort_order INT PRIMARY KEY,
  maoyan_id BIGINT NOT NULL,
  title VARCHAR(100) NOT NULL,
  poster_url VARCHAR(255) NOT NULL,
  UNIQUE KEY uk_tmp_upcoming_title (title)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

INSERT INTO tmp_maoyan_upcoming (sort_order, maoyan_id, title, poster_url) VALUES
  (1,1552202,'碟仙怪谈','https://p0.pipi.cn/mediaplus/friday_image_fe/e42958bfe32e323e79374ce31039ddb9182ef.jpg'),
  (2,1457164,'昏头转向','https://p0.pipi.cn/mediaplus/friday_image_fe/e42958bfe3214d3e79392a274a665650befac.jpeg'),
  (3,1543577,'土豆侠之我要当大侠','https://p0.pipi.cn/mediaplus/friday_image_fe/e42958bfe3214d49487f07d66d2720d4a6adc.jpg'),
  (4,1518316,'大秦文公','https://p0.pipi.cn/mediaplus/bigdata_mmdb_mmdbtask/e42958bfe328d3f87b05113de297cd399f86f.jpg'),
  (5,1299053,'爸爸咪呀','https://p0.pipi.cn/mediaplus/friday_image_fe/e42958bfb788d3a219160dbba72bd0ce53b25.jpg'),
  (6,1429933,'大唐妖探','https://p0.pipi.cn/mediaplus/friday_image_fe/e42958bf6e3e325c294a18b81606da352c5a7.jpeg'),
  (7,1599810,'阴阳路惊魂','https://p0.pipi.cn/mediaplus/friday_image_fe/e42958b73e74a1d7e477e1131cfcdcafbf77b.jpg'),
  (8,1528445,'床下有人4','https://p0.pipi.cn/mediaplus/bigdata_mmdb_mmdbtask/e4295825b814a125ce6cb428b0f0d427f41a1.jpg'),
  (9,1526737,'古村迷宅','https://p0.pipi.cn/mediaplus/friday_image_fe/e42958bf8d377e8dd452941dbca340c72c3c2.jpg'),
  (10,1552835,'古宅绣花鞋','https://p0.pipi.cn/mediaplus/friday_image_fe/0fa3343d7f0e32d8a13e79a5fc630634f8554.jpg'),
  (11,1672805,'血纸咒怨','https://p0.pipi.cn/mediaplus/friday_image_fe/e42958b75be14dc73578b1a0ca7cf741638a0.jpg'),
  (12,1291931,'双面新娘','https://p0.pipi.cn/mediaplus/friday_image_fe/e429583d4eac8b14dcd7e4760d4f8bfa63f7c.jpg'),
  (13,1616154,'夜钓实录','https://p0.pipi.cn/mediaplus/friday_image_fe/e429585b5295c24ea96b1b1602702c8cb319b.jpg'),
  (14,1297,'肖申克的救赎','https://p0.pipi.cn/mediaplus/bigdata_mmdb_mmdbtask/e42958bf6e39a13de23de206a77aca44a93d4.jpg'),
  (15,1528327,'数到三','https://p0.pipi.cn/mediaplus/friday_image_fe/e42958bfe329a125cb374c0166b8b2dc0710c.jpg'),
  (16,1604422,'怪屋','https://p0.pipi.cn/mediaplus/friday_image_fe/e42958bf15d9a14948ac6c49b12ac7beaaf71.jpg'),
  (17,1365174,'密档','https://p0.pipi.cn/mediaplus/friday_image_fe/e42958b784577e5c2972a97b68106c114e73f.jpg'),
  (18,1597419,'红衣女孩','https://p0.pipi.cn/mediaplus/friday_image_fe/e429584e8b077e52943de226cc2b4ddf20c9d.jpg'),
  (19,1584272,'小米的心事','https://p0.pipi.cn/mediaplus/friday_image_fe/e42958b749405177e18014b39ad46eb48aee2.jpg'),
  (20,1489685,'黑楼凶魂','https://p0.pipi.cn/mediaplus/friday_image_fe/e42958255295c21fae19bfe66c21183be2397.jpg'),
  (21,1608228,'肆条','https://p0.pipi.cn/mediaplus/friday_image_fe/e42958b7e328d33f67fcf4e09827d987eddc4.jpg'),
  (22,1413761,'时代宠儿','https://p0.pipi.cn/mediaplus/friday_image_fe/e42958bfb789a1d8189a13efd6329a989b5f6.jpg'),
  (23,1502283,'我向国旗敬礼','https://p0.pipi.cn/mmdb/54ecde718d3923030c395b40427140933789d.jpg'),
  (24,1543699,'酒店404惊魂','https://p0.pipi.cn/mediaplus/friday_image_fe/e429585bb780518dd4845734ee4107ae47fe8.jpg'),
  (25,1595715,'怨宅','https://p0.pipi.cn/mediaplus/friday_image_fe/e429585b15d0518dd470487c6751fdf11a88b.jpg'),
  (26,75313,'杀死比尔：血色全传','https://p0.pipi.cn/mediaplus/friday_image_fe/e42958bf25c8d3392a77e1145c96e0403d1fe.jpg'),
  (27,1552593,'怒之杀','https://p0.pipi.cn/mediaplus/friday_image_fe/e42958bf77e5c29a13845742c444931eb3ba4.jpg'),
  (28,1552177,'燃烧吧！爸爸','https://p0.pipi.cn/mediaplus/friday_image_fe/e42958bf14d4a16b1b52945aab69ce0026c35.jpg'),
  (29,1532842,'孤楼夜幽灵','https://p0.pipi.cn/mediaplus/friday_image_fe/e42958bfe326e370486b1b56c530b9770317b.jpg'),
  (30,1505511,'渔村之恋','https://p0.pipi.cn/mediaplus/friday_image_fe/e42958bf77e6e372a9d818a425d62a03fb827.jpg'),
  (31,1589499,'我们好像在哪见过','https://p0.pipi.cn/mediaplus/friday_image_fe/e42958bfea45c27f0770486384c0660275b6b.jpg'),
  (32,1560007,'惊魂迷影','https://p0.pipi.cn/mediaplus/friday_image_fe/e42958bf8d38d35294bd6d290874b7c9e36ac.JPG'),
  (33,1413650,'我想留在你身边','https://p0.pipi.cn/mediaplus/friday_image_fe/e42958bf77e77ec735fcf4d073a872474a2ac.jpg'),
  (34,1569174,'偷偷喜欢你','https://p0.pipi.cn/mediaplus/friday_image_fe/e42958bf8d35c2b24e49482ae1aef18dd207d.jpg'),
  (35,1599102,'浪花儿','https://p0.pipi.cn/mediaplus/friday_image_fe/e42958bf77e6e3fa465b280da0c5e2c1e8ef8.jpg'),
  (36,1552153,'影子新娘','https://p0.pipi.cn/mediaplus/friday_image_fe/e42958b70518d35b2814dcb00600a13ad41f0.jpg'),
  (37,1622978,'主场','https://p0.pipi.cn/mediaplus/friday_image_fe/e42958258d314d25cb5be78c94f0b880dfea5.jpg'),
  (38,1584244,'红衣新娘·恶噬','https://p0.pipi.cn/mediaplus/friday_image_fe/e4295825051ea4b786b8191ca4332ba0cfe59.jpg'),
  (39,1607076,'明月照他乡','https://p0.pipi.cn/mediaplus/mobile_android_pro/0fa3346e3e7e328014392ac3e31c3b0f32871.jpg'),
  (40,1500516,'恐怖直播','https://p0.pipi.cn/basicdata/54ecdedd53751bbe2a1789007e933f436ceb5.jpg'),
  (41,1533022,'红衣新娘','https://p0.pipi.cn/mediaplus/friday_image_fe/e42958258b08d3160dea40966fe87a9aa341b.jpeg'),
  (42,1595579,'洗女传说','https://p0.pipi.cn/mediaplus/friday_image_fe/e42958b7d8a14d82bf5c29d4971b36eaa042f.jpg'),
  (43,1594318,'蝉衣','https://p0.pipi.cn/mediaplus/friday_image_fe/e4295825d8a6e3bd6dd7e43c5851c74f45c37.jpg'),
  (44,1545621,'铁达妮的号','https://p0.pipi.cn/mediaplus/friday_image_fe/e42958bf4a10519a139fd197b0cbd17e18c52.jpg'),
  (45,1683420,'倒“忌”时','https://p0.pipi.cn/mediaplus/friday_image_fe/e42958b73d677e77e177e1edcaa2005074ed0.jpg'),
  (46,1505673,'图云关','https://p0.pipi.cn/mediaplus/friday_image_fe/0fa3349a5290511fae6b1b026b5e1694d2d2a.jpg'),
  (47,1519907,'熊猫守护者','https://p0.pipi.cn/mediaplus/friday_image_fe/e42958258d30513d696cb4500664af413ed25.jpg'),
  (48,1552192,'诡镇','https://p0.pipi.cn/mediaplus/friday_image_fe/e42958258b0e323de2ac6ce1ef73e937fbdee.jpg'),
  (49,1522612,'喂喂喂，足球队','https://p0.pipi.cn/mediaplus/friday_image_fe/e42958b7e32e3277e1ce6335e6751de4d84e0.png'),
  (50,1530820,'消失的碎片','https://p0.pipi.cn/mediaplus/friday_image_fe/e429585b15d8d3e327a21992e27bdf9353e6d.jpg'),
  (51,1516940,'象行记','https://p0.pipi.cn/mediaplus/friday_image_fe/e42958b7e329a1374c9a137075f54744669ba.jpg'),
  (52,1528455,'我的身后是祖国','https://p0.pipi.cn/mediaplus/friday_image_fe/e42958bf25cea46e3893b6885d7050f6350b7.jpg'),
  (53,1529836,'床下有人5','https://p0.pipi.cn/mediaplus/friday_image_fe/e429583db7805180149a13bd08dbd85afc97c.jpg'),
  (54,1552737,'半夜叫你别回头3','https://p0.pipi.cn/mediaplus/mobile_android_pro/0fa334fcc8b05149488457c3e31c3b0fc451e.jpg'),
  (55,1632662,'通灵惊魂','https://p0.pipi.cn/mediaplus/friday_image_fe/e42958b7801e32fcf414dce7d2e7b860dce4f.JPG'),
  (56,1491730,'狼牙行动','https://p0.pipi.cn/mediaplus/friday_image_fe/e429583d4a177e25ced81826ba03ddf41fb85.jpg'),
  (57,1498217,'凶宅怪谈','https://p0.pipi.cn/mediaplus/friday_image_fe/e42958b7b7805114dc529480af9c96ec17e33.jpg'),
  (58,1365977,'无可替代的你','https://p0.pipi.cn/mediaplus/friday_image_fe/e42958b71fa051fcf46cb4176ec3ea0956beb.jpg'),
  (59,1584237,'红衣新娘·子怨','https://p0.pipi.cn/mediaplus/friday_image_fe/e42958bf25ce323de280145a9c99c6c3c8b43.jpg'),
  (60,1552841,'无名鼠辈','https://p0.pipi.cn/mediaplus/friday_image_fe/e429583d77ebf88dd482bfc626d557259e1bc.jpg'),
  (61,1550284,'新手指南','https://p0.pipi.cn/mediaplus/friday_image_fe/0fa3349a529ea4bf88fcf4c166c4bbdadcd85.jpg'),
  (62,1491711,'流浪地球3','https://p0.pipi.cn/mmdb/fb7386929ab5bfb12dbe2a0f7cee6d639cde0.jpg'),
  (63,1622919,'韩城赵字号','https://p0.pipi.cn/mediaplus/friday_image_fe/e42958bf9a1c8b8014801498898a148acbe55.jpeg'),
  (64,1632588,'追逐雨后的彩虹','https://p0.pipi.cn/mediaplus/friday_image_fe/e42958bf77e6e378b15294abc6eb9bc8cf9cc.jpg'),
  (65,1732854,'逆锋','https://p0.pipi.cn/mediaplus/friday_image_fe/e42958bfea4b816e388dd461adbc63e901cea.jpg'),
  (66,1543770,'蜡笔小新：灼热的春日部舞者们','https://p0.pipi.cn/mediaplus/friday_image_fe/0fa3345cb780518dd4b8197d5f5f8f97aa6b2.jpg'),
  (67,1525896,'千金不换','https://p0.pipi.cn/mediaplus/friday_image_fe/e429584e8b0f8777e119bfec7c91eb551b9fc.jpg'),
  (68,1501767,'蛮荒禁地','https://p0.pipi.cn/mediaplus/friday_image_fe/e4295825051e3277e15b280a38dd8f891d361.jpg'),
  (69,16032,'名侦探柯南：计时引爆摩天楼','https://p0.pipi.cn/mediaplus/friday_image_fe/0fa3345c4ea5c277e1a2195a1e672b36258a7.jpg'),
  (70,1439044,'澎湖海战','https://p0.pipi.cn/mediaplus/friday_image_fe/e429585bb816e378b182bf63546f86435adc3.jpg'),
  (71,1371106,'敦煌英雄','https://p0.pipi.cn/mmdb/fb73869202f2ff0faf5015800fe3f1c595262.jpg'),
  (72,1429503,'火星计划','https://p0.pipi.cn/basicdata/54ecdedd5375bf8d33cf3ed970056d555e0be.jpg'),
  (73,1528975,'小猪佩奇·完美假期','https://p0.pipi.cn/mediaplus/friday_image_fe/e429583d051bf8a2198d3e02ebde50c66f961.jpg'),
  (74,1461184,'老江湖','https://p0.pipi.cn/mmdb/fb7386be71fddd51bae19b6d26e845815ba32.jpg'),
  (75,1584723,'为我的心动买单','https://p0.pipi.cn/mediaplus/friday_image_fe/e429585bea477eea4078b1d98746fa9171f15.jpg'),
  (76,1518012,'谎言之躯','https://p0.pipi.cn/mediaplus/friday_image_fe/0fa3346eb8114d7f0709c3d5e0c83aa038cc5.jpg'),
  (77,672294,'大圣崛起','https://p0.pipi.cn/mediaplus/friday_image_fe/e42958b76e38d377e1ea40b40a3ce305cfffd.jpg'),
  (78,1531007,'初吻','https://p0.pipi.cn/mediaplus/friday_image_fe/0fa334145290514ea9bf88d056f545d811dda.jpg'),
  (79,1490020,'转念花开','https://p0.pipi.cn/mmdb/fb738651ecd2ff339ef0ee5ba4043ce0698f7.jpg'),
  (80,1594037,'心犬相随','https://p0.pipi.cn/mediaplus/friday_image_fe/e42958251faea45b2825cb98631a87d7b547d.jpg'),
  (81,1502895,'我是霸王龙2：无敌霸王龙','https://p0.pipi.cn/mediaplus/friday_image_fe/0fa3345b1fa9a125ce3e791d126fdf1468ba2.jpg'),
  (82,1491455,'好好的','https://p0.pipi.cn/mediaplus/friday_image_fe/e429585b77ef873e7925cea1d2a6d12a1e4e7.jpg'),
  (83,1546367,'8号出口','https://p0.pipi.cn/mediaplus/friday_image_fe/0fa3345c14d6e315d5160dda34abea73841c2.jpg'),
  (84,1552906,'神探之痕迹','https://p0.pipi.cn/mediaplus/bigdata_mmdb_mmdbtask/0fa3345c8d34a14ea909c32621d3a22d46436.png'),
  (85,1491824,'沙海之门','https://p0.pipi.cn/mmdb/54ecde710fa51be5bc92350cacc5471f19a29.jpg'),
  (86,1584189,'偷偷藏不住','https://p0.pipi.cn/mediaplus/friday_image_fe/e42958bf5c26e380149a1313036abff4cb809.jpg'),
  (87,1376912,'以父亲之名','https://p0.pipi.cn/mmdb/54ecde0206d0fa2c95f0eeb8f0e4db8fa93d8.jpg'),
  (88,1535004,'昨日青春','https://p0.pipi.cn/mediaplus/friday_image_fe/0fa3345c14d4a13d6914dcca1ee5c1d194747.jpg'),
  (89,1469785,'入型入格','https://p0.pipi.cn/mmdb/fb7386922ff2ff87a9d2360d9e0e9b9695186.jpg'),
  (90,1463806,'1840','https://p0.pipi.cn/mediaplus/friday_image_fe/e429583d0519a109c3f87b4d4a8963c788fcd.jpg'),
  (91,1604748,'什么意思夫妇','https://p0.pipi.cn/mediaplus/friday_image_fe/0fa33414ea46e3bd6d78b1b9268f68823ba7e.jpg'),
  (92,1567952,'哀牢山禁地','https://p0.pipi.cn/mediaplus/friday_image_fe/0fa334149a114d01e84a18caf524c40a79f20.jpg'),
  (93,1568094,'旺铺开业指南','https://p0.pipi.cn/mediaplus/friday_image_fe/e4295825051529d818e327ede27ac3846e62e.jpg'),
  (94,1370922,'爸爸，让我再爱你一次','https://p0.pipi.cn/mediaplus/friday_image_fe/0fa334258b04a193b6b81914b46a5445d43b5.jpg'),
  (95,1488833,'X的故事','https://p0.pipi.cn/mmdb/54ecde9a2ff51bbe12030c90cb2ba3c8f2d46.jpg'),
  (96,1528908,'如意饭店','https://p0.pipi.cn/mediaplus/bigdata_mmdb_mmdbtask/0fa3343d3d6c8b82bf4a18c1359b5f505ea49.jpg'),
  (97,1545361,'复仇公主斯嘉丽','https://p0.pipi.cn/mediaplus/friday_image_fe/0fa3345c051e3293b678b1da34abea7353c0d.jpg'),
  (98,1578266,'重生2','https://p0.pipi.cn/mediaplus/friday_image_fe/e42958bf6e34a1bd6d6cb4b99bc05bb6abdb8.jpeg'),
  (99,1500853,'白衣逆行者','https://p0.pipi.cn/mediaplus/friday_image_fe/0fa334b7845ea44ea9d7e405f6ed6159fc774.jpg'),
  (100,1471072,'野象小姐','https://p0.pipi.cn/mediaplus/friday_image_fe/cdf05c143e75c201e8374c024255b39607a7f.jpg'),
  (101,1499664,'愤怒的老虎','https://p0.pipi.cn/mediaplus/friday_image_fe/0fa3345b15d77ece6315d5b3e1709a4055bed.jpg'),
  (102,1510281,'坠落2：死点','https://p0.pipi.cn/mediaplus/friday_image_fe/e42958bf15d6e36cb45be7e7a582696307102.jpg'),
  (103,1501772,'活久久','https://p0.pipi.cn/mediaplus/friday_image_fe/e4295825bf88d3fa46fa46e870c42a549d65d.jpg'),
  (104,1502289,'我们仅有一次的人生','https://p0.pipi.cn/mediaplus/friday_image_fe/e42958bf5c26e325ce3cbc3e84073ba848fc6.jpg'),
  (105,1617791,'开个玩笑','https://p0.pipi.cn/mediaplus/friday_image_fe/e42958255be5c293b614dc291cbad5be5f8cd.jpg'),
  (106,1320415,'过往人生','https://p0.pipi.cn/mediaplus/friday_image_fe/0fa3345c5298d31faec8bedd73024d0ebcedc.jpg'),
  (107,1527913,'纸盒藏迷','https://p0.pipi.cn/mediaplus/friday_image_fe/e429585b4948d36cb4160db3e56dc6d39b5b3.jpg'),
  (108,1522538,'开端之送不到的快递','https://p0.pipi.cn/mediaplus/friday_image_fe/e429583d15d9a184578dd464aced5d735ca04.jpeg'),
  (109,1256044,'戴帽子的猫','https://p0.pipi.cn/mediaplus/bigdata_mmdb_mmdbtask/0fa334b7fcf6e3374c01e856b49cec31dece1.png'),
  (110,1489955,'躺平俱乐部','https://p0.pipi.cn/mmdb/54ecde027e1ddd5bf1af33d10b2b060a75ac3.jpg'),
  (111,1373968,'快跑！孩子','https://p0.pipi.cn/mediaplus/friday_image_fe/e429583d1fa8d33f67ce636a18abea7ba0f37.jpg'),
  (112,1581846,'死亡禁区实录','https://p0.pipi.cn/mediaplus/friday_image_fe/e429583df87051160dfa460ec483e4ea2b52f.jpg'),
  (113,1515510,'呼吸','https://p0.pipi.cn/mediaplus/friday_image_fe/0fa3345c14d051e327ce63ab600defa2c7ec3.jpg'),
  (114,1427824,'斩毒突击','https://p0.pipi.cn/mediaplus/friday_image_fe/e429582514de325b2809c38543db5990cec4f.jpg'),
  (115,1385721,'护你周全','https://p0.pipi.cn/mediaplus/friday_image_fe/0fa33414d8a77efcf46b1b938e4cdf4f6d41a.jpg'),
  (116,1528650,'当幸福来敲门','https://p0.pipi.cn/mediaplus/friday_image_fe/0fa3345c5c28d38b0715d5387d54b318f43fc.jpg'),
  (117,1505531,'恐爱','https://p0.pipi.cn/basicdata/54ecde33f2a5bf230fecd88abe3b17be4726b.jpg'),
  (118,1543619,'殇局','https://p0.pipi.cn/mediaplus/friday_image_fe/0fa334254a16e33d696b1bd5e0c83aa045c3a.jpg'),
  (119,1604797,'念念不相忘','https://p0.pipi.cn/mediaplus/friday_image_fe/e429585b4945c2529477e1579756ca94dadb9.jpg'),
  (120,1575736,'狠家伙','https://p0.pipi.cn/mediaplus/friday_image_fe/e42958250516e315d56e38912ec0998c736ca.jpg'),
  (121,1655214,'一人之下·绵山血战','https://p0.pipi.cn/mediaplus/friday_image_fe/e42958b71fa8d37f07fa465870309c39d89c4.jpeg'),
  (122,1576940,'101金库','https://p0.pipi.cn/mediaplus/friday_image_fe/0fa334bfbf877e6b1bfcf4525db6bbf871d4c.png'),
  (123,1606762,'王者荣耀大电影','https://p0.pipi.cn/mediaplus/friday_image_fe/0fa3346e8b077e5b2893b6e8a9ec1684a9692.png');

-- 已存在的同名影片改为即将上映；历史订单、评论和场次均保留。
UPDATE movie m
JOIN tmp_maoyan_upcoming t ON t.title = m.title
SET m.status = 2, m.poster_url = t.poster_url;

-- 插入片库中尚不存在的待映影片。猫眼待映列表未公开档期的影片保留 NULL，不编造日期。
INSERT INTO movie
  (title, genre, duration, director, actors, release_date, base_price, description, poster_url, status)
SELECT t.title, '待定', NULL, NULL, NULL, NULL, 0,
       CONCAT('《', t.title, '》已列入猫眼济南即将上映片单，更多影片资料将在定档后补充。'),
       t.poster_url, 2
FROM tmp_maoyan_upcoming t
WHERE NOT EXISTS (SELECT 1 FROM movie m WHERE m.title = t.title);

-- 首屏 18 部影片的猫眼详情资料。
UPDATE movie SET genre='恐怖/惊悚',duration=88,director='柳航',actors='任子豪/彭慧慧/罗琳/罗朝辉',release_date='2026-08-21',base_price=38,description='入夜后的青云镇纸人抬棺、碟仙索命，探长柳木勺与同伴必须在恶灵完全降临前破解诅咒。' WHERE title='碟仙怪谈';
UPDATE movie SET genre='喜剧',duration=90,director='吴俊贤/季海涛',actors='王广源/衣云鹤/陈创',release_date='2026-08-21',base_price=37,description='两个单身汉意外搅黄订婚计划，十二小时内误会与冲突接连升级，海边小镇变成疯狂男人的修罗场。' WHERE title='昏头转向';
UPDATE movie SET genre='动画',duration=88,director='郭鹏',actors='沈达威/孙铭泽/杨进/韩雨泽/孙露',release_date='2026-08-21',base_price=36,description='榕城危机突然爆发，土豆侠独自追查真相，却一步步踏入早已布好的陷阱。' WHERE title='土豆侠之我要当大侠';
UPDATE movie SET genre='历史/剧情',duration=114,director='王洋',actors='张陆/徐箭/赵晓明/郑中玉',release_date='2026-08-21',base_price=40,description='年轻的大秦文公率领秦人东进关中，为秦国大出天下奠定第一块基石。' WHERE title='大秦文公';
UPDATE movie SET genre='奇幻/喜剧/剧情',duration=92,director='陈晓鸣',actors='吴启华/傅首尔/郭金豪/杨天睿',release_date='2026-08-21',base_price=38,description='小学生唐棒棒的生日愿望意外成真，他必须担起责任、找回妈妈并破解魔咒。' WHERE title='爸爸咪呀';
UPDATE movie SET genre='动画/喜剧/悬疑/奇幻',duration=117,director='程腾',actors='雷淞然/张呈/蔡海婷/张喆',release_date='2026-08-22',base_price=36,description='天才少年狄少与狼妖捕快阿萨被迫组队，在奇幻长安城中追查一桩离奇命案。' WHERE title='大唐妖探';
UPDATE movie SET genre='恐怖/惊悚/悬疑',duration=93,director='徐俊',actors='何雨宸/黄城/傅天/单明凯',release_date='2026-08-26',base_price=38,description='永夜诡镇阴阳路有进无出，访客为睹雪新娘冒死进入，卷入红棺与纸人的恐怖迷局。' WHERE title='阴阳路惊魂';
UPDATE movie SET genre='惊悚/悬疑',duration=90,director='苗陈山/王大帅',actors='詹明君/克拉拉/刘美伦',release_date='2026-08-27',base_price=38,description='民国上海，丁采薇发现床下藏着企图加害电影明星沈雨梦的神秘人，姐妹携手揭开真相。' WHERE title='床下有人4';
UPDATE movie SET genre='惊悚/恐怖',duration=87,director='任伟',actors='吴少杉/张成龙/王争辉/于倩',release_date='2026-08-27',base_price=38,description='中元鬼月，女生独闯千年古村并夜宿邪宅，在魔咒与鬼魅背后寻找惊人真相。' WHERE title='古村迷宅';
UPDATE movie SET genre='恐怖/惊悚/悬疑',duration=93,director='卢星宇',actors='赵樱子/管栎/吕孔维/骆达华',release_date='2026-08-27',base_price=38,description='民国古宅惊现一只只绣花鞋，一场退婚引发的死亡谜案逐渐浮出水面。' WHERE title='古宅绣花鞋';
UPDATE movie SET genre='惊悚/恐怖',duration=89,director='冯嘉龙',actors='周浩东/熊婧文/郑天阳/王双宝',release_date='2026-08-27',base_price=38,description='民众教育馆怪事频出，刑警调查发现一切与学生林奇的死亡和一场精心策划的复仇有关。' WHERE title='血纸咒怨';
UPDATE movie SET genre='恐怖/惊悚',duration=87,director='杜斌',actors='李佳乐/亓官毓/夏天/何欣烛',release_date='2026-08-27',base_price=38,description='摄影师迎娶双面新娘后遭遇诡异事件，情仇在阴阳两界游走，真相在生死边缘闪躲。' WHERE title='双面新娘';
UPDATE movie SET genre='惊悚/恐怖/悬疑',duration=98,director='邓安东',actors='罗翔/张乐/周柏瀛/威力',release_date='2026-08-27',base_price=38,description='失业男子投身荒野夜钓直播，不料在人气攀升时陷入灵异事件并被恶鬼缠身。' WHERE title='夜钓实录';
UPDATE movie SET genre='剧情/犯罪',duration=142,director='弗兰克·德拉邦特',actors='蒂姆·罗宾斯/摩根·弗里曼/鲍勃·冈顿',release_date='2026-08-28',base_price=42,description='银行家安迪蒙冤入狱，在肖申克监狱中坚守希望，并用漫长岁月完成自我救赎。' WHERE title='肖申克的救赎';
UPDATE movie SET genre='剧情',duration=107,director='孙琳',actors='惠英红/张宥浩/潘斌龙/李健',release_date='2026-08-28',base_price=40,description='一颗心脏藏着三个人的秘密，当精心设计的相遇被揭穿，温情必须面对残酷真相。' WHERE title='数到三';
UPDATE movie SET genre='惊悚/恐怖/悬疑',duration=107,director='王博伦',actors='傅菁/思漩/苏劲源/张越宁',release_date='2026-08-28',base_price=40,description='美女试睡员入住独栋凶宅，诡异声响、不明血印和错乱空间把她拖入有去无回的怪屋。' WHERE title='怪屋';
UPDATE movie SET genre='剧情/悬疑',duration=132,director='郑大圣',actors='袁弘/李妍锡/邵峰/谢承颖',release_date='2026-08-28',base_price=40,description='上海沦陷时期，地下党员夫妇隐于市井，以生命守护我党的整批机要卷宗。' WHERE title='密档';
UPDATE movie SET genre='惊悚/恐怖',duration=100,director='徐俊',actors='何雨宸',release_date='2026-08-28',base_price=38,description='作家调查楼内闹鬼视频，在幻觉与多重人格背后揭开多年前纵火侵财的真相。' WHERE title='红衣女孩';

-- 页面使用本地静态海报，避免猫眼图片防盗链导致空图。
UPDATE movie m
JOIN tmp_maoyan_upcoming t ON t.title = m.title
SET m.poster_url = CONCAT(
  '/posters/maoyan-upcoming-', LPAD(t.sort_order, 3, '0'),
  CASE WHEN LOWER(t.poster_url) LIKE '%.png' THEN '.png' ELSE '.jpg' END
);

-- 待映影片不能进入购票排片；保留历史场次和订单，只停止未来无订单场次销售。
UPDATE session s
JOIN movie m ON m.id = s.movie_id
LEFT JOIN orders o ON o.session_id = s.id
SET s.status = 0
WHERE m.status = 2 AND s.show_time >= CURDATE() AND o.id IS NULL;

COMMIT;
