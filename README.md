# 记账 App

基于 Flutter 的个人记账应用，本地 SQLite 离线优先 + 云端 MySQL 同步，后端部署在宝塔云服务器。

---

## 技术栈

| 层 | 技术 |
|---|------|
| 前端 | Flutter 3.41 + Dart |
| 状态管理 | Provider |
| 本地存储 | sqflite (SQLite) |
| 图表 | fl_chart |
| 后端 | PHP 8.x (宝塔 Nginx) |
| 数据库 | MySQL 8.x |
| 认证 | bcrypt 密码哈希 |

---

## 项目结构

```
flutter_application_1/
├── lib/
│   ├── main.dart                         # 入口 — MultiProvider + 主题 (teal Material 3)
│   ├── models/
│   │   ├── user.dart                     # 用户模型
│   │   ├── transaction.dart              # 交易记录 — id/serverId/syncStatus/amount/...
│   │   └── category.dart                 # 分类 — 12个预设 + 自定义，iconCodePoint 存 int
│   ├── services/
│   │   ├── api_service.dart              # 云端 API (login/register/交易CRUD/预算)
│   │   └── database_service.dart         # 本地 SQLite — v2 schema，软删除，migration
│   ├── providers/
│   │   ├── auth_provider.dart            # 登录状态 → SharedPreferences 持久化
│   │   ├── transaction_provider.dart     # 交易 CRUD — 本地优先双写 + syncPending()
│   │   └── budget_provider.dart          # 预算管理 — 云端为主
│   ├── pages/
│   │   ├── splash_page.dart              # 启动 — 自动登录检测 → 加载数据 → 触发同步
│   │   ├── login_page.dart               # 登录
│   │   ├── register_page.dart            # 注册
│   │   ├── main_shell.dart               # 底部导航壳 (首页/账单/统计/我的)
│   │   ├── home_page.dart                # 仪表盘 — 收支卡片/饼图/近期交易
│   │   ├── add_transaction_page.dart     # 记账/编辑 — 金额/分类/日期/备注
│   │   ├── transaction_list_page.dart    # 账单列表 — 按日分组/搜索/下拉刷新
│   │   ├── statistics_page.dart          # 统计 — 饼图/柱状图(每日+年度趋势)
│   │   ├── profile_page.dart             # 我的 — 预算管理/分类管理/退出
│   │   └── category_manage_page.dart     # 分类管理 — 添加/删除自定义分类
│   └── widgets/
│       ├── transaction_card.dart         # 交易卡片组件
│       ├── category_picker.dart          # 分类网格选择器
│       └── month_selector.dart           # 月份左右切换器
│
├── backend/                              # 部署到宝塔 wwwroot
│   ├── config.php                        # 数据库连接 + CORS + 工具函数
│   ├── schema.sql                        # MySQL 建表 SQL
│   └── api/
│       ├── login.php                     # 登录 — bcrypt 验证
│       ├── register.php                  # 注册 — bcrypt 哈希存储
│       ├── transaction/
│       │   ├── create.php                # 创建交易
│       │   ├── update.php                # 更新交易 (验证归属)
│       │   ├── delete.php                # 删除交易 (验证归属)
│       │   ├── list.php                  # 列表查询 (筛选/搜索)
│       │   └── sync.php                  # 批量同步
│       └── budget/
│           ├── set.php                   # 设置预算 (UPSERT)
│           └── get.php                   # 查询预算
│
├── BUGFIX_LOG.md                         # 问题修复记录 (12个Bug)
└── pubspec.yaml
```

---

## 功能清单

| 功能 | 本地 | 云端 |
|------|:----:|:----:|
| 登录/注册 | — | ✅ MySQL bcrypt |
| 记账/编辑/删除 | ✅ SQLite | ✅ 自动同步 |
| 账单列表 + 搜索 | ✅ 本地 | — |
| 收支仪表盘 | ✅ 本地计算 | — |
| 分类饼图 + 趋势柱状图 | ✅ fl_chart | — |
| 月度/年度统计 | ✅ 本地计算 | — |
| 预算设置 + 进度条 | — | ✅ 云端存取 |
| 自定义分类 | ✅ SQLite | — |
| 离线记账 | ✅ pending | 联网后自动上传 |
| 换设备恢复 | — | ✅ pullFromCloud() |

---

## 同步机制

```
在线：记账 → SQLite(pending_create) → 云端API → 标记 synced + 回填 server_id
离线：记账 → SQLite(pending_create) → API 失败 → 保持 pending
恢复：App启动/登录/下拉刷新 → syncPending()
      → pending_create → create API → markSynced
      → pending_update → update API → markSynced
      → pending_delete → delete API → hardDelete
```

`sync_status` 枚举值：

| 值 | 含义 |
|----|------|
| `synced (0)` | 已同步 |
| `pending_create (1)` | 离线新建，待上传 |
| `pending_update (2)` | 离线修改，待上传 |
| `pending_delete (3)` | 离线删除，待同步后硬删 |

---

## 后端部署（宝塔）

### 1. 创建数据库

在宝塔面板 → 数据库 → 添加数据库，记下数据库名/用户名/密码。

执行 `backend/schema.sql` 建表（phpMyAdmin → SQL → 粘贴执行）。

### 2. 上传文件
    
将 `backend/` 目录下的所有文件上传到网站根目录：

```
wwwroot/
├── config.php            ← 修改 DB_HOST/DB_NAME/DB_USER/DB_PASS
├── api/
│   ├── login.php
│   ├── register.php
│   ├── transaction/
│   │   ├── create.php
│   │   ├── update.php
│   │   ├── delete.php
│   │   ├── list.php
│   │   └── sync.php
│   └── budget/
│       ├── set.php
│       └── get.php
```

### 3. 修改 Flutter API 地址

`lib/services/api_service.dart` 中修改 `baseUrl` 为你的服务器 IP/域名。

---

## 构建

```bash
# Debug (开发)
flutter run

# Release APK (注意 --no-tree-shake-icons 是必须的)
flutter build apk --release --no-tree-shake-icons
```

> `--no-tree-shake-icons` 的原因：分类模型使用动态 `IconData(codePoint)`，无法在编译期 tree shake。详见 BUGFIX_LOG.md Bug 11。

---

## 数据流示意

```
┌─────────────┐     HTTP JSON      ┌─────────────┐
│  Flutter App │ ◄──────────────► │  PHP (宝塔)  │
│  (Provider)  │                   │  API 层      │
├─────────────┤                   ├─────────────┤
│  SQLite     │                   │  MySQL       │
│  (离线兜底)  │                   │  (主存储)    │
└─────────────┘                   └─────────────┘
```

---

## 问题记录

开发过程中累计修复 12 个 Bug，详见 [BUGFIX_LOG.md](BUGFIX_LOG.md)，涵盖：
- PHP `php://input` 一次性消费陷阱
- PHP-FPM static 变量跨请求污染
- MySQL DECIMAL → JSON String 类型转换
- IconData 非 const 导致 Release 构建失败
- 云端同步未接入/离线数据丢失/编辑丢 serverId 等
