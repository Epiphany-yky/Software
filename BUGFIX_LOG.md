# 记账 App 问题修复记录

## 架构简述

本地 SQLite + 云端 MySQL 双写架构。`sync_status` 字段标记同步状态：

| 值 | 含义 |
|----|------|
| 0 | 已同步 |
| 1 | 本地新建，待上传 |
| 2 | 本地修改，待上传 |
| 3 | 本地删除，待同步 |

---

## Bug 1 — TransactionProvider 未注入 userId，所有交易请求被拒

**根因：** `TransactionProvider` 内部有自己独立的 `ApiService` 实例，但从未调用 `setUserId()`。所有交易 API 请体里缺少 `user_id`，后端 `requireUserId()` 返回 `401 "请先登录"`。

`splash_page.dart` 和 `login_page.dart` 只给 `BudgetProvider` 注入了 userId，漏掉了 `TransactionProvider`。

**修复：**
- `transaction_provider.dart` 新增 `setUserId()` 方法
- `splash_page.dart` / `login_page.dart` 增加 `txProvider.setUserId(auth.user!.userId)`

```dart
// splash_page.dart - 修复后
budget.setUserId(auth.user!.userId);
txProvider.setUserId(auth.user!.userId);  // 新增
```

---

## Bug 2 — 编辑交易时 serverId 丢失

**根因：** `add_transaction_page.dart` 构造编辑后的 Transaction 时没有传入 `serverId` 参数，云端 ID 被丢弃。后续 `updateTransaction()` 中 `t.serverId != null` 为 false，更新请求永远不会发出。

```dart
// 修复前 - serverId 丢失
final tx = Transaction(
  id: widget.transaction?.id,
  amount: amount,
  ...
);

// 修复后
final tx = Transaction(
  id: widget.transaction?.id,
  serverId: widget.transaction?.serverId,  // 新增
  amount: amount,
  ...
);
```

---

## Bug 3 — 所有 catch 块静默吞错误

**根因：** 全项目 12+ 处 `catch (_) {}`，无任何日志输出。后端即使返回 401/400 错误码，前端也无法感知。

**修复：** 所有关键 catch 块加入 `debugPrint` 输出异常信息。

---

## Bug 4 — DB 迁移遗留 NULL 值

**根因：** v1 → v2 迁移时 `ALTER TABLE ADD COLUMN sync_status INTEGER DEFAULT 0` 只对新插入行生效，已有行的 `sync_status` 为 NULL。而查询使用 `WHERE sync_status != 0`（SQL 中 `NULL != 0` 为 NULL/FALSE），导致旧数据全部不可见。

**修复：** 迁移末尾追加：
```sql
UPDATE transactions SET sync_status = 0 WHERE sync_status IS NULL;
```

---

## Bug 5 — 重新安装后不会拉取云端数据

**根因：** `syncPending()` 开头有 `if (pending.isEmpty) return;`。重新安装后本地 DB 为空，`getPendingTransactions()` 返回空列表，函数直接 return，**云端拉取逻辑永远不会执行**。

```dart
// 修复前
Future<void> syncPending() async {
  final pending = await _db.getPendingTransactions();
  if (pending.isEmpty) return;   // ← 新设备直接退出，不拉云端数据
  // ... 云端拉取在下面，永远不会执行
}

// 修复后
Future<void> syncPending() async {
  final pending = await _db.getPendingTransactions();
  if (pending.isNotEmpty) {
    // 推送本地待同步数据...
  }
  await pullFromCloud();  // 无论有没有 pending，都拉取云端
}
```

---

## Bug 6 — MySQL DECIMAL 类型导致 JSON 解析崩溃

**根因：** MySQL 的 `amount` 列是 `DECIMAL(12,2)`。PHP PDO 在 `ATTR_EMULATE_PREPARES => false` 模式下，会把 DECIMAL 作为**字符串**返回来保证精度。服务器 JSON 响应中 `"amount": "100.00"` 是字符串而非数字。

