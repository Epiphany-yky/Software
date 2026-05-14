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

if (mb_strlen($username) < 2 || mb_strlen($username) > 50) {
    jsonResponse(400, '用户名长度需在2-50个字符之间');
}
if (strlen($password) < 6) {
    jsonResponse(400, '密码长度不能少于6位');
}

try {
    $db = getDB();

    $stmt = $db->prepare('SELECT user_id FROM users WHERE username = :username LIMIT 1');
    $stmt->execute(['username' => $username]);
    if ($stmt->fetch()) {
        jsonResponse(409, '用户名已存在');
    }

    $hashed = password_hash($password, PASSWORD_BCRYPT);
    $stmt = $db->prepare('INSERT INTO users (username, password) VALUES (:username, :password)');
    $stmt->execute(['username' => $username, 'password' => $hashed]);

    echo json_encode([
        'code' => 200,
        'message' => '注册成功',
        'user_id' => (int)$db->lastInsertId(),
        'username' => $username,
    ], JSON_UNESCAPED_UNICODE);
    exit;
} catch (PDOException $e) {
    jsonResponse(500, '服务器错误');
}
