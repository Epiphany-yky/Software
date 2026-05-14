<?php
require_once __DIR__ . '/../../config.php';

$input = getJsonInput();
$userId = requireUserId($input);

$id         = intval($input['id'] ?? 0);
$amount     = floatval($input['amount'] ?? 0);
$categoryId = intval($input['category_id'] ?? 0);
$type       = intval($input['type'] ?? 1);
$date       = $input['date'] ?? date('Y-m-d');
$note       = trim($input['note'] ?? '');

if ($id <= 0) {
    jsonResponse(400, '缺少记录ID');
}

$db = getDB();

// 验证记录属于当前用户
$stmt = $db->prepare('SELECT id FROM transactions WHERE id = ? AND user_id = ?');
$stmt->execute([$id, $userId]);
if (!$stmt->fetch()) {
    jsonResponse(404, '记录不存在');
}

$stmt = $db->prepare(
    'UPDATE transactions SET amount = ?, category_id = ?, type = ?, date = ?, note = ?
     WHERE id = ? AND user_id = ?'
);
$stmt->execute([$amount, $categoryId, $type, $date, $note, $id, $userId]);

jsonResponse(200, '修改成功');
