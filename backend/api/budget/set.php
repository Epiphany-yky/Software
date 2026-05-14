<?php
require_once __DIR__ . '/../../config.php';

$input = getJsonInput();
$userId = requireUserId($input);

$categoryId = isset($input['category_id']) ? intval($input['category_id']) : null;
$amount     = floatval($input['amount'] ?? 0);
$month      = $input['month'] ?? date('Y-m');

if (!preg_match('/^\d{4}-\d{2}$/', $month)) {
    jsonResponse(400, '月份格式错误，正确格式: 2026-05');
}

$db = getDB();

if ($amount <= 0) {
    // 删除预算
    $stmt = $db->prepare(
        'DELETE FROM budgets WHERE user_id = ? AND category_id <=> ? AND month = ?'
    );
    $stmt->execute([$userId, $categoryId, $month]);
    jsonResponse(200, '预算已取消');
} else {
    // 插入或更新
    $stmt = $db->prepare(
        'INSERT INTO budgets (user_id, category_id, amount, month)
         VALUES (?, ?, ?, ?)
         ON DUPLICATE KEY UPDATE amount = VALUES(amount)'
    );
    $stmt->execute([$userId, $categoryId, $amount, $month]);
    jsonResponse(200, '预算设置成功');
}
