<?php
require_once "koneksi.php";
require_once "ensure_app_data_columns.php";
require_once "ensure_notifications_schema.php";
require_once "private_adoption_storage.php";
header("Content-Type: application/json; charset=UTF-8");

if (($_SERVER["REQUEST_METHOD"] ?? "GET") !== "POST") {
    header("Allow: POST, OPTIONS");
    http_response_code(405);
    echo json_encode(["status" => false, "message" => "Endpoint ini hanya menerima POST."]);
    exit;
}

$input = $_POST;
if (!$input) {
    $decoded = json_decode(file_get_contents("php://input"), true);
    if (is_array($decoded)) {
        $input = $decoded;
    }
}

$userId = intval($input["user_id"] ?? 0);
$petId = intval($input["hewan_id"] ?? 0);
$visitId = intval($input["visit_id"] ?? 0);
$residence = trim((string)($input["status_tempat_tinggal"] ?? ""));
$experience = trim((string)($input["pengalaman_memelihara"] ?? ""));
$reason = trim((string)($input["alasan_adopsi"] ?? ""));
$handoverMethod = trim((string)($input["metode_serah_terima"] ?? ""));
$deliveryAddress = trim((string)($input["alamat_pengantaran"] ?? ""));
$householdConsent = filter_var($input["persetujuan_penghuni"] ?? false, FILTER_VALIDATE_BOOLEAN);
$requirementsAccepted = filter_var($input["persyaratan_disetujui"] ?? false, FILTER_VALIDATE_BOOLEAN);
$allowedResidences = [
    "Rumah sendiri",
    "Rumah keluarga",
    "Kontrak/kos dengan izin pemilik",
];
$experienceLength = preg_match_all('/./us', $experience);
$reasonLength = preg_match_all('/./us', $reason);
$deliveryAddressLength = preg_match_all('/./us', $deliveryAddress);
$allowedHandoverMethods = ["Ambil di Shelter", "Diantar ke Rumah"];

if ($userId <= 0 || $petId <= 0 ||
    !in_array($residence, $allowedResidences, true) ||
    !in_array($handoverMethod, $allowedHandoverMethods, true) ||
    $experience === "" || $experienceLength === false || $experienceLength > 1000 ||
    $reason === "" || $reasonLength === false || $reasonLength > 2000 ||
    $deliveryAddressLength === false || $deliveryAddressLength > 1000 ||
    ($handoverMethod === "Diantar ke Rumah" && $deliveryAddress === "") ||
    !$householdConsent || !$requirementsAccepted) {
    http_response_code(400);
    echo json_encode([
        "status" => false,
        "message" => "Lengkapi data tempat tinggal, pengalaman, alasan, persetujuan penghuni, komitmen, metode serah terima, dan alamat jika diantar."
    ]);
    exit;
}
if ($handoverMethod === "Ambil di Shelter") {
    $deliveryAddress = "";
}

$ktp = $_FILES["ktp_file"] ?? null;
if (!is_array($ktp) || ($ktp["error"] ?? UPLOAD_ERR_NO_FILE) !== UPLOAD_ERR_OK) {
    http_response_code(400);
    echo json_encode(["status" => false, "message" => "Unggah foto atau PDF KTP sebelum mengirim pengajuan."]);
    exit;
}
if ((int)($ktp["size"] ?? 0) <= 0 || (int)$ktp["size"] > 5 * 1024 * 1024) {
    http_response_code(400);
    echo json_encode(["status" => false, "message" => "Ukuran dokumen KTP maksimal 5 MB."]);
    exit;
}
$temporaryPath = (string)($ktp["tmp_name"] ?? "");
if ($temporaryPath === "" || !is_uploaded_file($temporaryPath)) {
    http_response_code(400);
    echo json_encode(["status" => false, "message" => "Berkas KTP tidak valid."]);
    exit;
}

