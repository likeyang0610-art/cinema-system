# 影院购票系统

软件工程实验项目，采用 Vue 3、Spring Boot 3、MyBatis-Plus 和 MySQL。

## 当前功能

- 用户注册登录、影片与影院查询、排片管理。
- 场次选座、锁座下单、支付、取消、退款和订单查询。
- 钱包充值、余额支付和交易流水。
- 优惠券领取、有效期和门槛校验、结算抵扣。
- 影片收藏、评论、后台管理与经营统计。

- 经纪公司申请、管理员审核、艺人资料与团队授权。
- 演出草稿、发布与停售，场次、票档、库存管理。
- 演唱会票档购票、统一支付、取消、超时回补和整单退款。

微信和支付宝选项是课程演示支付，不连接真实支付平台。

## 本地运行

需要 JDK 21、Maven、Node.js/npm 和 MySQL 8。

1. 创建独立的实验数据库 `DB`（`CREATE DATABASE DB CHARACTER SET utf8mb4;`），然后依次执行 `sql/schema.sql`、`sql/triggers_procedures.sql`、`sql/data.sql`、`sql/views.sql`、`sql/expand_jinan_cinemas.sql`。建库脚本会重建实验表，勿对已有业务数据库执行。
2. 将 `backend/src/main/resources/application-example.yml` 复制为同目录的 `application.yml`，配置数据库连接，并设置环境变量 `APP_AUTH_SECRET` 为自己的认证密钥。该本地配置被 Git 忽略。
3. 后端：`mvn -f backend/pom.xml package`，然后 `java -jar backend/target/cinema-backend-1.0.0.jar`。
4. 前端：进入 `frontend`，执行 `npm ci`、`npm run dev`。
5. 访问 `http://localhost:5173`，后端使用 `8080` 端口。

`sql/data.sql` 是脚本生成的课程示例数据；示例账号和演示支付仅供本地实验。仓库不包含本机上传目录、数据库备份、运行日志和构建产物。

## 开发计划

详见 [40 天开发计划](docs/development-plan.md)。核心电影购票与钱包优惠按功能拆成两条提交，日期分别设置为第 12 天（10 月 21 日）和第 22 天（10 月 31 日）。阶段源码由当前集成代码拆分重建，未使用历史备份；最终源码与拆分前保持一致。

## 演唱会体验与验证

已有数据库先执行 `sql/concert_increment.sql`。可选执行 `sql/refresh_demo_schedule.sql` 更新未来电影排片与演示任务，再执行 `sql/concert_demo.sql` 添加虚构演出。保留历史订单与用户。

- 演出大厅：`http://localhost:5173/concerts`。
- 工作台：`http://localhost:5173/concerts/manage`。
- 示例数据中 u001 是公司负责人，u002 是获授权团队账号；密码仍为课程示例的 123456。管理员使用 admin。
- [演唱会功能与接口说明](docs/concert-guide.md)
- [黑盒、白盒与集成测试说明](docs/testing/README.md)
- [六人开发日志索引](docs/development-logs/README.md)
- [设计图索引](diagrams/README.md)

运行 `python tools/run_qa.py` 可创建隔离数据库，执行后端白盒测试、前端构建、黑盒及集成测试并输出报告。详见测试说明中的依赖配置。
