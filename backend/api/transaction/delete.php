<?php
require_once __DIR__ . '/../../config.php';

$input = getJsonInput();
$userId = requireUserId($input);

$id = intval($input['id'] ?? 0);

if ($id <= 0) {
    jsonResponse(400, '缺少记录ID');
}

$db = getDB();
$stmt = $db->prepare('DELETE FROM transactions WHERE id = ? AND user_id = ?');
$stmt->execute([$id, $userId]);

if ($stmt->rowCount() === 0) {
    jsonResponse(404, '记录不存在');
}

jsonResponse(200, '删除成功');
