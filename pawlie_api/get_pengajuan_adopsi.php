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
} catch (Throwable $e) {
    http_response_code(500);
    echo json_encode(["status" => false, "message" => "Gagal menyiapkan data adopsi: " . $e->getMessage()]);
    exit;
}

$petStmt = $conn->prepare(
    "SELECT h.id, h.nama, h.kategori, h.status,
            EXISTS (
                SELECT 1 FROM pengajuan_adopsi pa
                WHERE pa.user_id = ? AND pa.hewan_id = h.id
                  AND pa.status IN ('Menunggu Tinjauan', 'Disetujui')
            ) AS sudah_ada_pengajuan
     FROM hewan h
     WHERE h.status = 'Tersedia'
     ORDER BY h.nama, h.id"
);
if (!$petStmt) {
    http_response_code(500);
    echo json_encode(["status" => false, "message" => "Gagal menyiapkan daftar hewan: " . $conn->error]);
    exit;
}
$petStmt->bind_param("i", $userId);
if (!$petStmt->execute()) {
    http_response_code(500);
    echo json_encode(["status" => false, "message" => "Gagal mengambil daftar hewan: " . $petStmt->error]);
    exit;
}
$pets = [];
$petResult = $petStmt->get_result();
while ($row = $petResult->fetch_assoc()) {
    $row["sudah_ada_pengajuan"] = (bool)$row["sudah_ada_pengajuan"];
    $pets[] = $row;
}

$applicationStmt = $conn->prepare(
    "SELECT pa.id, pa.kunjungan_id AS visit_id, pa.hewan_id, pa.status_tempat_tinggal,
            pa.pengalaman_memelihara, pa.alasan_adopsi, pa.status, pa.catatan_admin,
            pa.persetujuan_penghuni,
            pa.metode_serah_terima, pa.tanggal_serah_terima, pa.sesi_serah_terima,
            pa.alamat_pengantaran, pa.ongkir, pa.metode_bayar_ongkir,
            pa.status_pembayaran, pa.metode_pembayaran_adopsi,
            pa.invoice_number, pa.nomor_sertifikat,
            pa.tanggal_selesai, pa.created_at,
            (pa.ktp_file_token IS NOT NULL AND pa.ktp_file_token <> '') AS has_ktp,
            h.nama AS nama_hewan,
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
    "pets" => $pets,
    "applications" => $applications,
], JSON_UNESCAPED_UNICODE);
