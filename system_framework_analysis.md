# 影院售票系统框架与技术分析

> 文档用途：用于课程设计汇报、项目答辩和后续维护。内容依据当前项目源码、数据库脚本和运行配置整理，记录的是系统目前的真实实现。

## 1. 项目定位

本项目是一个前后端分离的影院售票管理系统，围绕“影片—影院—影厅—场次—座位—订单”这条核心业务链实现用户购票，同时提供管理员后台、影片和排片维护、订单管理、优惠券任务、钱包流水、影片收藏以及统计分析等功能。

系统的主要使用者有两类：

| 角色 | 主要职责 |
| --- | --- |
| 普通用户 | 浏览热映/待映影片、查看影片详情和评价、选择城市与影院、选择场次和座位、下单支付、退票、管理钱包/优惠券/收藏和个人资料 |
| 管理员 | 管理影片、影院、影厅和排片，批量导入场次，查看订单，发布优惠券奖励任务，查看票房、销量、上座率和受众统计 |

## 2. 总体架构

系统采用浏览器端 SPA（单页应用）+ REST 后端 + MySQL 数据库的三层结构：

![影院售票系统总体架构图](diagrams/system-architecture.png)

该图展示了系统由 Vue 3 浏览器前端、Java 21/Spring Boot REST 后端、MySQL 数据库及本地头像海报文件存储组成，并说明了各层之间的调用关系。

### 2.1 请求链路

1. 用户在 Vue 页面上操作，组件通过 `frontend/src/api/index.js` 调用 REST 接口。
2. Axios 请求拦截器从 `localStorage` 读取登录令牌，并自动加入 `Authorization: Bearer ...` 请求头。
3. Spring MVC Controller 接收请求，完成参数绑定和权限入口控制。
4. Service 层处理业务规则、事务和时间校验。
5. Mapper 层使用 MyBatis-Plus 基础 CRUD 或注解 SQL 访问 MySQL；复杂下单和退票直接调用存储过程。
6. 后端统一返回 `Result` 结构，异常由 `GlobalExceptionHandler` 转换成前端可识别的错误响应。

## 3. 技术栈及作用

### 3.1 前端技术

| 技术 | 版本/位置 | 作用 |
| --- | --- | --- |
| Vue | 3.5.10 | 构建响应式页面和组件，使用 Composition API 与 `<script setup>` |
| Vue Router | 4.4.5 | 管理首页、影片详情、选影院、选场次、选座、订单、收藏、个人中心和管理后台路由 |
| Pinia | 2.2.4 | 保存登录用户、角色和令牌等全局状态 |
| Element Plus | 2.8.4 | 提供表格、分页、表单、日期选择器、对话框、标签和消息提示等 UI 组件，已配置中文语言包 |
| Axios | 1.7.7 | 封装 HTTP 请求、统一 API 地址和登录令牌注入 |
| ECharts | 5.5.1 | 绘制票房、销量、上座率、时段和受众分析图表 |
| Vite | 5.4.8 | 前端开发服务器、热更新和生产构建；开发端口为 5173，并将 `/api` 代理到 8080 |

前端入口是 `src/main.js`，负责创建 Vue 应用、注册 Pinia、Router 和 Element Plus。页面按功能拆分在 `src/views`，统计图表等可复用内容位于 `src/components`。

### 3.2 后端技术

| 技术 | 版本/位置 | 作用 |
| --- | --- | --- |
| Java | JDK 21 | 编译和运行后端；`pom.xml` 中 `java.version=21` |
| Spring Boot | 3.3.2 | 自动配置应用、内嵌 Web 容器和依赖管理 |
| Spring Web | Spring Boot Starter | 提供 REST Controller、JSON 序列化和 HTTP 服务 |
| Spring Validation | Starter Validation | 对登录、注册、影片、订单和任务请求进行参数校验 |
| MyBatis-Plus | 3.5.7 | 实体映射、通用 CRUD、条件构造器和分页/查询封装 |
| MySQL Connector/J | 运行时依赖 | 连接 MySQL 8.0 |
| Lombok | 1.18.38 | 减少实体类中的 getter/setter 等样板代码 |
| Apache POI | 5.3.0 | 解析管理员上传的 Excel 排片文件 |

后端入口是 `com.cinema.CinemaApplication`。`@SpringBootApplication` 启用 Spring Boot，`@MapperScan` 扫描 Mapper，`@EnableScheduling` 启用定时任务。

### 3.3 数据库技术

