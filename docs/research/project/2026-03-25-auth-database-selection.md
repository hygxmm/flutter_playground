# Rust IM 后端认证系统关系型数据库选型调研报告

> 日期：2026-03-25  
> 范围：面向 Rust 即时通信后端中的认证系统持久化选型  
> 对比对象：`PostgreSQL`、`MySQL`、`MariaDB`、`SQLite`  
> 说明：本文中的功能与能力描述优先依据官方文档；性能结论主要基于官方并发模型、存储引擎特性与通用工程经验推断，不等同于本项目实测跑分。

## 1. 结论先行

如果你的目标是把当前“纯内存认证状态”升级为“可持续演进的生产级认证持久化”，我的建议是：

- 默认首选 `PostgreSQL`
- 团队若已经长期使用 `MySQL` 体系，且运维和托管资源明显偏向 MySQL，可选 `MySQL`
- `MariaDB` 更适合作为“已有 MariaDB 体系内的延续方案”，不建议作为本项目从零开始的默认首选
- `SQLite` 适合作为本地开发、Demo、集成测试或极小规模单机部署，不适合作为 IM 认证中心数据库的长期生产主库

对你这个 Rust IM 后端来说，最稳妥的主张是：

> 生产环境优先选 `PostgreSQL`，Rust 访问层优先选 `sqlx`；如果后续确实需要更高层 ORM 再评估 `SeaORM`。

原因不是“PostgreSQL 绝对最快”，而是它在下面四件事上更均衡：

- 关系模型、事务、一致性约束更适合认证系统
- 对 JSON、索引、全文检索、逻辑复制这类中长期能力支持更强
- Rust 生态与 `tokio + axum` 组合贴合度高
- 后续从“认证持久化”扩展到“设备会话、刷新令牌、审计日志、风控、分布式通知”时，上限更高

## 2. 当前项目为什么需要关系型数据库

根据当前代码，认证系统的核心数据仍保存在内存里：

- `server/src/auth/state.rs` 中存在 `sms_codes`
- `server/src/auth/state.rs` 中存在 `users_by_phone`
- `server/src/auth/state.rs` 中存在 `users_by_id`
- `server/src/auth/state.rs` 中使用内存自增 `next_user_id`

这会直接带来几个问题：

- 服务重启后，用户、验证码和认证上下文全部丢失
- 多实例部署时，各节点认证状态无法共享
- 令牌撤销、刷新令牌、设备会话无法做严肃管理
- 后续要接入“踢设备下线、登录审计、风控”时，内存模型无法支撑

对 IM 认证系统来说，数据库不只是为了“存用户表”，还至少要承接下面这些对象：

- 用户主表
- 登录标识表，例如手机号、邮箱、第三方绑定
- 短信验证码记录表
- 刷新令牌或设备会话表
- JWT 撤销或黑名单表
- 登录审计日志表

这些对象都天然依赖关系约束、唯一索引、事务一致性和可靠持久化，因此关系型数据库是合理主选。

## 3. 认证系统的数据库能力诉求

在 IM 认证场景下，选型时最重要的不是“通用 CRUD 能不能做”，而是下面这些能力：

### 3.1 一致性与事务

典型链路经常需要原子性：

- 登录成功后，同时创建或更新用户、设备会话、刷新令牌
- 用户换绑或登出时，同时失效多个会话
- 踢设备下线时，同时写审计日志和撤销状态

如果数据库事务能力弱，认证系统会很快出现“令牌已签发但会话未落库”之类的半成功状态。

### 3.2 约束与索引

认证系统非常依赖这些数据库基础能力：

- 唯一约束：手机号、邮箱、外部身份 ID
- 复合索引：`user_id + device_id`、`phone + expires_at`
- TTL 式清理思路：验证码、过期刷新令牌、失效会话
- 审计查询索引：`user_id + created_at`

### 3.3 并发与连接模型

IM 认证不是消息主链路里最重的写入，但它会面对：

- 高频登录与刷新令牌
- WebSocket 建连时的鉴权查询
- 多设备在线带来的会话并发更新
- 运维期多实例、多副本部署

