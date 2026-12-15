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
$visitId = intval($input["visit_id"] ?? 0);
$petId = intval($input["hewan_id"] ?? 0);
$residence = trim((string)($input["status_tempat_tinggal"] ?? ""));
$experience = trim((string)($input["pengalaman_memelihara"] ?? ""));
$reason = trim((string)($input["alasan_adopsi"] ?? ""));
$requirementsAccepted = ($input["persyaratan_disetujui"] ?? false) === true;

if ($userId <= 0 || $visitId <= 0 || $petId <= 0 ||
    $residence === "" || $experience === "" || $reason === "" ||
    !$requirementsAccepted) {
    http_response_code(400);
    echo json_encode(["status" => false, "message" => "Lengkapi profil, alasan, dan persetujuan persyaratan adopsi."]);
    exit;
}

try {
    ensureAppDataColumns($conn, "pengajuan_adopsi");
    ensureKunjunganShelterTable($conn);
    ensureAppDataColumns($conn, "kunjungan_shelter");
    ensureLegacyAdoptionSurveyRecords($conn);
    ensureNotificationsSchema($conn);
    $conn->begin_transaction();

    $visitStmt = $conn->prepare(
        "SELECT k.id, k.status, k.hewan_id, h.status AS status_hewan
         FROM kunjungan k
         INNER JOIN hewan h ON h.id = k.hewan_id
         WHERE k.id = ? AND k.user_id = ?
         FOR UPDATE"
    );
    if (!$visitStmt) {
        throw new RuntimeException("Gagal menyiapkan validasi survei: " . $conn->error);
    }
    $visitStmt->bind_param("ii", $visitId, $userId);
    if (!$visitStmt->execute()) {
        throw new RuntimeException("Gagal memeriksa survei adopsi: " . $visitStmt->error);
    }
    $visit = $visitStmt->get_result()->fetch_assoc();
    if (!$visit || (int)$visit["hewan_id"] !== $petId ||
        $visit["status"] !== "Selesai Berkunjung" ||
        $visit["status_hewan"] !== "Tersedia") {
        $conn->rollback();
        http_response_code(409);
        echo json_encode(["status" => false, "message" => "Survei untuk hewan ini harus selesai dan hewan harus masih tersedia sebelum mengajukan adopsi."]);
        exit;
    }

    $existingStmt = $conn->prepare("SELECT id FROM pengajuan_adopsi WHERE kunjungan_id = ? LIMIT 1");
    $existingStmt->bind_param("i", $visitId);
    if (!$existingStmt->execute()) {
        throw new RuntimeException("Gagal memeriksa pengajuan sebelumnya: " . $existingStmt->error);
    }
    if ($existingStmt->get_result()->num_rows > 0) {
        $conn->rollback();
        http_response_code(409);
        echo json_encode(["status" => false, "message" => "Survei ini sudah memiliki pengajuan adopsi."]);
        exit;
    }

    $activeApplicationStmt = $conn->prepare(
        "SELECT id FROM pengajuan_adopsi
         WHERE user_id = ? AND hewan_id = ?
           AND status IN ('Menunggu Tinjauan', 'Disetujui')
         LIMIT 1"
    );
    if (!$activeApplicationStmt) {
        throw new RuntimeException("Gagal memeriksa pengajuan aktif: " . $conn->error);
    }
    $activeApplicationStmt->bind_param("ii", $userId, $petId);
    if (!$activeApplicationStmt->execute()) {
        throw new RuntimeException("Gagal memeriksa pengajuan aktif: " . $activeApplicationStmt->error);
    }
    if ($activeApplicationStmt->get_result()->num_rows > 0) {
        $conn->rollback();
        http_response_code(409);
        echo json_encode(["status" => false, "message" => "Kamu sudah memiliki pengajuan aktif untuk hewan ini."]);
        exit;
    }

    $insertStmt = $conn->prepare(
        "INSERT INTO pengajuan_adopsi
            (kunjungan_id, user_id, hewan_id, status_tempat_tinggal,
             pengalaman_memelihara, alasan_adopsi, status, status_pembayaran)
         VALUES (?, ?, ?, ?, ?, ?, 'Menunggu Tinjauan', 'Belum Ditentukan')"
    );
    if (!$insertStmt) {
        throw new RuntimeException("Gagal menyiapkan pengajuan adopsi: " . $conn->error);
    }
    $insertStmt->bind_param("iiisss", $visitId, $userId, $petId, $residence, $experience, $reason);
    if (!$insertStmt->execute()) {
        throw new RuntimeException("Gagal menyimpan pengajuan adopsi: " . $insertStmt->error);
    }
    $applicationId = (int)$conn->insert_id;

    $title = "Pengajuan Adopsi Diterima";
    $message = "Pengajuan adopsi telah diterima dan menunggu tinjauan shelter.";
    $status = "Menunggu Tinjauan";
    $notification = $conn->prepare(
        "INSERT INTO notifikasi (user_id, judul, pesan, status_booking) VALUES (?, ?, ?, ?)"
    );
    if (!$notification) {
        throw new RuntimeException("Gagal menyiapkan notifikasi: " . $conn->error);
    }
    $notification->bind_param("isss", $userId, $title, $message, $status);
    if (!$notification->execute()) {
        throw new RuntimeException("Gagal membuat notifikasi: " . $notification->error);
    }

    $conn->commit();
    echo json_encode([
        "status" => true,
        "id" => $applicationId,
        "message" => "Pengajuan adopsi berhasil dikirim dan menunggu tinjauan shelter.",
    ], JSON_UNESCAPED_UNICODE);
} catch (Throwable $e) {
    $conn->rollback();
    http_response_code(500);
    echo json_encode(["status" => false, "message" => $e->getMessage()]);
}
