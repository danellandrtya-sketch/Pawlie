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
    ensureAppDataColumns($conn, "booking_perawatan");
    ensureNotificationsSchema($conn);
} catch (Throwable $e) {
    http_response_code(500);
    echo json_encode(["status" => false, "message" => "Gagal menyiapkan pembayaran booking: " . $e->getMessage()]);
    exit;
}

if (($input["action"] ?? "") === "confirm_payment") {
    $bookingId = intval($input["booking_id"] ?? 0);
    if ($bookingId <= 0) {
        http_response_code(400);
        echo json_encode(["status" => false, "message" => "ID booking tidak valid"]);
        exit;
    }

    $conn->begin_transaction();
    try {
        $find = $conn->prepare("SELECT status_pembayaran, invoice_number, user_id FROM booking_perawatan WHERE id = ? FOR UPDATE");
        $find->bind_param("i", $bookingId);
        if (!$find->execute()) throw new Exception($find->error);
        $booking = $find->get_result()->fetch_assoc();
        if (!$booking) throw new Exception("Booking tidak ditemukan");

        $invoiceNumber = trim((string)($booking["invoice_number"] ?? ""));
        if ($booking["status_pembayaran"] !== "Lunas") {
            $invoiceNumber = "INV-PWL-" . date("Ymd") . "-" . str_pad((string)$bookingId, 5, "0", STR_PAD_LEFT);

            $stmt = $conn->prepare("UPDATE booking_perawatan
                SET status = 'Menunggu Konfirmasi',
                    status_pembayaran = 'Lunas',
                    invoice_number = ?
                WHERE id = ?");
            $stmt->bind_param("si", $invoiceNumber, $bookingId);

            if (!$stmt->execute()) throw new Exception($stmt->error);

            $judul = "Pembayaran Perawatan Berhasil";
            $pesan = "Pembayaran $invoiceNumber berhasil. Jadwal booking menunggu konfirmasi shelter.";
            $status = "Lunas";
            $notificationUserId = $booking["user_id"];
            if ($notificationUserId === null) {
                $notifStmt = $conn->prepare("INSERT INTO notifikasi (booking_id, judul, pesan, status_booking) VALUES (?, ?, ?, ?)");
                $notifStmt->bind_param("isss", $bookingId, $judul, $pesan, $status);
            } else {
                $notifStmt = $conn->prepare("INSERT INTO notifikasi (user_id, booking_id, judul, pesan, status_booking) VALUES (?, ?, ?, ?, ?)");
                $notifStmt->bind_param("iisss", $notificationUserId, $bookingId, $judul, $pesan, $status);
            }
            if (!$notifStmt->execute()) throw new Exception($notifStmt->error);
        }

        $conn->commit();
    } catch (Exception $e) {
        $conn->rollback();
        http_response_code(500);
        echo json_encode(["status" => false, "message" => "Gagal mengonfirmasi pembayaran: " . $e->getMessage()]);
        exit;
    }

    echo json_encode([
        "status" => true,
        "message" => "Pembayaran berhasil dikonfirmasi",
        "invoice_number" => $invoiceNumber
    ]);
    exit;
}

$paketId = intval($input["paket_id"] ?? 0);
$namaHewan = trim((string)($input["nama_hewan"] ?? ""));
$tanggalPerawatan = trim((string)($input["tanggal_perawatan"] ?? ""));
$sesiJam = trim((string)($input["sesi_jam"] ?? ""));
$catatan = trim((string)($input["catatan"] ?? ""));
$metodePembayaran = trim((string)($input["metode_pembayaran"] ?? "QRIS"));
$totalBayar = intval($input["total_bayar"] ?? 0);
$userId = intval($input["user_id"] ?? 0);

if ($paketId <= 0 || $namaHewan === "" || $tanggalPerawatan === "") {
    http_response_code(400);
    echo json_encode(["status" => false, "message" => "Paket, nama hewan, dan tanggal perawatan wajib diisi"]);
    exit;
}

$stmt = $conn->prepare($userId > 0
    ? "INSERT INTO booking_perawatan (user_id, paket_id, nama_hewan, tanggal_perawatan, sesi_jam, catatan, metode_pembayaran, total_bayar, status, status_pembayaran) VALUES (?, ?, ?, ?, ?, ?, ?, ?, 'Menunggu Pembayaran', 'Menunggu Pembayaran')"
    : "INSERT INTO booking_perawatan (paket_id, nama_hewan, tanggal_perawatan, sesi_jam, catatan, metode_pembayaran, total_bayar, status, status_pembayaran) VALUES (?, ?, ?, ?, ?, ?, ?, 'Menunggu Pembayaran', 'Menunggu Pembayaran')");
if ($userId > 0) {
    $stmt->bind_param("iisssssi", $userId, $paketId, $namaHewan, $tanggalPerawatan, $sesiJam, $catatan, $metodePembayaran, $totalBayar);
} else {
    $stmt->bind_param("isssssi", $paketId, $namaHewan, $tanggalPerawatan, $sesiJam, $catatan, $metodePembayaran, $totalBayar);
}

if ($stmt->execute()) {
    $bookingId = $conn->insert_id;
    $judul = "Booking Perawatan Menunggu Pembayaran";
    $pesanNotif = "Jadwal perawatan $namaHewan pada $tanggalPerawatan pukul $sesiJam tercatat dan menunggu pembayaran.";
    $statusNotif = "Menunggu Pembayaran";
    if ($userId > 0) {
        $notifStmt = $conn->prepare("INSERT INTO notifikasi (user_id, booking_id, judul, pesan, status_booking) VALUES (?, ?, ?, ?, ?)");
        $notifStmt->bind_param("iisss", $userId, $bookingId, $judul, $pesanNotif, $statusNotif);
    } else {
        $notifStmt = $conn->prepare("INSERT INTO notifikasi (booking_id, judul, pesan, status_booking) VALUES (?, ?, ?, ?)");
        $notifStmt->bind_param("isss", $bookingId, $judul, $pesanNotif, $statusNotif);
    }
    if (!$notifStmt->execute()) {
        http_response_code(500);
        echo json_encode(["status" => false, "message" => "Booking tersimpan, tetapi notifikasi gagal dibuat: " . $notifStmt->error]);
        exit;
    }
    echo json_encode([
        "status" => true,
        "message" => "Booking perawatan berhasil disimpan",
        "id" => $bookingId
    ]);
} else {
    http_response_code(500);
    echo json_encode(["status" => false, "message" => "Gagal menyimpan booking: " . $stmt->error]);
}