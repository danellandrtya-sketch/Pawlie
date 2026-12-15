<?php
require_once "koneksi.php";

$input = json_decode(file_get_contents("php://input"), true);
if (!is_array($input)) {
    http_response_code(400);
    echo json_encode(["status" => false, "message" => "Payload JSON tidak valid"]);
    exit;
}

$email = strtolower(trim((string)($input["email"] ?? "")));
$password = (string)($input["password"] ?? "");
if (!filter_var($email, FILTER_VALIDATE_EMAIL) || $password === "") {
    http_response_code(400);
    echo json_encode(["status" => false, "message" => "Email dan kata sandi wajib diisi"]);
    exit;
}

$stmt = $conn->prepare("SELECT id, nama_lengkap, no_whatsapp, email, password, role FROM users WHERE email = ? LIMIT 1");
$stmt->bind_param("s", $email);
if (!$stmt->execute()) {
    http_response_code(500);
    echo json_encode(["status" => false, "message" => "Gagal memeriksa akun: " . $stmt->error]);
    exit;
}

$user = $stmt->get_result()->fetch_assoc();
$storedPassword = (string)($user["password"] ?? "");
$passwordMatches = $user &&
    (password_verify($password, $storedPassword) || hash_equals($storedPassword, $password));

if (!$passwordMatches) {
    http_response_code(401);
    echo json_encode(["status" => false, "message" => "Email atau kata sandi tidak sesuai"]);
    exit;
}

if (hash_equals($storedPassword, $password)) {
    $hashedPassword = password_hash($password, PASSWORD_DEFAULT);
    $update = $conn->prepare("UPDATE users SET password = ? WHERE id = ?");
    $update->bind_param("si", $hashedPassword, $user["id"]);
    if (!$update->execute()) {
        http_response_code(500);
        echo json_encode(["status" => false, "message" => "Gagal mengamankan kata sandi akun"]);
        exit;
    }
}

echo json_encode([
    "status" => true,
    "message" => "Login berhasil",
    "user" => [
        "id" => (int)$user["id"],
        "nama" => (string)$user["nama_lengkap"],
        "email" => (string)$user["email"],
        "no_hp" => (string)$user["no_whatsapp"],
        "role" => (string)($user["role"] ?? "user"),
    ],
], JSON_UNESCAPED_UNICODE);
