# 影院购票系统

软件工程实验项目，采用 Vue 3、Spring Boot 3、MyBatis-Plus 和 MySQL。

## 当前功能

- 用户注册登录、影片与影院查询、排片管理。
- 场次选座、锁座下单、支付、取消、退款和订单查询。
- 钱包充值、余额支付和交易流水。
- 优惠券领取、有效期和门槛校验、结算抵扣。
- 影片收藏、评论、后台管理与经营统计。

微信和支付宝选项是课程演示支付，不连接真实支付平台。艺人入驻、演出发布和演唱会购票属于后续规划，当前未实现。

## 本地运行

需要 JDK 21、Maven、Node.js/npm 和 MySQL 8。

1. 创建独立的实验数据库 `DB`（`CREATE DATABASE DB CHARACTER SET utf8mb4;`），然后依次执行 `sql/schema.sql`、`sql/triggers_procedures.sql`、`sql/data.sql`、`sql/expand_jinan_cinemas.sql`。建库脚本会重建实验表，勿对已有业务数据库执行。
2. 将 `backend/src/main/resources/application-example.yml` 复制为同目录的 `application.yml`，配置数据库连接和自己的认证密钥。该本地配置被 Git 忽略。
3. 后端：`mvn -f backend/pom.xml package`，然后 `java -jar backend/target/cinema-backend-1.0.0.jar`。
4. 前端：进入 `frontend`，执行 `npm ci`、`npm run dev`。
5. 访问 `http://localhost:5173`，后端使用 `8080` 端口。

`sql/data.sql` 是脚本生成的课程示例数据；示例账号和演示支付仅供本地实验。仓库不包含本机上传目录、数据库备份、运行日志和构建产物。

## 开发计划

详见 [40 天开发计划](docs/development-plan.md)。核心电影购票与钱包优惠按功能拆成两条提交，日期分别设置为第 12 天（10 月 21 日）和第 22 天（10 月 31 日）。阶段源码由当前集成代码拆分重建，未使用历史备份；最终源码与拆分前保持一致。
