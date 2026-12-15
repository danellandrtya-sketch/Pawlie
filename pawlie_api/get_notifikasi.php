<?php
ini_set("display_errors", "0");
error_reporting(E_ALL);
header("Content-Type: application/json; charset=UTF-8");
header("Access-Control-Allow-Origin: *");
header("Access-Control-Allow-Methods: GET, POST, OPTIONS");
header("Access-Control-Allow-Headers: Content-Type");

if ($_SERVER["REQUEST_METHOD"] === "OPTIONS") {
    http_response_code(200);
    exit;
}

ob_start();
require_once "koneksi.php";
require_once "ensure_notifications_schema.php";

try {
    ensureNotificationsSchema($conn);
} catch (Throwable $e) {
    http_response_code(500);
    ob_clean();
    echo json_encode(["status" => false, "message" => $e->getMessage()]);
    exit;
}

$userId = intval($_REQUEST["user_id"] ?? 0);

if ($_SERVER["REQUEST_METHOD"] === "POST") {
    $raw = file_get_contents("php://input");
    $body = json_decode($raw, true);
    if (!is_array($body)) $body = $_POST;
    $userId = intval($body["user_id"] ?? $userId);

    if (($body["action"] ?? "") === "mark_all_read") {
        if ($userId > 0) {
            $stmt = $conn->prepare("UPDATE notifikasi SET is_read = 1 WHERE user_id = ? OR user_id IS NULL");
            $stmt->bind_param("i", $userId);
            $stmt->execute();
        } else {
            $conn->query("UPDATE notifikasi SET is_read = 1");
        }
        ob_clean();
        echo json_encode(["status" => true, "message" => "Semua notifikasi ditandai sudah dibaca."]);
        exit;
    }

    $id = intval($body["id"] ?? 0);
    if ($id > 0) {
        if ($userId > 0) {
            $stmt = $conn->prepare("UPDATE notifikasi SET is_read = 1 WHERE id = ? AND (user_id = ? OR user_id IS NULL)");
            $stmt->bind_param("ii", $id, $userId);
        } else {
            $stmt = $conn->prepare("UPDATE notifikasi SET is_read = 1 WHERE id = ?");
            $stmt->bind_param("i", $id);
        }
        $stmt->execute();
        ob_clean();
        echo json_encode(["status" => true, "message" => "Notifikasi diperbarui."]);
        exit;
    }
}

if ($userId > 0) {
    $stmt = $conn->prepare("SELECT id, booking_id, judul, pesan, status_booking, is_read, created_at FROM notifikasi WHERE user_id = ? OR user_id IS NULL ORDER BY id DESC LIMIT 50");
    $stmt->bind_param("i", $userId);
    $stmt->execute();
    $res = $stmt->get_result();
} else {
    $res = $conn->query("SELECT id, booking_id, judul, pesan, status_booking, is_read, created_at FROM notifikasi ORDER BY id DESC LIMIT 50");
}

if (!$res) {
    http_response_code(500);
    ob_clean();
    echo json_encode(["status" => false, "message" => "Query gagal: " . $conn->error]);
    exit;
}

$items = [];
$unreadCount = 0;
while ($row = $res->fetch_assoc()) {
    $isRead = (int)($row["is_read"] ?? 0) === 1;
    if (!$isRead) $unreadCount++;
    $items[] = [
        "id" => (string)$row["id"],
        "booking_id" => (string)($row["booking_id"] ?? ""),
        "judul" => (string)($row["judul"] ?? ""),
        "pesan" => (string)($row["pesan"] ?? ""),
        "status_booking" => (string)($row["status_booking"] ?? ""),
        "is_read" => $isRead,
        "created_at" => (string)($row["created_at"] ?? ""),
    ];
}

ob_clean();
echo json_encode([
    "status" => true,
    "unread_count" => $unreadCount,
    "data" => $items
]);
