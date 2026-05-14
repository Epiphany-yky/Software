<?php
// ============================================
// 数据库配置文件 - 请修改为你的宝塔数据库信息
// ============================================
header('Content-Type: application/json; charset=utf-8');
header('Access-Control-Allow-Origin: *');
header('Access-Control-Allow-Headers: Content-Type');
header('Access-Control-Allow-Methods: GET, POST, OPTIONS');

if ($_SERVER['REQUEST_METHOD'] === 'OPTIONS') {
    http_response_code(200);
    exit;
}

define('DB_HOST', 'localhost');
define('DB_NAME', 'ledger');        // 修改为宝塔创建的数据库名
define('DB_USER', 'ledger');        // 修改为数据库用户名
define('DB_PASS', '123qweiop'); // 修改为数据库密码

function getDB(): PDO {
    static $pdo = null;
    if ($pdo === null) {
        $dsn = 'mysql:host=' . DB_HOST . ';dbname=' . DB_NAME . ';charset=utf8mb4';
        $pdo = new PDO($dsn, DB_USER, DB_PASS, [
            PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION,
            PDO::ATTR_DEFAULT_FETCH_MODE => PDO::FETCH_ASSOC,
            PDO::ATTR_EMULATE_PREPARES => false,
        ]);
    }
    return $pdo;
}

function jsonResponse(int $code, string $message, $data = null): void {
    $res = ['code' => $code, 'message' => $message];
    if ($data !== null) {
        $res['data'] = $data;
    }
    echo json_encode($res, JSON_UNESCAPED_UNICODE);
    exit;
}

function getJsonInput(): array {
    $raw = file_get_contents('php://input');
    $data = json_decode($raw, true);
    return is_array($data) ? $data : [];
}

function requireUserId(?array $input = null): int {
    if ($input === null) {
        $input = getJsonInput();
    }
    $userId = intval($input['user_id'] ?? 0);
    if (!$userId) {
        jsonResponse(401, '请先登录');
    }
    $db = getDB();
    $stmt = $db->prepare('SELECT user_id FROM users WHERE user_id = ?');
    $stmt->execute([$userId]);
    if (!$stmt->fetch()) {
        jsonResponse(401, '用户不存在');
    }
    return $userId;
}
