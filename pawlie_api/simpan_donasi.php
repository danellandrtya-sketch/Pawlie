<?php
require_once "koneksi.php";
require_once "ensure_app_data_columns.php";
require_once "ensure_notifications_schema.php";

$raw = file_get_contents("php://input");
$input = json_decode($raw, true);

if (!is_array($input)) {
    http_response_code(400);
    echo json_encode(["status" => false, "message" => "Payload JSON tidak valid"]);
    exit;
}

try {
    ensureAppDataColumns($conn, "donasi");
    ensureNotificationsSchema($conn);
} catch (Throwable $e) {
    http_response_code(500);
    echo json_encode(["status" => false, "message" => "Gagal menyiapkan pembayaran donasi: " . $e->getMessage()]);
    exit;
}
if (($input["action"] ?? "") === "confirm_payment") {
    $donasiId = intval($input["donasi_id"] ?? 0);
    if ($donasiId <= 0) {
        http_response_code(400);
        echo json_encode(["status" => false, "message" => "ID donasi tidak valid"]);
        exit;
    }

    $conn->begin_transaction();
    try {
        $find = $conn->prepare("SELECT status_pembayaran, invoice_number, kampanye_id, nominal, user_id FROM donasi WHERE id = ? FOR UPDATE");
        $find->bind_param("i", $donasiId);
        if (!$find->execute()) throw new Exception($find->error);
        $donasi = $find->get_result()->fetch_assoc();
        if (!$donasi) throw new Exception("Donasi tidak ditemukan");

        $invoiceNumber = trim((string)($donasi["invoice_number"] ?? ""));
        if ($donasi["status_pembayaran"] !== "Lunas") {
            $invoiceNumber = "INV-DON-" . date("Ymd") . "-" . str_pad((string)$donasiId, 5, "0", STR_PAD_LEFT);
            $update = $conn->prepare("UPDATE donasi SET status_pembayaran = 'Lunas', invoice_number = ? WHERE id = ?");
            $update->bind_param("si", $invoiceNumber, $donasiId);
            if (!$update->execute()) throw new Exception($update->error);

            $nominalPaid = (int)$donasi["nominal"];
            $campaignId = (int)$donasi["kampanye_id"];
            $campaignUpdate = $conn->prepare("UPDATE kampanye_donasi SET dana_terkumpul = dana_terkumpul + ? WHERE id = ?");
            $campaignUpdate->bind_param("ii", $nominalPaid, $campaignId);
            if (!$campaignUpdate->execute() || $campaignUpdate->affected_rows !== 1) {
                throw new Exception($campaignUpdate->error ?: "Kampanye tidak ditemukan");
            }

            $title = "Donasi Berhasil";
            $message = "Pembayaran donasi $invoiceNumber berhasil. Terima kasih sudah mendukung shelter.";
            $status = "Lunas";
            $notificationUserId = $donasi["user_id"];
            if ($notificationUserId === null) {
                $notification = $conn->prepare("INSERT INTO notifikasi (judul, pesan, status_booking) VALUES (?, ?, ?)");
                $notification->bind_param("sss", $title, $message, $status);
            } else {
                $notification = $conn->prepare("INSERT INTO notifikasi (user_id, judul, pesan, status_booking) VALUES (?, ?, ?, ?)");
                $notification->bind_param("isss", $notificationUserId, $title, $message, $status);
            }
            if (!$notification->execute()) throw new Exception($notification->error);
        }

        $conn->commit();
        echo json_encode([
            "status" => true,
            "message" => "Pembayaran donasi berhasil dikonfirmasi",
            "invoice_number" => $invoiceNumber,
        ]);
    } catch (Exception $e) {
        $conn->rollback();
        http_response_code(500);
        echo json_encode(["status" => false, "message" => "Gagal mengonfirmasi donasi: " . $e->getMessage()]);
    }
    exit;
}

$kampanyeId = intval($input["kampanye_id"] ?? 0);
$namaDonatur = trim((string)($input["nama_donatur"] ?? ""));
$nominal = intval($input["nominal"] ?? 0);
$metodePembayaran = trim((string)($input["metode_pembayaran"] ?? "QRIS"));
$pesan = trim((string)($input["pesan"] ?? ""));
$userId = intval($input["user_id"] ?? 0);

if ($kampanyeId <= 0 || $nominal < 10000) {
    http_response_code(400);
    echo json_encode(["status" => false, "message" => "Kampanye dan nominal donasi minimal Rp 10.000 wajib valid"]);
    exit;
}

if ($namaDonatur === "") $namaDonatur = "Donatur Baik";

$stmt = $conn->prepare($userId > 0
    ? "INSERT INTO donasi (user_id, kampanye_id, nama_donatur, nominal, metode_pembayaran, pesan, status_pembayaran) VALUES (?, ?, ?, ?, ?, ?, 'Menunggu Pembayaran')"
    : "INSERT INTO donasi (kampanye_id, nama_donatur, nominal, metode_pembayaran, pesan, status_pembayaran) VALUES (?, ?, ?, ?, ?, 'Menunggu Pembayaran')");
if ($userId > 0) {
    $stmt->bind_param("iisiss", $userId, $kampanyeId, $namaDonatur, $nominal, $metodePembayaran, $pesan);
} else {
    $stmt->bind_param("isiss", $kampanyeId, $namaDonatur, $nominal, $metodePembayaran, $pesan);
}
if (!$stmt->execute()) {
    http_response_code(500);
    echo json_encode(["status" => false, "message" => "Gagal menyimpan donasi: " . $stmt->error]);
    exit;
}

$donasiId = $conn->insert_id;
$title = "Donasi Menunggu Pembayaran";
$message = "Donasi " . number_format($nominal, 0, ",", ".") . " untuk kampanye sedang menunggu pembayaran.";
$status = "Menunggu Pembayaran";
if ($userId > 0) {
    $notification = $conn->prepare("INSERT INTO notifikasi (user_id, judul, pesan, status_booking) VALUES (?, ?, ?, ?)");
    $notification->bind_param("isss", $userId, $title, $message, $status);
} else {
    $notification = $conn->prepare("INSERT INTO notifikasi (judul, pesan, status_booking) VALUES (?, ?, ?)");
    $notification->bind_param("sss", $title, $message, $status);
}
if (!$notification->execute()) {
    http_response_code(500);
    echo json_encode(["status" => false, "message" => "Donasi tersimpan, tetapi notifikasi gagal dibuat: " . $notification->error]);
    exit;
}

echo json_encode([
    "status" => true,
    "message" => "Donasi disimpan dan menunggu pembayaran",
    "id" => $donasiId,
]);
