<?php
require_once "koneksi.php";

if (($_SERVER["REQUEST_METHOD"] ?? "GET") !== "POST") {
    header("Allow: POST, OPTIONS");
    http_response_code(405);
    echo json_encode(["status" => false, "message" => "Endpoint ini hanya menerima POST."]);
    exit;
}

$input = json_decode(file_get_contents("php://input"), true);
if (!is_array($input)) {
    http_response_code(400);
    echo json_encode(["status" => false, "message" => "Payload JSON tidak valid."]);
    exit;
}

$userId = intval($input["user_id"] ?? 0);
$applicationId = intval($input["application_id"] ?? 0);
$handoverMethod = trim((string)($input["metode_serah_terima"] ?? ""));
$deliveryAddress = trim((string)($input["alamat_pengantaran"] ?? ""));
$currentPassword = (string)($input["current_password"] ?? "");
$addressLength = preg_match_all('/./us', $deliveryAddress);
if ($userId <= 0 ||
    $applicationId <= 0 ||
    $currentPassword === "" ||
    !in_array($handoverMethod, ["Ambil di Shelter", "Diantar ke Rumah"], true) ||
    $addressLength === false ||
    $addressLength > 1000 ||
    ($handoverMethod === "Diantar ke Rumah" && $deliveryAddress === "")) {
    http_response_code(400);
    echo json_encode([
        "status" => false,
        "message" => "Pilih metode serah terima, isi alamat jika ingin diantar, dan konfirmasi dengan kata sandi saat ini.",
    ]);
    exit;
}
if ($handoverMethod === "Ambil di Shelter") {
    $deliveryAddress = "";
}

$responseCode = 500;
try {
    $conn->begin_transaction();
    $accountLookup = $conn->prepare("SELECT password FROM users WHERE id = ? LIMIT 1");
    if (!$accountLookup) {
        throw new RuntimeException("Gagal menyiapkan pemeriksaan akun.");
    }
    $accountLookup->bind_param("i", $userId);
    if (!$accountLookup->execute()) {
        throw new RuntimeException("Gagal memeriksa akun.");
    }
    $account = $accountLookup->get_result()->fetch_assoc();
    $storedPassword = (string)($account["password"] ?? "");
    if (!$account ||
        (!password_verify($currentPassword, $storedPassword) &&
            !hash_equals($storedPassword, $currentPassword))) {
        $responseCode = 401;
        throw new RuntimeException("Kata sandi saat ini tidak sesuai.");
    }

    $lookup = $conn->prepare(
        "SELECT status FROM pengajuan_adopsi
         WHERE id = ? AND user_id = ?
         LIMIT 1 FOR UPDATE"
    );
    if (!$lookup) {
        throw new RuntimeException("Gagal menyiapkan pemeriksaan pengajuan.");
    }
    $lookup->bind_param("ii", $applicationId, $userId);
    if (!$lookup->execute()) {
        throw new RuntimeException("Gagal memeriksa pengajuan.");
    }
    $application = $lookup->get_result()->fetch_assoc();
    if (!$application) {
        $responseCode = 404;
        throw new RuntimeException("Pengajuan tidak ditemukan.");
    }
    if ($application["status"] !== "Menunggu Tinjauan") {
        $responseCode = 409;
        throw new RuntimeException("Pilihan serah terima hanya dapat diubah sebelum pengajuan ditinjau.");
    }

    $update = $conn->prepare(
        "UPDATE pengajuan_adopsi
         SET metode_serah_terima = ?, alamat_pengantaran = ?
         WHERE id = ? AND user_id = ? AND status = 'Menunggu Tinjauan'"
    );
    if (!$update) {
        throw new RuntimeException("Gagal menyiapkan pembaruan pilihan serah terima.");
    }
    $update->bind_param(
        "ssii",
        $handoverMethod,
        $deliveryAddress,
        $applicationId,
        $userId
    );
    if (!$update->execute()) {
        throw new RuntimeException("Gagal menyimpan pilihan serah terima.");
    }
    if (!$conn->commit()) {
        throw new RuntimeException("Gagal mengesahkan perubahan pilihan serah terima.");
    }

    echo json_encode([
        "status" => true,
        "message" => "Pilihan serah terima berhasil diperbarui.",
    ], JSON_UNESCAPED_UNICODE);
} catch (Throwable $e) {
    $conn->rollback();
    http_response_code($responseCode);
    echo json_encode(["status" => false, "message" => $e->getMessage()], JSON_UNESCAPED_UNICODE);
}