- MySQL 8.0，InnoDB 存储引擎，`utf8mb4` 字符集。
- 外键、主键、唯一键和索引共同保证引用完整性与查询效率。
- 使用数据库视图封装统计查询，使用触发器维护规则和汇总数据，使用存储过程封装高一致性的下单、退票和统计逻辑。
- 数据库连接配置在 `backend/src/main/resources/application.yml`，地址为 `127.0.0.1:3306/DB`，时区为 `Asia/Shanghai`。

## 4. 后端分层设计

### 4.1 Controller 层：接口入口

| Controller | 接口前缀 | 负责内容 |
| --- | --- | --- |
| `AuthController` | `/api/auth` | 注册、登录、当前用户信息 |
| `MovieController` | `/api/movies` | 影片列表、详情、评价查询和发表评论 |
| `SessionController` | `/api` | 影片场次、影片对应影院、城市列表和座位图 |
| `OrderController` | `/api/orders` | 创建订单、查询我的订单、支付、取消和退票 |
| `AccountController` | `/api/account` | 个人资料、钱包充值、钱包流水、收藏和用户任务 |
| `FileController` | `/api/files` | 头像上传/删除/读取，海报读取 |
| `StatsController` | `/api/stats` | 票房、影片销量、上座率、时段和受众统计 |
| `AdminController` | `/api/admin` | 管理员对影片、影院、影厅、排片、订单和任务的维护 |

### 4.2 Service 层：业务规则

- `AuthService`：用户注册、登录、角色校验和令牌解析。
- `MovieService`：影片查询、影片状态同步、上映/下架日期校验和管理员保存/下架。
- `SessionService`：按影片或影院查询场次，校验影片档期、影院影厅关系和开场时间。
- `OrderService`：创建订单、支付、优惠券核验、钱包扣款、取消、退票以及待支付订单定时过期。
- `StatsService`：根据“按时间/按影片”维度选择不同 SQL，并补齐日期、小时等无数据区间。
- `AccountService`：个人资料、钱包、收藏、任务进度和奖励券发放。
- `SessionExcelImportService`：校验 Excel 表头“影片、放映日期、放映时间、影城、影厅、价格”，通过事务批量导入排片。
- `MoviePosterStorageService`：限制图片大小并将影片海报保存到本地目录。

### 4.3 Mapper/Entity 层

每张主要业务表对应一个 Entity 和 Mapper，例如 `Movie`/`MovieMapper`、`Order`/`OrderMapper`、`Session`/`SessionMapper`。Mapper 既使用 MyBatis-Plus 的 `BaseMapper` 完成基础增删改查，也使用 `@Select`、`@Update` 等注解编写联表查询和统计 SQL。

## 5. 前端页面与路由

| 路由 | 页面 | 功能 |
| --- | --- | --- |
| `/` | `Home.vue` | 当前城市下的热映、待映、票房榜和快速搜索 |
| `/movies` | `MovieCatalog.vue` | 查看全部热映/待映影片并分页或筛选 |
| `/movie/:id` | `MovieDetail.vue` | 影片简介、导演、主演、类型、评价、上映/下架日期和进入购票 |
| `/movie/:id/cinemas` | `CinemaSelection.vue` | 先按城市选择影院 |
| `/movie/:movieId/cinema/:cinemaId/sessions` | `CinemaSessions.vue` | 查看指定影院的可售场次 |
| `/booking/:sessionId` | `Booking.vue` | 座位图、价格计算、优惠券和下单 |
| `/orders` | `MyOrders.vue` | 用户订单分页、支付、取消、退票和订单详情 |
| `/favorites` | `FavoriteMovies.vue` | 查看和管理收藏影片 |
| `/profile` | `UserCenter.vue` | 资料、头像、钱包、流水、优惠券和奖励任务 |
| `/admin` | `Admin.vue` | 管理员综合后台 |

路由守卫保证未登录用户不能访问个人中心/收藏，普通用户不能进入管理员后台，管理员不会进入普通用户订单页。

## 6. 数据库结构与实体作用

### 6.1 核心实体

