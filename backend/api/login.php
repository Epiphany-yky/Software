<?php
header('Content-Type: application/json; charset=utf-8');
header('Access-Control-Allow-Origin: *');
header('Access-Control-Allow-Methods: POST, OPTIONS');
header('Access-Control-Allow-Headers: Content-Type');

if ($_SERVER['REQUEST_METHOD'] === 'OPTIONS') {
    http_response_code(204);
    exit;
}

require_once __DIR__ . '/../config.php';

if ($_SERVER['REQUEST_METHOD'] !== 'POST') {
    jsonResponse(405, '请求方法不允许');
}

$input = getJsonInput();

if (empty($input['username']) || empty($input['password'])) {
    jsonResponse(400, '用户名和密码不能为空');
}

$username = trim($input['username']);
$password = $input['password'];

try {
    $db = getDB();
    $stmt = $db->prepare('SELECT user_id, username, password FROM users WHERE username = :username LIMIT 1');
    $stmt->execute(['username' => $username]);
    $user = $stmt->fetch();

    if (!$user || !password_verify($password, $user['password'])) {
        jsonResponse(401, '用户名或密码错误');
    }

    // 返回 user_id 在顶层，Flutter AuthProvider 直接读取
    echo json_encode([
        'code' => 200,
        'message' => '登录成功',
        'user_id' => (int)$user['user_id'],
        'username' => $user['username'],
    ], JSON_UNESCAPED_UNICODE);
    exit;
} catch (PDOException $e) {
    jsonResponse(500, '服务器错误');
}
