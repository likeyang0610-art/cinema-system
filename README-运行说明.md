# 影院售票系统运行说明

项目目录：`D:\Codex\cinema-system`

启动顺序：**MySQL（3306）→ 后端（8080）→ 前端（5173）**。

## 一键启动（推荐）

双击项目根目录中的 `start-all.bat`，或者在 CMD 中执行：

```bat
cd /d D:\Codex\cinema-system
start-all.bat
```

启动成功后访问 <http://localhost:5173>。

一键启动时会自动检查数据库升级：如果缺少原子锁座所需的 `seat_reservation` 表，
或数据库仍使用旧版 `FOR UPDATE` 下单过程，脚本会自动补齐表数据并部署当前存储过程。

## 分别启动

### 1. MySQL

本项目的数据位于 `D:\MySQL\mysql-data-20248`，直接运行：

```bat
"D:\MySQL\MySQL Server 8.0\bin\mysqld.exe" --defaults-file="D:\MySQL\MySQL Server 8.0\my.ini" --datadir="D:\MySQL\mysql-data-20248"
```

> `net start MySQL80` 使用的是 `my.ini` 中的默认数据目录，不是本项目的自定义数据目录，因此本项目优先使用上面的命令或 `start-all.bat`。

| 配置 | 值 |
| --- | --- |
| 地址 | `127.0.0.1:3306` |
| 数据库 | `DB` |
| 用户名 | `root` |
| 密码 | 空 |

数据库已经初始化过时，无需每次启动都重新执行 `sql` 目录中的脚本。

如果不使用一键启动，也可以手动执行 `sql/add_seat_reservation_20260926.sql` 和 `sql/triggers_procedures.sql` 完成升级。新库按顺序执行 `schema.sql`、`triggers_procedures.sql` 和其他初始化脚本即可。

### 2. 后端

双击 `start-backend.bat`，或者执行：

```bat
cd /d D:\Codex\cinema-system\backend
java -jar target\cinema-backend-1.0.0.jar
```

后端地址：<http://localhost:8080>。

修改后端源码后，先使用 **JDK 21** 重新打包：

```bat
"D:\JAVA IDEA\IntelliJ IDEA Community Edition 2025.2\plugins\maven\lib\maven3\bin\mvn.cmd" -f "D:\Codex\cinema-system\backend\pom.xml" clean package -DskipTests -Dmaven.repo.local=C:\Users\20248\.m2\repository
```

> Maven 会使用系统 `JAVA_HOME` 指向的 JDK 21。可先运行 `java -version` 和 `javac -version` 确认版本。

### 3. 前端

双击 `start-frontend.bat`，或者在 CMD 中执行：

```bat
cd /d D:\Codex\cinema-system\frontend
set PATH=C:\Users\20248\AppData\Local\OpenAI\Codex\runtimes\cua_node\84464046935436b8\bin;%PATH%
npm run dev
```

前端地址：<http://localhost:5173>。

如果是第一次运行或 `node_modules` 不存在，先执行：

```bat
npm install
npm run dev
```

## 验证服务

在 PowerShell 中执行：

```powershell
Test-NetConnection 127.0.0.1 -Port 3306
Test-NetConnection 127.0.0.1 -Port 8080
Test-NetConnection 127.0.0.1 -Port 5173
```

三条结果中的 `TcpTestSucceeded` 都应为 `True`。

## 演示账号

| 角色 | 账号 | 密码 |
| --- | --- | --- |
| 普通用户 | `u001`（也可使用 `u001` 至 `u015`） | `123456` |
| 管理员 | `admin` | `admin123` |

管理后台：<http://localhost:5173/admin>。

## 常见问题

- 后端提示数据库连接失败：先确认 MySQL 的 3306 端口已经监听。
- 8080 被占用：关闭旧后端进程后重新启动。
- 5173 被占用：通常表示前端已经运行，不要重复启动。
- 找不到 `npm`：使用 `start-frontend.bat`，脚本会自动寻找 Codex 自带的 Node.js。
- 修改前端代码后：Vite 通常会自动刷新，无需重新打包。
- 修改后端代码后：重新执行 Maven 打包命令，然后重启后端。
