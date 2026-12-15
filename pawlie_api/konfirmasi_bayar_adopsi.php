<?php
require_once "koneksi.php";
require_once "ensure_app_data_columns.php";
require_once "ensure_notifications_schema.php";
header("Content-Type: application/json; charset=UTF-8");

$input = json_decode(file_get_contents("php://input"), true);
if (!is_array($input)) {
    http_response_code(400);
    echo json_encode(["status" => false, "message" => "Payload JSON tidak valid."]);
    exit;
}

$userId = intval($input["user_id"] ?? 0);
$applicationId = intval($input["pengajuan_id"] ?? 0);
$methodKey = strtoupper(trim((string)($input["metode_pembayaran"] ?? "")));
if ($userId <= 0 || $applicationId <= 0 ||
    !in_array($methodKey, ["QRIS", "TRANSFER"], true)) {
    http_response_code(400);
    echo json_encode(["status" => false, "message" => "Data pembayaran adopsi tidak valid."]);
    exit;
}
$requestedMethod = $methodKey === "TRANSFER" ? "Transfer" : "QRIS";

try {
    ensureAppDataColumns($conn, "pengajuan_adopsi");
    ensureNotificationsSchema($conn);
    $conn->begin_transaction();

    $find = $conn->prepare(
        "SELECT id, user_id, status, status_pembayaran, ongkir, invoice_number,
                nomor_sertifikat, metode_pembayaran_adopsi
         FROM pengajuan_adopsi
         WHERE id = ?
         FOR UPDATE"
    );
    if (!$find) {
        throw new RuntimeException("Gagal menyiapkan pembayaran adopsi: " . $conn->error);
    }
    $find->bind_param("i", $applicationId);
    if (!$find->execute()) {
        throw new RuntimeException("Gagal membaca pengajuan adopsi: " . $find->error);
    }
    $application = $find->get_result()->fetch_assoc();
    if (!$application || (int)$application["user_id"] !== $userId) {
        $conn->rollback();
        http_response_code(404);
        echo json_encode(["status" => false, "message" => "Pengajuan adopsi tidak ditemukan."]);
        exit;
    }
    if ($application["status_pembayaran"] === "Lunas") {
        $conn->commit();
        echo json_encode([
            "status" => true,
            "invoice_number" => $application["invoice_number"],
            "metode_pembayaran" => $application["metode_pembayaran_adopsi"],
            "message" => "Pembayaran adopsi sudah tercatat.",
        ], JSON_UNESCAPED_UNICODE);
        exit;
    }
    if ($application["status"] !== "Disetujui") {
        $conn->rollback();
        http_response_code(409);
        echo json_encode(["status" => false, "message" => "Pembayaran hanya tersedia setelah pengajuan adopsi disetujui admin."]);
        exit;
    }

    $amount = (int)$application["ongkir"];
    if ($amount <= 0) {
        $conn->rollback();
        http_response_code(409);
        echo json_encode(["status" => false, "message" => "Tidak ada ongkir yang perlu dibayar untuk pengajuan ini."]);
        exit;
    }

    $invoiceNumber = "ADP-" . $applicationId . "-" . date("YmdHis");
    $paymentMethod = "Transfer/QRIS";
    $update = $conn->prepare(
        "UPDATE pengajuan_adopsi
         SET status_pembayaran = 'Lunas', metode_bayar_ongkir = ?,
             metode_pembayaran_adopsi = ?, invoice_number = ?
         WHERE id = ?"
    );
    if (!$update) {
        throw new RuntimeException("Gagal menyiapkan konfirmasi pembayaran: " . $conn->error);
    }
    $update->bind_param("sssi", $paymentMethod, $requestedMethod, $invoiceNumber, $applicationId);
    if (!$update->execute()) {
        throw new RuntimeException("Gagal mengonfirmasi pembayaran: " . $update->error);
    }

    $title = "Pembayaran Ongkir Adopsi Berhasil";
    $message = "Pembayaran ongkir adopsi telah dikonfirmasi. Invoice: $invoiceNumber.";
    $status = "Lunas";
    $notification = $conn->prepare(
        "INSERT INTO notifikasi (user_id, judul, pesan, status_booking) VALUES (?, ?, ?, ?)"
    );
    if (!$notification) {
        throw new RuntimeException("Gagal menyiapkan notifikasi pembayaran: " . $conn->error);
    }
    $notification->bind_param("isss", $userId, $title, $message, $status);
    if (!$notification->execute()) {
        throw new RuntimeException("Gagal membuat notifikasi pembayaran: " . $notification->error);
    }

    $conn->commit();
    echo json_encode([
        "status" => true,
        "invoice_number" => $invoiceNumber,
        "metode_pembayaran" => $requestedMethod,
        "nominal" => $amount,
        "message" => "Pembayaran simulasi adopsi berhasil dikonfirmasi.",
    ], JSON_UNESCAPED_UNICODE);
} catch (Throwable $e) {
    $conn->rollback();
    http_response_code(500);
    echo json_encode(["status" => false, "message" => $e->getMessage()]);
}
