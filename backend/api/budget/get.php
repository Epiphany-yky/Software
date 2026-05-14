<?php
require_once __DIR__ . '/../../config.php';

$input = getJsonInput();
$userId = requireUserId($input);

$month = $input['month'] ?? date('Y-m');

if (!preg_match('/^\d{4}-\d{2}$/', $month)) {
    jsonResponse(400, '月份格式错误');
}

$db = getDB();
$stmt = $db->prepare(
    'SELECT category_id, amount FROM budgets WHERE user_id = ? AND month = ?'
);
$stmt->execute([$userId, $month]);
$rows = $stmt->fetchAll();

$budgets = [];
$total = 0;
foreach ($rows as $row) {
    if ($row['category_id'] === null) {
        $total = floatval($row['amount']);
    } else {
        $budgets[(int)$row['category_id']] = floatval($row['amount']);
    }
}

jsonResponse(200, 'success', [
    'total' => $total,
    'categories' => $budgets,
    'month' => $month,
]);