Flutter 端 `fromJson()` 使用 `as num` 强转：

```dart
// 修复前 — String 强转 num 抛异常
amount: (json['amount'] as num).toDouble(),

// 修复后 — 兼容字符串和数字
amount: double.tryParse(json['amount'].toString()) ?? 0,
```

异常被 `pullFromCloud()` 的 catch 吞掉，导致 `fetchTransactions()` 静默失败，云端数据无法写入本地 DB。

---

## Bug 7 — Android 13+ 自适应图标缺失

**根因：** 项目只有 PNG 启动图标，缺少 `mipmap-anydpi-v26/ic_launcher.xml` 自适应图标配置。Android 13+ 需要 `<adaptive-icon>` 和 `<monochrome>` 图层。

**修复：** 新建三个资源文件：
- `mipmap-anydpi-v26/ic_launcher.xml` — adaptive-icon 定义
- `drawable/ic_launcher_foreground.xml` — 前景矢量图
- `drawable/ic_launcher_background.xml` — 背景色

---

## 问题关联图

```
用户记账 → Bug6(amount解析) + Bug1(缺userId) → 服务器拒绝/崩溃
                      ↓
                本地标记 pending_create
                      ↓
重新安装 → Bug5(提前return) → 不拉云端 → 数据丢失
                      ↓
              修复5后拉回数据 → Bug6 → JSON解析失败 → 仍然为空
                      ↓
编辑已有记录 → Bug2(丢serverId) → 更新永远不会推送
                      ↓
         Bug3(静默吞错) → 全程零反馈，问题不可见
                      ↓
         Bug4(NULL值) → 旧版本升级用户数据不可见
```

---

## Bug 8 — `php://input` 被重复读取，交易创建/更新请求体丢失

**根因：** PHP 的 `php://input` 流只能读取**一次**。所有交易 API 文件最初都是先调 `requireUserId()`（内部调 `getJsonInput()` 消费 php://input），再调 `getJsonInput()` 读业务字段。第二次读取返回空字符串，`amount`/`category_id` 等字段全为默认值。

```php
// 修复前 — php://input 被 requireUserId() 消费后，$input 为空
$userId = requireUserId();   // 内部调 getJsonInput() → 消费 php://input
$input = getJsonInput();      // 返回空数组
```

**修复：** 每个 API 文件先读 `$input`，再传给 `requireUserId($input)`，php://input 只读一次。

```php
// 修复后
$input = getJsonInput();            // 先读
$userId = requireUserId($input);    // 传入已读数据
```

受影响的文件：`create.php` `update.php` `delete.php` `list.php` `sync.php` `budget/set.php` `budget/get.php`

---

## Bug 9 — PHP-FPM `static` 变量跨请求污染

**根因：** `getJsonInput()` 最初使用了 `static $cached` 来缓存 JSON 解析结果。PHP-FPM 会复用 worker 进程，static 变量在同一个 worker 处理的**多个 HTTP 请求之间**存活。如果前一个请求读到空数据（OPTIONS 预检请求、400 错误请求等），后续请求会拿到缓存的空数组，导致 `requireUserId()` 返回 401。

```php
// 修复前 — 跨请求污染
function getJsonInput(): array {
    static $cached = null;          // worker 复用时不清空
    if ($cached !== null) return $cached;  // 返回上一个请求的旧数据
    // ...
}
```

**修复：** 移除 static 缓存，每次调用都重新读取 `php://input`（配合 Bug 8 修复保证只读一次）。

---

## Bug 10 — 登录/注册 API 响应 `user_id` 嵌套层级不匹配

**根因：** 旧版 `login.php` 和 `register.php` 把 `user_id` 包在 `data` 对象里：

```json
{"code":200, "message":"登录成功", "data": {"user_id": 1, "username": "test"}}
```

