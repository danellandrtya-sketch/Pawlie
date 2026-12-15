<?php
require_once "koneksi.php";
require_once "ensure_app_data_columns.php";
require_once "ensure_notifications_schema.php";
header("Content-Type: application/json; charset=UTF-8");

try {
    ensureKunjunganShelterTable($conn);
    ensureAppDataColumns($conn, "kunjungan_shelter");
} catch (Throwable $e) {
    http_response_code(500);
    echo json_encode(["status" => false, "message" => $e->getMessage()]);
    exit;
}

$rawInput = file_get_contents("php://input");
$body = json_decode($rawInput, true);
if (!is_array($body)) {
    $body = $_POST;
}

$jenis = trim((string)($body["jenis_kunjungan"] ?? "Meet & Greet Hewan"));
$hewan = trim((string)($body["nama_hewan"] ?? "Area Shelter Umum"));
$tanggal = trim((string)($body["tanggal_kunjungan"] ?? ""));
$sesi = trim((string)($body["sesi_jam"] ?? ""));
$jumlah = max(1, intval($body["jumlah_pengunjung"] ?? 1));
$nama = trim((string)($body["nama_pengunjung"] ?? ""));
$hp = trim((string)($body["no_hp"] ?? ""));
$catatan = trim((string)($body["catatan"] ?? ""));
$userId = intval($body["user_id"] ?? 0);
$petId = intval($body["pet_id"] ?? 0);
$dateIso = trim((string)($body["tanggal_kunjungan_iso"] ?? ""));
$isAdoptionSurvey = $jenis === "Survei Adopsi";

if ($nama === "" || $hp === "") {
    http_response_code(400);
    echo json_encode([
        "status" => false,
        "message" => "Nama pengunjung dan nomor HP wajib diisi."
    ]);
    exit;
}
if ($isAdoptionSurvey && ($userId <= 0 || $petId <= 0 ||
    !preg_match('/^\d{4}-\d{2}-\d{2}$/', $dateIso))) {
    http_response_code(400);
    echo json_encode([
        "status" => false,
        "message" => "Survei adopsi harus terhubung ke akun, hewan, dan tanggal yang valid."
    ]);
    exit;
}

try {
    ensureNotificationsSchema($conn);
} catch (Throwable $e) {
    http_response_code(500);
    echo json_encode(["status" => false, "message" => $e->getMessage()]);
    exit;
}

$conn->begin_transaction();
$adoptionVisitId = null;
if ($isAdoptionSurvey) {
    $petStmt = $conn->prepare("SELECT id FROM hewan WHERE id = ? AND status = 'Tersedia' LIMIT 1 FOR UPDATE");
    if (!$petStmt) {
        $conn->rollback();
        http_response_code(500);
        echo json_encode(["status" => false, "message" => "Gagal memeriksa hewan: " . $conn->error]);
        exit;
    }
    $petStmt->bind_param("i", $petId);
    if (!$petStmt->execute() || $petStmt->get_result()->num_rows === 0) {
        $conn->rollback();
        http_response_code(409);
        echo json_encode(["status" => false, "message" => "Hewan tidak ditemukan atau sudah tidak tersedia untuk adopsi."]);
        exit;
    }
}

$stmt = $conn->prepare($userId > 0
    ? "INSERT INTO kunjungan_shelter (user_id, jenis_kunjungan, nama_hewan, tanggal_kunjungan, sesi_jam, jumlah_pengunjung, nama_pengunjung, no_hp, catatan) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)"
    : "INSERT INTO kunjungan_shelter (jenis_kunjungan, nama_hewan, tanggal_kunjungan, sesi_jam, jumlah_pengunjung, nama_pengunjung, no_hp, catatan) VALUES (?, ?, ?, ?, ?, ?, ?, ?)");