数据库不需要为了认证模块追求极端吞吐，但必须能稳定处理并发读写和连接池。

### 3.4 后续演进空间

认证系统往往会逐步长成下面这些能力：

- 设备会话管理
- 登录审计
- 风险登录识别
- 黑名单与封禁
- 第三方登录绑定
- 分布式节点间的令牌撤销通知

所以这次选型不能只看 MVP。

## 4. 四种关系型数据库横向比较

### 4.1 总表

| 维度 | PostgreSQL | MySQL | MariaDB | SQLite |
| --- | --- | --- | --- | --- |
| 功能完整度 | 很强 | 强 | 中上 | 中 |
| 并发与事务 | 很强 | 强 | 强 | 单机强，多写弱 |
| JSON 能力 | 很强 | 强 | 一般 | 中 |
| 高可用/复制 | 很强 | 强 | 强 | 弱 |
| Rust 生态 | 很强 | 强 | 中上 | 很强 |
| 运维复杂度 | 中 | 中 | 中 | 低 |
| 适合作为生产认证主库 | 很适合 | 适合 | 有条件适合 | 不建议 |
| 适合作为本地开发/测试库 | 适合 | 适合 | 适合 | 非常适合 |

### 4.2 PostgreSQL

### 功能

`PostgreSQL` 的整体特点是“能力密度高，而且偏通用基础设施型”。

