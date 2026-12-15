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
$name = trim((string)($input["nama"] ?? ""));
$currentPassword = (string)($input["current_password"] ?? "");
$nameLength = preg_match_all('/./us', $name);
if ($userId <= 0 ||
    $name === "" ||
    $nameLength === false ||
    $nameLength > 100 ||
    $currentPassword === "") {
    http_response_code(400);
    echo json_encode([
        "status" => false,
        "message" => "Nama baru dan kata sandi saat ini wajib diisi; nama maksimal 100 karakter.",
    ]);
    exit;
}

$lookup = $conn->prepare("SELECT password FROM users WHERE id = ? LIMIT 1");
if (!$lookup) {
    http_response_code(500);
    echo json_encode(["status" => false, "message" => "Gagal menyiapkan pemeriksaan akun."]);
    exit;
}
$lookup->bind_param("i", $userId);
if (!$lookup->execute()) {
    http_response_code(500);
    echo json_encode(["status" => false, "message" => "Gagal memeriksa akun."]);
    exit;
}

$account = $lookup->get_result()->fetch_assoc();
if (!$account) {
    http_response_code(404);
    echo json_encode(["status" => false, "message" => "Akun tidak ditemukan."]);
    exit;
}

$storedPassword = (string)$account["password"];
$legacyPassword = hash_equals($storedPassword, $currentPassword);
if (!$legacyPassword && !password_verify($currentPassword, $storedPassword)) {
    http_response_code(401);
    echo json_encode(["status" => false, "message" => "Kata sandi saat ini tidak sesuai."]);
    exit;
}

if ($legacyPassword) {
    $newPasswordHash = password_hash($currentPassword, PASSWORD_DEFAULT);
    $update = $conn->prepare("UPDATE users SET nama_lengkap = ?, password = ? WHERE id = ?");
    if ($update) {
        $update->bind_param("ssi", $name, $newPasswordHash, $userId);
    }
} else {
    $update = $conn->prepare("UPDATE users SET nama_lengkap = ? WHERE id = ?");
    if ($update) {
        $update->bind_param("si", $name, $userId);
    }
}

if (!$update || !$update->execute()) {
    http_response_code(500);
    echo json_encode(["status" => false, "message" => "Gagal menyimpan nama akun."]);
    exit;
}

echo json_encode([
    "status" => true,
    "message" => "Nama akun berhasil diperbarui.",
    "nama" => $name,
], JSON_UNESCAPED_UNICODE);
