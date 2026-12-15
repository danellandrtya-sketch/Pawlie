<?php
require_once "koneksi.php";
require_once "ensure_app_data_columns.php";
header("Content-Type: application/json; charset=UTF-8");

$type = strtolower(trim((string)($_GET["type"] ?? "")));
$userId = intval($_GET["user_id"] ?? 0);

if ($type === "booking" || $type === "donasi") {
    try {
        ensureAppDataColumns($conn, $type === "booking" ? "booking_perawatan" : "donasi");
    } catch (Throwable $e) {
        http_response_code(500);
        echo json_encode(["status" => false, "message" => "Gagal menyiapkan data pembayaran: " . $e->getMessage()]);
        exit;
    }
} elseif ($type === "kunjungan") {
    try {
        ensureKunjunganShelterTable($conn);
        ensureAppDataColumns($conn, "kunjungan_shelter");
        ensureLegacyAdoptionSurveyRecords($conn);
    } catch (Throwable $e) {
        http_response_code(500);
        echo json_encode(["status" => false, "message" => "Gagal menyiapkan data kunjungan: " . $e->getMessage()]);
        exit;
    }
} elseif ($type === "adopsi") {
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
}

$queries = [
    "kunjungan" => "SELECT * FROM (
                      SELECT ks.id, NULL AS hewan_id, ks.jenis_kunjungan, ks.nama_hewan, ks.tanggal_kunjungan,
                             ks.sesi_jam, ks.jumlah_pengunjung, ks.nama_pengunjung,
                             ks.no_hp, ks.catatan, ks.status, ks.created_at, ks.user_id
                      FROM kunjungan_shelter ks
                      WHERE ks.jenis_kunjungan <> 'Survei Adopsi'
                      " . ($userId > 0 ? "AND ks.user_id = ?" : "") . "
                      UNION ALL
                      SELECT k.id, k.hewan_id, 'Survei Adopsi' AS jenis_kunjungan, h.nama AS nama_hewan,
                             DATE_FORMAT(k.tanggal_kunjungan, '%d %b %Y') AS tanggal_kunjungan,
                             k.sesi_jam, k.jumlah_pengunjung, k.nama_pengunjung,
                             k.no_whatsapp AS no_hp, k.catatan, k.status, k.created_at, k.user_id
                      FROM kunjungan k
                      INNER JOIN hewan h ON h.id = k.hewan_id
                      " . ($userId > 0 ? "WHERE k.user_id = ?" : "") . "
                    ) aktivitas
                    ORDER BY created_at DESC",
    "booking" => "SELECT b.id, b.nama_hewan, b.tanggal_perawatan, b.sesi_jam, b.catatan, b.metode_pembayaran, b.total_bayar, b.status, b.status_pembayaran, b.invoice_number, b.created_at, p.nama AS nama_paket
                  FROM booking_perawatan b
                  LEFT JOIN paket_perawatan p ON p.id = b.paket_id
                  " . ($userId > 0 ? "WHERE b.user_id = ?" : "") . "
                  ORDER BY b.created_at DESC",
    "donasi" => "SELECT d.id, d.nama_donatur, d.nominal, d.metode_pembayaran, d.pesan, d.status_pembayaran, d.invoice_number, d.created_at, k.judul AS nama_kampanye
                 FROM donasi d
                 LEFT JOIN kampanye_donasi k ON k.id = d.kampanye_id
                 " . ($userId > 0 ? "WHERE d.user_id = ?" : "") . "
                 ORDER BY d.created_at DESC",
    "adopsi" => "SELECT pa.id, pa.status, pa.catatan_admin, pa.metode_serah_terima, pa.tanggal_serah_terima, pa.sesi_serah_terima, pa.alasan_adopsi, pa.ongkir, pa.status_pembayaran, pa.metode_pembayaran_adopsi, pa.invoice_number, pa.nomor_sertifikat, pa.tanggal_selesai, pa.created_at,
                        h.nama AS nama_hewan
                 FROM pengajuan_adopsi pa
                 LEFT JOIN hewan h ON h.id = pa.hewan_id
                 " . ($userId > 0 ? "WHERE pa.user_id = ?" : "") . "
                 ORDER BY pa.created_at DESC",
];

if (!isset($queries[$type])) {
    http_response_code(400);
    echo json_encode(["status" => false, "message" => "Jenis aktivitas tidak valid"]);
    exit;
}

$query = $queries[$type];
if ($userId > 0) {
    $stmt = $conn->prepare($query);
    if (!$stmt) {
        http_response_code(500);
        echo json_encode(["status" => false, "message" => "Gagal menyiapkan query aktivitas: " . $conn->error]);
        exit;
    }
    if ($type === "kunjungan") {
        $stmt->bind_param("ii", $userId, $userId);
    } else {
        $stmt->bind_param("i", $userId);
    }
    $stmt->execute();
    $result = $stmt->get_result();
} else {
    $result = $conn->query($query);
}
if (!$result) {
    http_response_code(500);
    echo json_encode(["status" => false, "message" => "Gagal mengambil aktivitas: " . $conn->error]);
    exit;
}

$data = [];
while ($row = $result->fetch_assoc()) {
    $data[] = $row;
}

echo json_encode(["status" => true, "data" => $data], JSON_UNESCAPED_UNICODE);