官方文档说明它采用 `MVCC`，每条 SQL 语句都看到一个一致性快照；这使它在并发访问下更容易保持一致读写语义。[PostgreSQL MVCC](https://www.postgresql.org/docs/current/mvcc-intro.html)

对认证系统特别有价值的点：

- `jsonb` 可索引，适合存储设备扩展信息、风控上下文、第三方登录 profile 等半结构化字段  
  参考：[PostgreSQL JSON Types](https://www.postgresql.org/docs/current/datatype-json.html)
- 内置全文检索能力，虽然认证系统不是强搜索场景，但后续做审计检索、后台检索会比较顺手  
  参考：[PostgreSQL Full Text Search](https://www.postgresql.org/docs/current/textsearch.html)
- 支持逻辑复制，适合后续做读副本、数据订阅、跨服务同步  
  参考：[PostgreSQL Logical Replication](https://www.postgresql.org/docs/current/logical-replication.html)
- 支持 `LISTEN/NOTIFY`，后续做“令牌撤销广播”“设备被踢下线通知”会有天然工具  
  参考：[PostgreSQL NOTIFY](https://www.postgresql.org/docs/current/sql-notify.html)

### 性能

这里不给绝对跑分结论，只给工程判断：

- 对混合负载更稳，尤其是“简单事务 + 条件查询 + 索引查询 + 少量 JSON 字段”的组合
- 并发一致性语义强，适合认证、会话和审计混合场景
- 如果你后续把更多业务表并入同一个数据库，PostgreSQL 的上限通常比“只擅长简单 OLTP”的方案更宽

### 生态

在 Rust 里，`PostgreSQL` 是非常舒服的一档：

- `sqlx` 原生支持 PostgreSQL，并提供编译期 SQL 校验、连接池、迁移和异步通知能力  
  参考：[SQLx README](https://github.com/launchbadge/sqlx)
- `SeaORM` 直接支持 `sqlx-postgres`，且与 `tokio`/`axum` 搭配明确  
  参考：[SeaORM Database & Async Runtime](https://www.sea-ql.org/SeaORM/docs/1.1.x/install-and-config/database-and-async-runtime/)
- `Diesel` 也长期支持 PostgreSQL  
  参考：[Diesel Getting Started](https://diesel.rs/guides/getting-started)

### 适用场景

适合：

- 从零开始搭建生产认证系统
- 后续要扩展设备会话、刷新令牌、审计、风控
- 希望未来把更多 IM 核心元数据也放进同一数据库

不那么适合：

- 团队内部完全没有 PostgreSQL 经验，且现有基础设施全是 MySQL

### 4.3 MySQL

### 功能

`MySQL` 在互联网业务里非常常见，`InnoDB` 也提供多版本并发控制和事务支持。[MySQL InnoDB Multi-Versioning](https://dev.mysql.com/doc/refman/8.4/en/innodb-multi-versioning.html)

对认证系统有价值的点：

- JSON 类型采用内部二进制格式，读 JSON 字段时效率不错，而且支持部分原地更新  
  参考：[MySQL JSON Data Type](https://dev.mysql.com/doc/refman/8.4/en/json.html)
- 有内置全文检索  
  参考：[MySQL Full-Text Search](https://dev.mysql.com/doc/refman/8.4/en/fulltext-search.html)
- 有标准复制和 Group Replication，可做高可用  
  参考：[MySQL Replication](https://dev.mysql.com/doc/refman/8.4/en/replication.html)、[MySQL Group Replication](https://dev.mysql.com/doc/refman/8.4/en/group-replication.html)

### 性能

工程上通常可以这样理解：

- 对典型 OLTP 场景很成熟，尤其是“主键/唯一键命中 + 简单二级索引查询”
- 对认证系统这种“短事务 + 高频查用户/会话”的模型完全足够
- 如果你的团队已经长期积累 MySQL 运维经验，真实交付速度可能比 PostgreSQL 更快

### 生态

Rust 生态同样成熟：

- `sqlx` 支持 `MySQL/MariaDB`
- `SeaORM` 支持 `sqlx-mysql`
- `Diesel` 支持 MySQL backend

只是要注意一点：

- Rust 里很多库的 MySQL 支持是“以 MySQL 协议为主，再兼容 MariaDB”，因此如果你后续要走 MariaDB 特有特性，体验未必和 PostgreSQL 那样完整统一

### 适用场景

适合：

- 团队、运维、云托管都已经偏向 MySQL
- 认证系统主要是稳定 OLTP，不强调 PostgreSQL 的高级能力

不那么适合：

- 你明确想依赖 PostgreSQL 风格的 `jsonb`、逻辑复制、通知机制等能力

### 4.4 MariaDB

### 功能

`MariaDB` 与 MySQL 有共同历史，但现在已经是独立演进路线，不能简单把它当“完全等价 MySQL”。

它的优势主要在两类地方：

- 兼容 MySQL 的大部分使用方式
- 提供一些自己的能力，例如系统版本表、Galera 集群等

官方文档显示：

- `JSON` 在 MariaDB 里本质上是 `LONGTEXT` 别名，更多是兼容 MySQL，而不是像 MySQL 那样的原生二进制 JSON  
  参考：[MariaDB JSON Data Type](https://mariadb.com/docs/server/reference/data-types/string-data-types/json)
- 支持 `WITH SYSTEM VERSIONING`，做历史追踪和审计很方便  
  参考：[MariaDB System-Versioned Tables](https://mariadb.com/docs/server/reference/sql-structure/temporal-tables/system-versioned-tables)
- 提供 Galera Cluster，多主、几乎同步复制和自动成员管理  
  参考：[MariaDB Galera Cluster Guide](https://mariadb.com/docs/galera-cluster/readme/mariadb-galera-cluster-guide)

### 性能

整体上可以把它看成“接近 MySQL 的事务型数据库”，但要注意两个实际问题：

- 如果你想依赖 MySQL 风格 JSON 优化能力，MariaDB 不占优
- 如果你需要用它的特有特性，例如系统版本表、Galera，多数时候意味着更强的运维心智负担

### 生态

MariaDB 在 Rust 里的生态不是没有，而是“通常借 MySQL 兼容层接入”：

- `SQLx` README 明确写了支持 `MySQL` 与 `MariaDB`
- `SeaORM` 也直接把 `sqlx-mysql` 标注为 `MySQL and MariaDB`
- 但很多社区资料、示例和托管平台经验，仍然更偏向 MySQL 本身

这意味着：

- 如果你本来就在 MariaDB 体系里，没问题
- 如果你是从零起步，MariaDB 不是最省心的默认选项

### 适用场景

适合：

- 公司现有主库就是 MariaDB
- 你明确要用 MariaDB 的系统版本表或 Galera 体系

不那么适合：

- 从零开始的新项目，希望社区案例、云托管、Rust 使用体验尽量统一

### 4.5 SQLite

### 功能

`SQLite` 的优点是极致简单：单文件、零独立服务、部署成本低。官方明确强调它更像是应用内本地存储，而不是传统 client/server 数据库。[SQLite When To Use](https://www.sqlite.org/whentouse.html)

它并不是功能贫弱：

- 支持 WAL
- 支持 JSON 扩展
- 支持 FTS5 全文检索

参考：

- [SQLite WAL](https://sqlite.org/wal.html)
- [SQLite JSON1](https://sqlite.org/json1.html)
- [SQLite FTS5](https://sqlite.org/fts5.html)

### 性能

对单机、小规模服务、开发环境来说，`SQLite` 往往非常快。  
官方文档也提到，开启 WAL 后，读写并发能力会明显提升，读不会阻塞写，写也不会阻塞读。[SQLite WAL](https://sqlite.org/wal.html)

但核心限制也很明确：

- 它仍然不是典型的中心化多实例数据库
- 对高并发多写、跨节点共享、集中运维、高可用切换并不合适
- IM 认证中心数据库要面对多实例服务和会话更新，这正好是 SQLite 的弱项

### 生态

Rust 支持很好：

- `sqlx`
- `SeaORM`
- `Diesel`

都能接 SQLite。  
因此它非常适合：

- 本地开发
- CI 集成测试
- Demo 环境

### 适用场景

适合：

- 本地开发和测试
- 单机 MVP 验证
- 小工具、边缘节点、嵌入式环境

不适合：

- 作为长期生产认证主库
- 多实例 IM 后端共享认证状态

## 5. 从四个维度展开对比

### 5.1 功能维度

如果只看“功能上限”：

`PostgreSQL > MySQL > MariaDB > SQLite`

这里的原因不是 MariaDB 和 SQLite 不能做认证，而是：

- `PostgreSQL` 的 JSON、索引、复制、通知机制组合更完整
- `MySQL` 事务和 OLTP 很成熟，但在“高级能力的统一性”上略弱于 PostgreSQL
- `MariaDB` 有自己的亮点，但与 MySQL 的语义分化会让长期心智变复杂
- `SQLite` 不是功能太少，而是它的定位不是中心化生产数据库

### 5.2 性能维度

如果只看认证系统常见负载：

- 简单事务与索引命中查询：`MySQL` 和 `PostgreSQL` 都足够强
- 混合查询、复杂索引、未来扩展：`PostgreSQL` 更稳
- 单机场景：`SQLite` 成本最低，且通常很快
- 已有 MariaDB 集群：`MariaDB` 也能承担，但不建议为了它的名义性能优势而从零选它

我的判断是：

- 你这个项目不应为了“理论上谁更快一点”做决策
- 应该围绕“并发一致性 + 演进空间 + Rust 生态贴合度”做决策

### 5.3 生态维度

对 Rust 项目尤其关键的是数据库生态是否和你的技术栈顺手：

| 生态项 | PostgreSQL | MySQL | MariaDB | SQLite |
| --- | --- | --- | --- | --- |
| `sqlx` 支持 | 很强 | 强 | 通过 MySQL 驱动支持 | 很强 |
| `SeaORM` 支持 | 很强 | 强 | 明确支持 | 很强 |
| `Diesel` 支持 | 很强 | 强 | 主要走 MySQL 兼容路径 | 很强 |
| 与 `tokio + axum` 配合 | 很好 | 很好 | 尚可 | 很好 |
| 社区资料密度 | 很高 | 很高 | 中 | 很高 |

结合你当前后端：

- 已经使用 `tokio`
- 当前服务结构偏轻量
- 后续很可能逐步引入连接池、迁移和异步查询

因此 `sqlx + PostgreSQL` 是很自然的一条路。

### 5.4 适用场景维度

最实用的结论是：

- 如果你要一个长期生产方案：选 `PostgreSQL`
- 如果你要最大化复用已有 MySQL 团队经验：选 `MySQL`
- 如果你在 MariaDB 组织内：继续用 `MariaDB`
- 如果你只是想先把持久化接进来，跑通本地和 CI：开发测试可用 `SQLite`

## 6. 面向本项目的建议

### 6.1 推荐方案

推荐方案是：

- 生产数据库：`PostgreSQL`
- Rust 数据访问层：`sqlx`
- 迁移管理：`sqlx migrate`
- 连接池：`sqlx::Pool`

原因：

- 你的服务当前基于 `axum + tokio`
- 认证数据模型天然关系化
- 后续大概率要加设备会话、刷新令牌、审计日志
- 未来如果聊天节点变多，`LISTEN/NOTIFY` 可作为轻量级跨节点通知补充

### 6.2 表设计方向

建议优先拆出这些表：

- `users`
- `auth_identities`
- `sms_codes`
- `device_sessions`
- `refresh_tokens`
- `login_audits`

其中至少要保证：

- `phone` 唯一
- `user_id + device_id` 唯一
- 验证码和刷新令牌有过期时间字段
- 设备会话支持单端失效与全端失效

### 6.3 分阶段落地

建议按下面顺序推进：

1. 先把 `users`、`sms_codes`、`device_sessions` 落库
2. 再把登录、刷新、登出改成事务化流程
3. 然后补 `refresh_tokens` 和 `login_audits`
4. 最后再考虑令牌撤销广播、审计检索、风控字段

这样能避免一次性大改。

## 7. 最终建议摘要

一句话总结：

> 对 Rust IM 后端的认证持久化，`PostgreSQL` 是默认最优解，`MySQL` 是成熟替代，`MariaDB` 更适合存量体系，`SQLite` 只适合开发测试或极小规模单机。

如果你希望后面继续做“设备管理、刷新令牌、多实例鉴权、审计和风控”，那这次数据库就不要只选“能存数据”的，而要选“能支撑认证系统继续长大”的。

## 8. 参考资料

以下为本次调研直接参考的一手资料：

- [PostgreSQL MVCC](https://www.postgresql.org/docs/current/mvcc-intro.html)
- [PostgreSQL JSON Types](https://www.postgresql.org/docs/current/datatype-json.html)
- [PostgreSQL Full Text Search](https://www.postgresql.org/docs/current/textsearch.html)
- [PostgreSQL Logical Replication](https://www.postgresql.org/docs/current/logical-replication.html)
- [PostgreSQL NOTIFY](https://www.postgresql.org/docs/current/sql-notify.html)
- [MySQL InnoDB Multi-Versioning](https://dev.mysql.com/doc/refman/8.4/en/innodb-multi-versioning.html)
- [MySQL JSON Data Type](https://dev.mysql.com/doc/refman/8.4/en/json.html)
- [MySQL Full-Text Search](https://dev.mysql.com/doc/refman/8.4/en/fulltext-search.html)
- [MySQL Replication](https://dev.mysql.com/doc/refman/8.4/en/replication.html)
- [MySQL Group Replication](https://dev.mysql.com/doc/refman/8.4/en/group-replication.html)
- [MariaDB JSON Data Type](https://mariadb.com/docs/server/reference/data-types/string-data-types/json)
- [MariaDB System-Versioned Tables](https://mariadb.com/docs/server/reference/sql-structure/temporal-tables/system-versioned-tables)
- [MariaDB Replication](https://mariadb.com/docs/server/ha-and-performance/standard-replication)
- [MariaDB Galera Cluster Guide](https://mariadb.com/docs/galera-cluster/readme/mariadb-galera-cluster-guide)
- [SQLite When To Use](https://www.sqlite.org/whentouse.html)
- [SQLite WAL](https://sqlite.org/wal.html)
- [SQLite JSON1](https://sqlite.org/json1.html)
- [SQLite FTS5](https://sqlite.org/fts5.html)
- [SQLx README](https://github.com/launchbadge/sqlx)
- [SeaORM Database & Async Runtime](https://www.sea-ql.org/SeaORM/docs/1.1.x/install-and-config/database-and-async-runtime/)
- [Diesel Getting Started](https://diesel.rs/guides/getting-started)
