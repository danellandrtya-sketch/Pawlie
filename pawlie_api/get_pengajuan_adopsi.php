<?php
require_once "koneksi.php";
require_once "ensure_app_data_columns.php";
header("Content-Type: application/json; charset=UTF-8");

$userId = intval($_GET["user_id"] ?? 0);
if ($userId <= 0) {
    http_response_code(400);
    echo json_encode(["status" => false, "message" => "Akun pengguna tidak valid."]);
    exit;
}

try {
    ensureAppDataColumns($conn, "pengajuan_adopsi");
    ensureKunjunganShelterTable($conn);
    ensureAppDataColumns($conn, "kunjungan_shelter");
    ensureLegacyAdoptionSurveyRecords($conn);
} catch (Throwable $e) {
    http_response_code(500);
    echo json_encode(["status" => false, "message" => "Gagal menyiapkan data adopsi: " . $e->getMessage()]);
    exit;
}

$surveyStmt = $conn->prepare(
    "SELECT k.id AS visit_id, k.hewan_id, k.tanggal_kunjungan, k.sesi_jam, k.status AS status_survei,
            h.nama AS nama_hewan, h.kategori, h.status AS status_hewan,
            NOT EXISTS (
                SELECT 1 FROM pengajuan_adopsi pa WHERE pa.kunjungan_id = k.id
            ) AS belum_ada_pengajuan
     FROM kunjungan k
     INNER JOIN hewan h ON h.id = k.hewan_id
     WHERE k.user_id = ?
     ORDER BY k.created_at DESC, k.id DESC"
);
if (!$surveyStmt) {
    http_response_code(500);
    echo json_encode(["status" => false, "message" => "Gagal menyiapkan riwayat survei: " . $conn->error]);
    exit;
}
$surveyStmt->bind_param("i", $userId);
if (!$surveyStmt->execute()) {
    http_response_code(500);
    echo json_encode(["status" => false, "message" => "Gagal mengambil riwayat survei: " . $surveyStmt->error]);
    exit;
}
$surveys = [];
$surveyResult = $surveyStmt->get_result();
while ($row = $surveyResult->fetch_assoc()) {
    $row["dapat_mengajukan"] = (bool)$row["belum_ada_pengajuan"] &&
        $row["status_survei"] === "Selesai Berkunjung" &&
        $row["status_hewan"] === "Tersedia";
    $row["sudah_ada_pengajuan"] = !(bool)$row["belum_ada_pengajuan"];
    unset($row["belum_ada_pengajuan"]);
    $surveys[] = $row;
}

$applicationStmt = $conn->prepare(
    "SELECT pa.id, pa.kunjungan_id AS visit_id, pa.hewan_id, pa.status_tempat_tinggal,
            pa.pengalaman_memelihara, pa.alasan_adopsi, pa.status, pa.catatan_admin,
            pa.metode_serah_terima, pa.tanggal_serah_terima, pa.sesi_serah_terima,
            pa.alamat_pengantaran, pa.ongkir, pa.metode_bayar_ongkir,
            pa.status_pembayaran, pa.metode_pembayaran_adopsi,
            pa.invoice_number, pa.nomor_sertifikat,
            pa.tanggal_selesai, pa.created_at, h.nama AS nama_hewan,
            u.nama_lengkap AS nama_pemilik
     FROM pengajuan_adopsi pa
     INNER JOIN hewan h ON h.id = pa.hewan_id
     INNER JOIN users u ON u.id = pa.user_id
     WHERE pa.user_id = ?
     ORDER BY pa.created_at DESC, pa.id DESC"
);
if (!$applicationStmt) {
    http_response_code(500);
    echo json_encode(["status" => false, "message" => "Gagal menyiapkan pengajuan adopsi: " . $conn->error]);
    exit;
}
$applicationStmt->bind_param("i", $userId);
if (!$applicationStmt->execute()) {
    http_response_code(500);
    echo json_encode(["status" => false, "message" => "Gagal mengambil pengajuan adopsi: " . $applicationStmt->error]);
    exit;
}
$applications = [];
$applicationResult = $applicationStmt->get_result();
while ($row = $applicationResult->fetch_assoc()) {
    $applications[] = $row;
}

echo json_encode([
    "status" => true,
    "surveys" => $surveys,
    "applications" => $applications,
], JSON_UNESCAPED_UNICODE);