if (!$stmt) {
    $conn->rollback();
    http_response_code(500);
    echo json_encode(["status" => false, "message" => "Gagal menyiapkan jadwal kunjungan: " . $conn->error]);
    exit;
}
if ($userId > 0) {
    $stmt->bind_param("issssisss", $userId, $jenis, $hewan, $tanggal, $sesi, $jumlah, $nama, $hp, $catatan);
} else {
    $stmt->bind_param("ssssisss", $jenis, $hewan, $tanggal, $sesi, $jumlah, $nama, $hp, $catatan);
}

if ($stmt->execute()) {
    $visitId = $conn->insert_id;
    if ($isAdoptionSurvey) {
        $legacyVisit = $conn->prepare(
            "INSERT INTO kunjungan
                (user_id, hewan_id, nama_pengunjung, no_whatsapp, tanggal_kunjungan,
                 sesi_jam, jumlah_pengunjung, catatan, status)
             VALUES (?, ?, ?, ?, ?, ?, ?, ?, 'Menunggu Konfirmasi')"
        );
        if (!$legacyVisit) {
            $conn->rollback();
            http_response_code(500);
            echo json_encode(["status" => false, "message" => "Gagal menyiapkan survei adopsi: " . $conn->error]);
            exit;
        }
        $legacyVisit->bind_param(
            "iissssis",
            $userId,
            $petId,
            $nama,
            $hp,
            $dateIso,
            $sesi,
            $jumlah,
            $catatan
        );
        if (!$legacyVisit->execute()) {
            $conn->rollback();
            http_response_code(500);
            echo json_encode(["status" => false, "message" => "Gagal menyimpan survei adopsi: " . $legacyVisit->error]);
            exit;
        }
        $adoptionVisitId = $conn->insert_id;
        $linkStmt = $conn->prepare(
            "UPDATE kunjungan_shelter SET adoption_visit_id = ? WHERE id = ?"
        );
        if (!$linkStmt) {
            $conn->rollback();
            http_response_code(500);
            echo json_encode(["status" => false, "message" => "Gagal menautkan survei adopsi: " . $conn->error]);
            exit;
        }
        $linkStmt->bind_param("ii", $adoptionVisitId, $visitId);
        if (!$linkStmt->execute()) {
            $conn->rollback();
            http_response_code(500);
            echo json_encode(["status" => false, "message" => "Gagal menyimpan tautan survei adopsi: " . $linkStmt->error]);
            exit;
        }
    }

    $judul = "Jadwal Kunjungan Tercatat";
    $pesan = "Kunjungan untuk $hewan pada $tanggal pukul $sesi tercatat dan menunggu konfirmasi shelter.";
    $statusNotif = "Menunggu Konfirmasi";
    if ($userId > 0) {
        $notifStmt = $conn->prepare("INSERT INTO notifikasi (user_id, judul, pesan, status_booking) VALUES (?, ?, ?, ?)");
        $notifStmt->bind_param("isss", $userId, $judul, $pesan, $statusNotif);
    } else {
        $notifStmt = $conn->prepare("INSERT INTO notifikasi (judul, pesan, status_booking) VALUES (?, ?, ?)");
        $notifStmt->bind_param("sss", $judul, $pesan, $statusNotif);
    }
    if (!$notifStmt->execute()) {
        $conn->rollback();
        http_response_code(500);
        echo json_encode(["status" => false, "message" => "Gagal membuat notifikasi jadwal: " . $notifStmt->error]);
        exit;
    }
    $conn->commit();
    $response = [
        "status" => true,
        "id" => $visitId,
        "message" => "Jadwal kunjungan berhasil disimpan ke db_pawlie."
    ];
    if ($adoptionVisitId !== null) {
        $response["adoption_visit_id"] = $adoptionVisitId;
    }
    echo json_encode($response, JSON_UNESCAPED_UNICODE);
} else {
    $conn->rollback();
    http_response_code(500);
    echo json_encode([
        "status" => false,
        "message" => "Gagal menyimpan kunjungan: " . $stmt->error
    ]);
}