| 表 | 作用 | 关键关系 |
| --- | --- | --- |
| `movie` | 影片基础资料、类型、档期、价格、海报和状态 | 一部影片对应多个场次、评价和收藏 |
| `movie_heat` | 记录 0～100 的综合热度和热度等级 | 与影片一对一，用于生成排片覆盖率 |
| `cinema` | 城市、行政区、品牌、地址和电话 | 一个影院拥有多个影厅 |
| `hall` | 影厅类型、行列数和容量 | 多个影厅属于一个影院，一个影厅有多个座位和场次 |
| `seat` | 影厅座位行列及座位类型 | 一个座位可出现在多个不同场次的订单明细中 |
| `session` | 某影片在某影厅的放映时间和价格 | 多个场次属于一部影片和一个影厅 |
| `user` | 用户登录、角色、资料、余额和积分 | 用户拥有订单、收藏、评价、优惠券、任务进度和钱包流水 |
| `orders` | 订单主信息、金额、支付方式、状态和时间 | 一个订单可包含多张票；关联一个场次和一个用户 |
| `order_item` | 一张票对应的座位和成交价 | 多条明细从属于一个订单 |
| `review` | 用户对影片的评分和评价内容 | 用户与影片通过评价形成多对多关系 |
| `user_movie_favorite` | 用户收藏影片的关系表 | 用户与影片多对多，联合主键避免重复收藏 |
| `coupon` | 用户优惠券、满减/折扣规则和使用状态 | 可由奖励任务发放，也可被订单使用 |
| `reward_task` | 管理员发布的奖励任务 | 一个任务对应多个用户任务进度 |
| `user_task` | 用户完成任务的进度和状态 | 用户与任务多对多的中间关系 |
| `wallet_transaction` | 充值、支付、退款等钱包收支流水 | 归属于用户，可选关联订单 |
| `movie_daily_sales_summary` | 按支付日期和影片保存的票房/销量汇总 | 由订单状态变化维护，用于快速统计 |

### 6.2 视图

`sql/views.sql` 定义了 5 个统计视图：

1. `v_movie_box_office`：按影片汇总订单数、票数、预售票房、正常票房和退款。
2. `v_movie_daily_sales`：提供影片按日销售明细。
3. `v_movie_rating`：计算每部影片的评价数和平均评分，没有评价时返回 0。
4. `v_session_occupancy`：按场次计算已售座位数和上座率。
5. `v_daily_sales`：按日期汇总全站订单数和票房。

这些视图将复杂联表和聚合逻辑集中在数据库中，前端和 Service 不需要重复拼装同一套统计 SQL。

### 6.3 触发器与存储过程

`sql/triggers_procedures.sql` 当前包含 5 个触发器：

- `trg_order_no_before_insert`：下单未提供订单号时自动生成订单号。
- `trg_order_pay_before_update`：订单状态变为已支付时自动补齐支付时间。
- `trg_order_sales_summary_after_update`：支付、退票等状态变化时增量更新每日汇总表。
- `trg_order_item_prevent_dup_seat`：阻止同一场次中座位被有效订单重复占用。
- `trg_session_validate_before_insert`：在数据库层校验场次档期和影厅时间冲突。

当前包含 4 个存储过程：

- `sp_create_cinema_order`：在事务中校验场次、锁定座位并创建订单及订单明细。
- `sp_refund_order`：校验订单归属、状态和开场时间，并按原支付方式执行退票。
- `sp_rebuild_movie_daily_sales`：从订单事实表重建每日汇总，用于初始化或数据校正。
- `sp_stat_by_time_range`：按时间范围读取每日汇总并计算票房。

## 7. 主要业务流程

### 7.1 用户购票

```text
首页/影片列表
  → 影片详情
  → 选择城市和影院
  → 选择影院下的场次
  → 选择座位
  → 创建订单
  → 选择钱包/微信/支付宝支付
  → 订单变为已支付，座位计入销量
```

创建订单时先去重座位并调用存储过程；支付前再次检查场次尚未开场、订单归属和优惠券有效性。钱包支付会写入钱包流水，微信/支付宝在当前课程设计中记录支付方式，不连接真实第三方支付网关。

### 7.2 退票与过期订单

- 已开场场次不能继续支付，也不能退票。
- 定时任务每 30 秒扫描待支付订单，超过允许时间或已经开场的订单自动处理。
- 退票按照原支付方式回退；钱包支付会增加退款流水，优惠券按业务规则恢复或保持已使用状态。

### 7.3 影片状态自动同步

`MovieService.syncMovieScheduleStatus()` 每分钟运行一次：上映日期到达的影片从“即将上映”转为“正在热映”，超过下架日期的影片转为“已下映”。因此前端不依赖人工刷新状态，未来上映影片到期后可以自动进入热映列表。

### 7.4 统计分析

统计接口包括票房统计、影片销量排行、平均上座率、24 小时时段分析和受众年龄/性别分析。按日期筛选时优先使用每日汇总表；无订单的日期或小时由 Service 补零，保证图表时间轴连续。按影片分析时增加 `movieId` 条件，按时间分析时保留全量时间维度。

