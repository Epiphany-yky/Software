<?php
require_once __DIR__ . '/../../config.php';

$input = getJsonInput();
$userId = requireUserId($input);

$startDate = $input['start_date'] ?? null;
$endDate   = $input['end_date'] ?? null;
$type      = isset($input['type']) ? intval($input['type']) : null;
$categoryId = isset($input['category_id']) ? intval($input['category_id']) : null;
$keyword   = trim($input['keyword'] ?? '');

$db = getDB();

$where = 'WHERE user_id = ?';
$params = [$userId];

if ($startDate) {
    $where .= ' AND date >= ?';
    $params[] = $startDate;
}
if ($endDate) {
    $where .= ' AND date <= ?';
    $params[] = $endDate;
}
if ($type !== null) {
    $where .= ' AND type = ?';
    $params[] = $type;
}
if ($categoryId) {
    $where .= ' AND category_id = ?';
    $params[] = $categoryId;
}
if ($keyword !== '') {
    $where .= ' AND note LIKE ?';
    $params[] = '%' . $keyword . '%';
}

$sql = "SELECT id, amount, category_id, type, date, note, created_at
        FROM transactions $where
        ORDER BY date DESC, created_at DESC";

$stmt = $db->prepare($sql);
$stmt->execute($params);
$rows = $stmt->fetchAll();

jsonResponse(200, 'success', $rows);
