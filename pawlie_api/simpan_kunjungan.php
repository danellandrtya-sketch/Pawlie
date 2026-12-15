<?php
require_once "koneksi.php";
require_once "ensure_app_data_columns.php";
require_once "ensure_notifications_schema.php";
header("Content-Type: application/json; charset=UTF-8");

if (($_SERVER["REQUEST_METHOD"] ?? "GET") !== "POST") {
    header("Allow: POST, OPTIONS");
    http_response_code(405);
    echo json_encode(["status" => false, "message" => "Endpoint ini hanya menerima POST."]);
    exit;
}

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
$jumlah = intval($body["jumlah_pengunjung"] ?? 1);
$nama = trim((string)($body["nama_pengunjung"] ?? ""));
$hp = trim((string)($body["no_hp"] ?? ""));
$catatan = trim((string)($body["catatan"] ?? ""));
$userId = intval($body["user_id"] ?? 0);

if ($jenis !== "Kunjungan Shelter") {
    http_response_code(400);
    echo json_encode(["status" => false, "message" => "Jenis kunjungan tidak valid."]);
    exit;
}
$hewan = "Area Shelter Umum";
if ($tanggal === "" || $sesi === "") {
    http_response_code(400);
    echo json_encode(["status" => false, "message" => "Tanggal dan sesi kunjungan wajib diisi."]);
    exit;
}
$validSessions = [
    "09:00 - 10:30 WIB",
    "11:00 - 12:30 WIB",
    "13:30 - 15:00 WIB",
    "15:30 - 17:00 WIB",
];
if (!in_array($sesi, $validSessions, true)) {
    http_response_code(400);
    echo json_encode(["status" => false, "message" => "Sesi kunjungan tidak valid."]);
    exit;
}
$months = [
    "Jan" => "01", "Feb" => "02", "Mar" => "03", "Apr" => "04",
    "Mei" => "05", "Jun" => "06", "Jul" => "07", "Agu" => "08",
    "Sep" => "09", "Okt" => "10", "Nov" => "11", "Des" => "12",
];
if (!preg_match('/^(\d{1,2}) (Jan|Feb|Mar|Apr|Mei|Jun|Jul|Agu|Sep|Okt|Nov|Des) (\d{4})$/', $tanggal, $dateParts)) {
    http_response_code(400);
    echo json_encode(["status" => false, "message" => "Format tanggal kunjungan tidak valid."]);
    exit;
}
$dateCheck = sprintf("%04d-%s-%02d", (int)$dateParts[3], $months[$dateParts[2]], (int)$dateParts[1]);
$parsedVisitDate = DateTime::createFromFormat("!Y-m-d", $dateCheck);
if (!$parsedVisitDate || $parsedVisitDate->format("Y-m-d") !== $dateCheck) {
    http_response_code(400);
    echo json_encode(["status" => false, "message" => "Tanggal kunjungan tidak valid."]);
    exit;
}
if ($jumlah < 1 || $jumlah > 6) {
    http_response_code(400);
    echo json_encode(["status" => false, "message" => "Jumlah pengunjung harus antara 1 sampai 6 orang."]);
    exit;
}
if ($nama === "" || $hp === "") {
    http_response_code(400);
    echo json_encode([
        "status" => false,
        "message" => "Nama pengunjung dan nomor HP wajib diisi."
    ]);
    exit;
}
$namaLength = preg_match_all('/./us', $nama);
if ($namaLength === false || $namaLength > 100 || strlen($hp) > 20) {
    http_response_code(400);
    echo json_encode([
        "status" => false,
        "message" => "Nama pengunjung maksimal 100 karakter dan nomor HP maksimal 20 karakter."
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

try {
    $conn->begin_transaction();
    if ($userId > 0) {
        $userStmt = $conn->prepare("SELECT id FROM users WHERE id = ? LIMIT 1");
        if (!$userStmt) {
            throw new RuntimeException("Gagal memeriksa akun: " . $conn->error);
        }
        $userStmt->bind_param("i", $userId);
        if (!$userStmt->execute()) {
            throw new RuntimeException("Gagal memeriksa akun: " . $userStmt->error);
        }
        if ($userStmt->get_result()->num_rows === 0) {
            $conn->rollback();
            http_response_code(401);
            echo json_encode([
                "status" => false,
                "message" => "Akun tidak ditemukan. Silakan masuk kembali."
            ]);
            exit;
        }
    }

    $stmt = $conn->prepare($userId > 0
        ? "INSERT INTO kunjungan_shelter (user_id, jenis_kunjungan, nama_hewan, tanggal_kunjungan, sesi_jam, jumlah_pengunjung, nama_pengunjung, no_hp, catatan) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)"
        : "INSERT INTO kunjungan_shelter (jenis_kunjungan, nama_hewan, tanggal_kunjungan, sesi_jam, jumlah_pengunjung, nama_pengunjung, no_hp, catatan) VALUES (?, ?, ?, ?, ?, ?, ?, ?)");
    if (!$stmt) {
        throw new RuntimeException("Gagal menyiapkan jadwal kunjungan: " . $conn->error);
    }
    if ($userId > 0) {
        $stmt->bind_param("issssisss", $userId, $jenis, $hewan, $tanggal, $sesi, $jumlah, $nama, $hp, $catatan);
    } else {
        $stmt->bind_param("ssssisss", $jenis, $hewan, $tanggal, $sesi, $jumlah, $nama, $hp, $catatan);
    }

    if (!$stmt->execute()) {
        throw new RuntimeException("Gagal menyimpan kunjungan: " . $stmt->error);
    }

    $visitId = $conn->insert_id;

    $judul = "Jadwal Kunjungan Tercatat";
    $pesan = "Kunjungan untuk $hewan pada $tanggal pukul $sesi tercatat dan menunggu konfirmasi shelter.";
    $statusNotif = "Menunggu Konfirmasi";
    if ($userId > 0) {
        $notifStmt = $conn->prepare("INSERT INTO notifikasi (user_id, judul, pesan, status_booking) VALUES (?, ?, ?, ?)");
        if (!$notifStmt) {
            throw new RuntimeException("Gagal menyiapkan notifikasi jadwal: " . $conn->error);
        }
        $notifStmt->bind_param("isss", $userId, $judul, $pesan, $statusNotif);
    } else {
        $notifStmt = $conn->prepare("INSERT INTO notifikasi (judul, pesan, status_booking) VALUES (?, ?, ?)");
        if (!$notifStmt) {
            throw new RuntimeException("Gagal menyiapkan notifikasi jadwal: " . $conn->error);
        }
        $notifStmt->bind_param("sss", $judul, $pesan, $statusNotif);
    }
    if (!$notifStmt->execute()) {
        throw new RuntimeException("Gagal membuat notifikasi jadwal: " . $notifStmt->error);
    }
    if (!$conn->commit()) {
        throw new RuntimeException("Gagal mengesahkan transaksi jadwal kunjungan: " . $conn->error);
    }

    $response = [
        "status" => true,
        "id" => $visitId,
        "message" => "Jadwal kunjungan berhasil disimpan ke db_pawlie."
    ];
    echo json_encode($response, JSON_UNESCAPED_UNICODE);
} catch (Throwable $e) {
    $rollbackMessage = "";
    try {
        $conn->rollback();
    } catch (Throwable $rollbackError) {
        $rollbackMessage = " Gagal membatalkan transaksi: " . $rollbackError->getMessage();
    }
    http_response_code(500);
    echo json_encode([
        "status" => false,
        "message" => "Gagal menyimpan jadwal kunjungan: " . $e->getMessage() . $rollbackMessage
    ]);
}