## 8. 性能与正确性设计

### 8.1 查询性能

- `movie_daily_sales_summary` 是受控冗余表，将近 50 万条订单明细的重复聚合变成按日期/影片读取少量汇总行，显著降低首页票房榜和统计页面的加载成本。
- 影片状态、影院城市、影厅归属、场次时间、订单用户、订单状态与支付时间等字段建立索引；订单统计使用组合索引减少回表和扫描范围。
- 管理员影片、排片、订单和钱包流水使用分页接口，避免一次性返回全部记录。
- 订单列表采用一次批量查询订单明细再按订单分组，避免逐条查询造成 N+1 查询。
- 前端图表保留完整时间轴，仅更新可视区域，减少滑动时反复请求数据库。

### 8.2 数据正确性

- 外键保证影片、影院、影厅、场次、座位、用户和订单之间的引用有效。
- `uk_seat` 防止同一影厅重复创建相同行列座位；`uk_item_seat` 防止同一订单重复添加同一座位。
- 用户收藏和用户任务使用联合唯一键，避免重复关系。
- 订单号和用户名使用唯一约束，避免业务标识冲突。
- Service 层和数据库触发器双重校验场次档期、开场时间和重复座位。
- 下单、支付、钱包扣款、优惠券核销和退票使用 `@Transactional` 或存储过程事务，保证失败时整体回滚。

### 8.3 安全与权限

- 登录成功后生成带 HMAC-SHA256 签名的自定义令牌，默认有效期 7 天。
- Axios 自动发送令牌；管理员接口由 `AdminAuthInterceptor` 在后端再次校验角色，不能只依赖前端隐藏按钮。
- `GlobalExceptionHandler` 统一处理业务异常，避免异常堆栈直接暴露给前端。
- 上传头像和海报限制文件大小，并存放在受控的 `uploads` 目录。

## 9. 当前数据规模（2026-08-29 检查）

| 数据表 | 记录数 |
| --- | ---: |
| 影片 | 162 |
| 影院 | 13 |
| 影厅 | 39 |
| 场次 | 11,748 |
| 座位 | 3,957 |
| 用户 | 17 |
| 订单 | 67,029 |
| 订单明细/电影票 | 497,892 |
| 评价 | 2,087 |
| 优惠券 | 23 |
| 奖励任务 | 4 |
| 每日销售汇总 | 1,644 |

这个规模能够覆盖课程设计要求中的实体数据和关联关系数据演示，也能体现分页、索引和汇总表优化的必要性。

## 10. 运行与构建

### 10.1 服务端口

| 服务 | 地址 |
| --- | --- |
| MySQL | `127.0.0.1:3306` |
| Spring Boot 后端 | `http://localhost:8080` |
| Vite 前端 | `http://localhost:5173` |

### 10.2 后端构建

后端使用 JDK 21 和 Maven：

```bat
cd /d D:\Codex\cinema-system\backend
mvn clean package -DskipTests
java -jar target\cinema-backend-1.0.0.jar
```

### 10.3 前端启动

```bat
cd /d D:\Codex\cinema-system\frontend
npm install
npm run dev
```

也可以直接执行项目根目录的 `start-all.bat`，按 MySQL → 后端 → 前端的顺序启动。

## 11. 当前实现边界与可改进方向

1. 当前登录密码在课程演示代码中仍是明文比对，正式系统应改为 BCrypt/Argon2 哈希存储，并迁移已有密码。
2. 当前令牌是自定义 HMAC-SHA256 令牌，不是 JWT；如果需要多实例部署，可改为标准 JWT 或集中式会话。
3. 微信/支付宝目前只记录支付方式，不连接真实支付平台；正式上线需要支付网关、回调验签和幂等处理。
4. 头像和海报使用本地文件系统，单机演示足够；生产环境可迁移到对象存储，并增加文件类型和内容安全检测。
5. 每日汇总表属于受控冗余，必须保留重建存储过程和定期校验任务，避免长期增量维护产生偏差。

## 12. 一句话总结

本系统使用 Vue 3 + Element Plus + ECharts 构建交互式前端，使用 Spring Boot 3 + Java 21 + MyBatis-Plus 提供 REST 后端，使用 MySQL 8.0 保存业务数据，并通过索引、统计汇总表、视图、触发器、存储过程和事务机制同时满足功能完整性、统计性能和数据一致性要求。
