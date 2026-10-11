# 设计图索引

这些图作为需求与设计基线先于功能源码归档。Git 日期按项目计划设置，原图文件实际是在课程准备过程中逐步绘制，本次没有将文件时间当成历史完成证明。

| 图 | 内容 |
| --- | --- |
| [影院总用例图](影院售票系统-总用例图.png) | 观众、影院管理员与核心用例 |
| [电影购票用例图](02-purchase-usecase.png) | 选座、下单、支付和订单查询 |
| [影院管理用例图](03-admin-usecase.png) | 影片、影厅、场次管理 |
| [核心 ER](04-core-er.png) | 用户、电影、排片、订单与座位关系 |
| [钱包营销 ER](ER-2-marketing-wallet-statistics.png) | 钱包、优惠券、奖励任务和统计 |
| [排片 ER](ER-3-cinema-schedule.png) | 影院、影厅、座位和场次 |
| [购票订单 ER](ER-4-booking-orders.png) | 订单、明细与预占 |
| [原分层架构](system-architecture.png) | Vue、REST、Spring Boot、MySQL |
| [汇报图源](presentation/五分钟汇报配图.drawio) | 全套汇报图可编辑源文件 |
| [系统范围与增量](presentation/01-系统范围与三次增量.png) | 三次增量和交付范围 |
| [CPM](presentation/02-40天CPM关键路径.png) / [甘特图](presentation/12-40天甘特图.png) | 排期与并行依赖 |
| [总用例](presentation/03-系统总用例图.png) / [演唱会用例](presentation/04-演唱会扩展用例图.png) | 系统与第三增量角色 |
| [架构和复用边界](presentation/05-总体架构与复用边界.png) | 电影锁座、票档预占、共享交易 |
| [电影类图](presentation/06-电影购票核心类图.png) / [演唱会类图](presentation/07-演唱会扩展类图.png) | 领域对象和关系 |
| [入驻发布时序](presentation/08-入驻审核与演出发布时序图.png) | 审核、授权与发布 |
| [交易时序](presentation/09-电影与演唱会购票时序图.png) | 下单与共享支付 |
| [测试验收](presentation/10-测试与整体验收图.png) | 测试类型和验收流程 |
| [电影活动图](presentation/13-电影选座购票活动图.png) / [入驻活动图](presentation/14-艺人入驻与演出发布活动图.png) | 正常流程和异常分支 |

原始 drawio 及其他 PNG 也全部保留。汇报图可能描述抽象的目标架构，实际 API、状态机及实现边界以 [演唱会说明](../docs/concert-guide.md) 和源码为准。