但 Flutter `AuthProvider` 直接从顶层读取：

```dart
final userId = result['user_id'] as int? ?? 0;  // 期望顶层，实际在 data 里 → 拿到 null → 0
```

**修复：** PHP 响应改为顶层字段，与 Flutter 对齐：

```json
{"code":200, "message":"登录成功", "user_id":1, "username":"test"}
```

同时统一数据库列名为 `user_id`（旧版用 `id`）。

---

## Bug 11 — `IconData` 非 const 导致 Release 构建失败

**报错：** `This application cannot tree shake icons fonts. It has non-constant instances of IconData`

**根因：** `Category` 模型的 `fromMap()`/`fromJson()` 工厂方法中动态构造了 `IconData(map['icon_code'] as int, fontFamily: 'MaterialIcons')`。Flutter 的 Release 构建会对图标字体做 tree shaking，要求所有 `IconData` 实例都是编译时常量。动态构造无法被 tree shaker 分析。

```dart
// 修复前 — 动态 IconData，tree shaker 拒绝
final IconData icon;
factory Category.fromMap(Map<String, dynamic> map) {
    return Category(
        icon: IconData(map['icon_code'] as int, fontFamily: 'MaterialIcons'),  // 非 const
```

**修复：** 将字段从 `IconData icon` 改为 `int iconCodePoint`，用 getter 按需生成 `IconData`，并配合 `--no-tree-shake-icons` 构建参数：

```dart
// 修复后 — 存 int codePoint，getter 按需生成
final int iconCodePoint;
IconData get icon => IconData(iconCodePoint);

// 默认分类使用字面量 codePoint
static const List<Category> defaultExpenseCategories = [
    Category(id: 1, name: '餐饮', iconCodePoint: 0xe532, ...),  // 0xe532 = Icons.restaurant.codePoint
```

构建命令：`flutter build apk --release --no-tree-shake-icons`

---

## Bug 12 — 记账数据只存本地 SQLite，云端从未被写入

**根因：** 最早的架构设计为"本地 SQLite 为主，云端 fire-and-forget 为辅"。但 `syncToServer()` 只是预留的空壳，**从未被调用**。用户登录、记账一切正常，但数据全在手机里，服务器 `transactions` 表始终为空，登录成了摆设。

**修复：** 重构为"本地优先 + 云端跟进"架构：
- `TransactionProvider` 增删改先写本地 DB → 立即更新 UI → 尝试调云端 API → 成功则标记 `synced`
- 新增 `syncPending()` 遍历本地 `pending_*` 记录推送到云端
- App 启动、登录后、下拉刷新时自动调用 `syncPending()`
- 新增 `pullFromCloud()` 支持换设备时恢复数据

详见 [Bug 5](#bug-5--重新安装后不会拉取云端数据)。

---

## 教训

1. **类型安全** — 跨语言数据交换（PHP → JSON → Dart）时，数据库字段类型可能在序列化过程中改变（DECIMAL → String），不要假设 JSON 值的类型
2. **不要吞错误** — `catch (_) {}` 是调试的噩梦，至少加一行日志
3. **依赖注入** — 多个 Provider 各自创建 `ApiService` 实例，容易漏配状态（userId），用统一的 Service Locator 或构造函数注入会更安全
4. **尽早测试端到端** — 在第一个设备上验证完 CRUD 后，立刻用第二个设备（或卸载重装）测试数据恢复流程
5. **`php://input` 是一次性的** — PHP 中读取 POST body 的流只能消费一次，需要读一次存变量，到处传递
6. **PHP-FPM 有状态陷阱** — `static` 变量在 worker 进程级别存活，不要用 `static` 缓存请求级数据（HTTP 请求是无状态的，但 PHP-FPM worker 不是）
7. **前后端字段层级对齐** — API 响应格式的嵌套层级要在前后端之间明确定义，不一致会导致静默的 null/0 取值
