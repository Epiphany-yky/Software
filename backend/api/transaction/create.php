<?php
require_once __DIR__ . '/../../config.php';

$input = getJsonInput();
$userId = requireUserId($input);

$amount    = floatval($input['amount'] ?? 0);
$categoryId = intval($input['category_id'] ?? 0);
$type      = intval($input['type'] ?? 1);
$date      = $input['date'] ?? date('Y-m-d');
$note      = trim($input['note'] ?? '');

if ($amount <= 0) {
    jsonResponse(400, '金额必须大于0');
}
if ($categoryId <= 0) {
    jsonResponse(400, '请选择分类');
}
if (!preg_match('/^\d{4}-\d{2}-\d{2}$/', $date)) {
    jsonResponse(400, '日期格式错误');
}

$db = getDB();
$stmt = $db->prepare(
    'INSERT INTO transactions (user_id, amount, category_id, type, date, note, created_at)
     VALUES (?, ?, ?, ?, ?, ?, NOW())'
);
$stmt->execute([$userId, $amount, $categoryId, $type, $date, $note]);
$newId = $db->lastInsertId();

jsonResponse(200, '添加成功', ['id' => (int)$newId]);
