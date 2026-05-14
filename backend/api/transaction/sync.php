<?php
require_once __DIR__ . '/../../config.php';

$input = getJsonInput();
$userId = requireUserId($input);

$transactions = $input['transactions'] ?? [];

if (empty($transactions)) {
    jsonResponse(200, '无数据需要同步', ['synced' => 0]);
}

$db = getDB();
$synced = 0;

foreach ($transactions as $t) {
    $id      = intval($t['id'] ?? 0);
    $amount  = floatval($t['amount'] ?? 0);
    $catId   = intval($t['category_id'] ?? 0);
    $type    = intval($t['type'] ?? 1);
    $date    = $t['date'] ?? date('Y-m-d');
    $note    = trim($t['note'] ?? '');

    if ($amount <= 0 || $catId <= 0) continue;

    if ($id > 0) {
        // 检查是否属于当前用户
        $check = $db->prepare('SELECT id FROM transactions WHERE id = ? AND user_id = ?');
        $check->execute([$id, $userId]);
        if ($check->fetch()) {
            $stmt = $db->prepare(
                'UPDATE transactions SET amount=?, category_id=?, type=?, date=?, note=? WHERE id=? AND user_id=?'
            );
            $stmt->execute([$amount, $catId, $type, $date, $note, $id, $userId]);
            $synced++;
        }
    } else {
        $stmt = $db->prepare(
            'INSERT INTO transactions (user_id, amount, category_id, type, date, note, created_at)
             VALUES (?, ?, ?, ?, ?, ?, NOW())'
        );
        $stmt->execute([$userId, $amount, $catId, $type, $date, $note]);
        $synced++;
    }
}

jsonResponse(200, '同步完成', ['synced' => $synced]);