$fileInfo = new finfo(FILEINFO_MIME_TYPE);
$mimeType = $fileInfo->file($temporaryPath);
$allowedMimeTypes = [
    "image/jpeg" => "jpg",
    "image/png" => "png",
    "application/pdf" => "pdf",
];
if (!is_string($mimeType) || !isset($allowedMimeTypes[$mimeType])) {
    http_response_code(400);
    echo json_encode(["status" => false, "message" => "Format KTP harus JPG, PNG, atau PDF."]);
    exit;
}

$documentToken = bin2hex(random_bytes(24)) . "." . $allowedMimeTypes[$mimeType];
$statusCode = 500;
$documentMoved = false;

try {
    ensureAppDataColumns($conn, "pengajuan_adopsi");
    ensureKunjunganShelterTable($conn);
    ensureAppDataColumns($conn, "kunjungan_shelter");
    ensureLegacyAdoptionSurveyRecords($conn);
    ensureNotificationsSchema($conn);
    $storageDirectory = getPrivateAdoptionStorageDirectory();

    $conn->begin_transaction();

    $userStmt = $conn->prepare("SELECT id FROM users WHERE id = ? LIMIT 1 FOR UPDATE");
    if (!$userStmt) {
        throw new RuntimeException("Gagal memeriksa akun pemohon: " . $conn->error);
    }
    $userStmt->bind_param("i", $userId);
    if (!$userStmt->execute()) {
        throw new RuntimeException("Gagal memeriksa akun pemohon: " . $userStmt->error);
    }
    $userResult = $userStmt->get_result();
    $userExists = $userResult && $userResult->num_rows > 0;
    if ($userResult) $userResult->free();
    if (!$userExists) {
        $statusCode = 401;
        throw new RuntimeException("Akun tidak ditemukan. Silakan masuk kembali.");
    }

    $petStmt = $conn->prepare(
        "SELECT id FROM hewan WHERE id = ? AND status = 'Tersedia' LIMIT 1 FOR UPDATE"
    );
    if (!$petStmt) {
        throw new RuntimeException("Gagal memeriksa hewan: " . $conn->error);
    }
    $petStmt->bind_param("i", $petId);
    if (!$petStmt->execute()) {
        throw new RuntimeException("Gagal memeriksa ketersediaan hewan: " . $petStmt->error);
    }
    $petResult = $petStmt->get_result();
    $petAvailable = $petResult && $petResult->num_rows > 0;
    if ($petResult) $petResult->free();
    if (!$petAvailable) {
        $statusCode = 409;
        throw new RuntimeException("Hewan ini sudah tidak tersedia untuk adopsi.");
    }

    if ($visitId > 0) {
        $visitStmt = $conn->prepare(
            "SELECT id FROM kunjungan
             WHERE id = ? AND user_id = ? AND hewan_id = ? AND status = 'Selesai Berkunjung'
             LIMIT 1 FOR UPDATE"
        );
        if (!$visitStmt) {
            throw new RuntimeException("Gagal memeriksa riwayat kunjungan: " . $conn->error);
        }
        $visitStmt->bind_param("iii", $visitId, $userId, $petId);
        if (!$visitStmt->execute()) {
            throw new RuntimeException("Gagal membaca riwayat kunjungan: " . $visitStmt->error);
        }
        $visitResult = $visitStmt->get_result();
        $validVisit = $visitResult && $visitResult->num_rows > 0;
        if ($visitResult) $visitResult->free();
        if (!$validVisit) {
            $statusCode = 409;
            throw new RuntimeException("Kunjungan fisik terkait belum selesai atau tidak cocok dengan hewan.");
        }
    }

    $activeApplicationStmt = $conn->prepare(
        "SELECT id FROM pengajuan_adopsi
         WHERE user_id = ? AND hewan_id = ?
           AND status IN ('Menunggu Tinjauan', 'Disetujui')
         LIMIT 1 FOR UPDATE"
    );
    if (!$activeApplicationStmt) {
        throw new RuntimeException("Gagal memeriksa pengajuan aktif: " . $conn->error);
    }
    $activeApplicationStmt->bind_param("ii", $userId, $petId);
    if (!$activeApplicationStmt->execute()) {
        throw new RuntimeException("Gagal memeriksa pengajuan aktif: " . $activeApplicationStmt->error);
    }
    $activeResult = $activeApplicationStmt->get_result();
    $hasActiveApplication = $activeResult && $activeResult->num_rows > 0;
    if ($activeResult) $activeResult->free();
    if ($hasActiveApplication) {
        $statusCode = 409;
        throw new RuntimeException("Kamu sudah memiliki pengajuan aktif untuk hewan ini.");
    }

    $destination = $storageDirectory . DIRECTORY_SEPARATOR . $documentToken;
    if (!move_uploaded_file($temporaryPath, $destination)) {
        throw new RuntimeException("Gagal menyimpan dokumen KTP secara privat.");
    }
    $documentMoved = true;

    if ($visitId > 0) {
        $insertStmt = $conn->prepare(
            "INSERT INTO pengajuan_adopsi
                (kunjungan_id, user_id, hewan_id, status_tempat_tinggal,
                 pengalaman_memelihara, alasan_adopsi, ktp_file_token, ktp_mime_type,
                 persetujuan_penghuni, metode_serah_terima, alamat_pengantaran,
                 status, status_pembayaran)
             VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, 'Menunggu Tinjauan', 'Belum Ditentukan')"
        );
        if (!$insertStmt) {
            throw new RuntimeException("Gagal menyiapkan pengajuan adopsi: " . $conn->error);
        }
        $insertStmt->bind_param(
            "iiisssssiss",
            $visitId,
            $userId,
            $petId,
            $residence,
            $experience,
            $reason,
            $documentToken,
            $mimeType,
            $householdConsent,
            $handoverMethod,
            $deliveryAddress
        );
    } else {
        $insertStmt = $conn->prepare(
            "INSERT INTO pengajuan_adopsi
                (kunjungan_id, user_id, hewan_id, status_tempat_tinggal,
                 pengalaman_memelihara, alasan_adopsi, ktp_file_token, ktp_mime_type,
                 persetujuan_penghuni, metode_serah_terima, alamat_pengantaran,
                 status, status_pembayaran)
             VALUES (NULL, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, 'Menunggu Tinjauan', 'Belum Ditentukan')"
        );
        if (!$insertStmt) {
            throw new RuntimeException("Gagal menyiapkan pengajuan adopsi: " . $conn->error);
        }
        $insertStmt->bind_param(
            "iisssssiss",
            $userId,
            $petId,
            $residence,
            $experience,
            $reason,
            $documentToken,
            $mimeType,
            $householdConsent,
            $handoverMethod,
            $deliveryAddress
        );
    }

    if (!$insertStmt->execute()) {
        throw new RuntimeException("Gagal menyimpan pengajuan adopsi: " . $insertStmt->error);
    }
    $applicationId = (int)$conn->insert_id;

    $title = "Pengajuan Adopsi Diterima";
    $message = "Pengajuan adopsi online telah diterima dan menunggu tinjauan shelter.";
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
    if (!$conn->commit()) {
        throw new RuntimeException("Gagal mengesahkan pengajuan adopsi: " . $conn->error);
    }

    echo json_encode([
        "status" => true,
        "id" => $applicationId,
        "message" => "Pengajuan adopsi online berhasil dikirim dan menunggu tinjauan shelter.",
    ], JSON_UNESCAPED_UNICODE);
} catch (Throwable $e) {
    $conn->rollback();
    if ($documentMoved && isset($destination) && is_file($destination)) {
        if (!unlink($destination)) {
            error_log("Gagal menghapus dokumen KTP dari pengajuan yang gagal: " . $destination);
        }
    }
    http_response_code($statusCode);
    echo json_encode(["status" => false, "message" => $e->getMessage()], JSON_UNESCAPED_UNICODE);
}
