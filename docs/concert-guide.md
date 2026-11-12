# 演唱会增量使用与接口

## 安装和演示

已有数据库执行 `sql/concert_increment.sql`，脚本保留电影、用户、订单和钱包数据，可重复执行。新库执行 `schema.sql`、`triggers_procedures.sql`、`data.sql`、`views.sql`，再按需执行 `expand_jinan_cinemas.sql`。

`refresh_demo_schedule.sql` 补充未来七天电影排片并延长所选演示影片的展示期，不改写历史订单；`concert_demo.sql` 添加明确标记为虚构的公司、艺人及未来演出。没有 u001/u002 时演出示例不自动创建。

演示账号沿用原系统：u001 / 123456 为演示公司负责人，u002 / 123456 为获授权团队成员，admin / admin123 为平台管理员。普通新注册用户也可申请公司入驻；无需另建特殊角色账号。

1. 用户登录后进入“演出工作台”，提交公司、信用代码和联系人资料。
2. 管理员进入同一工作台审核，通过或填写原因驳回。驳回后原申请人可以修改重提。
3. 通过审核的公司负责人新增艺人，输入已注册用户名授权团队；撤销授权即时影响后端操作权限。
4. 负责人或获授权团队创建演出草稿，填写介绍与海报，配置场次、城市、场馆、售票时间和票档。
5. 至少有一个未来开放场次和有效票档后才能发布。观众在“演唱会”中查找已发布演出。
6. 观众按票档选择 1–6 张，下单后预占库存。在 15 分钟内且售票截止前完成支付。
7. 支付可使用钱包、微信或支付宝演示渠道，复用优惠券门槛、归属、状态、有效期及抵扣规则。
8. 订单统一在“我的订单”展示，可按电影/演唱会筛选。开场前支持整单退票；钱包原路回补，优惠券不返还。演唱会不提供部分退票。

## 状态与一致性

| 对象 | 状态与约束 |
| --- | --- |
| 入驻申请 | PENDING → APPROVED 或 REJECTED；只有 REJECTED 可重提 |
| 演出 | DRAFT、PUBLISHED、CLOSED；非发布状态不向观众公开 |
| 场次 | OPEN 或 CLOSED；售票开始 < 售票结束 ≤ 开场时间 |
| 票档 | 剩余库存介于 0 与总库存；已有订单后固定名称与票价，可调整容量但不能少于已售及预占 |
| 订单 | 0 待支付、1 已支付、2 已取消、3 已退票；状态转换持有订单行锁 |

新下单按演出、场次、票档顺序加锁，并用 `remaining >= quantity` 条件更新预占。总金额由数据库票价计算，客户端不能指定实付金额。电影座位仍由 `UNIQUE(session_id,seat_id)` 仲裁。

演唱会取消、超时、整单退款只有在相应状态下执行一次库存回补；定时任务和订单列表刷新清理超时预占。支付入口再次判断时限，避免清理间隔内误支付。停售阻止新下单，已预占订单仍可在原有效期内支付、取消或退款。

钱包充值、扣款与退款锁定用户行；优惠券使用锁定券记录；同一用户任务领券加锁，防止并发重复发券。课程支付未连接外部支付网关，也没有真实银行结算。

## API

响应沿用 `{code,message,data}`，业务错误按 `code` 判断。登录令牌放在 `Authorization: Bearer ...`。工作台权限在服务端校验。

| 方法与路径（统一前缀 /api） | 用途 |
| --- | --- |
| GET /concerts?keyword=&city= | 公共演出列表，最多 100 条 |
| GET /concerts/{id} | 已发布演出、未来开放场次、票档余票 |
| GET/POST /concerts/workspace/agencies | 查询申请或提交、驳回重提 |
| POST /concerts/workspace/agencies/{id}/review | 管理员审核，approved 与 note |
| GET /concerts/workspace/artists | 当前账号可管理的艺人与授权成员 |
| POST /concerts/workspace/agencies/{id}/artists | 公司负责人新增艺人 |
| PUT /concerts/workspace/artists/{id} | 公司负责人更新艺人资料 |
| POST /concerts/workspace/artists/{id}/members | 负责人授权 username |
| DELETE /concerts/workspace/artists/{id}/members/{userId} | 撤销团队授权 |
| GET/POST /concerts/workspace/events | 查询或创建可管理演出 |
| PUT /concerts/workspace/events/{id} | 编辑演出介绍与海报 |
| POST /concerts/workspace/events/{id}/status | 发布或停售 |
| POST /concerts/workspace/events/{id}/sessions | 新增场次 |
| PUT /concerts/workspace/sessions/{id} | 修改场次与售票状态 |
| POST /concerts/workspace/sessions/{id}/tiers | 新增票档 |
| PUT /concerts/workspace/tiers/{id} | 更新票档或容量 |
| POST /orders | `{orderType:"CONCERT",ticketTierId:1,quantity:2}` 创建演唱会订单 |
| POST /orders/{id}/pay | 原支付接口，paymentMethod、couponId |
| POST /orders/{id}/cancel 或 refund | 原取消与整单退款接口 |
| GET /orders/my | 统一订单列表，新增 orderType、quantity、tierName |

## 本次实现边界

本次完成 PPT 描述的入驻、审核、授权、发布、票档购票和交易复用。演唱会采用票档张数模式，不提供具体座号和电子票核销；信用代码只是课程资料字段，没有工商实名核验服务。原系统账号密码仍按课程演示方式保存，实际部署前需要独立完成密码加密和真实支付接入。
