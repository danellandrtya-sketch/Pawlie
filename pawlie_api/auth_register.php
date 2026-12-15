<?php
require_once "koneksi.php";

$input = json_decode(file_get_contents("php://input"), true);
if (!is_array($input)) {
    http_response_code(400);
    echo json_encode(["status" => false, "message" => "Payload JSON tidak valid"]);
    exit;
}

$name = trim((string)($input["nama"] ?? ""));
$phone = trim((string)($input["no_hp"] ?? ""));
$email = strtolower(trim((string)($input["email"] ?? "")));
$password = (string)($input["password"] ?? "");

if ($name === "" || $phone === "" || !filter_var($email, FILTER_VALIDATE_EMAIL) || strlen($password) < 6) {
    http_response_code(400);
    echo json_encode(["status" => false, "message" => "Nama, nomor HP, email valid, dan kata sandi minimal 6 karakter wajib diisi"]);
    exit;
}

$check = $conn->prepare("SELECT id FROM users WHERE email = ? LIMIT 1");
$check->bind_param("s", $email);
if (!$check->execute()) {
    http_response_code(500);
    echo json_encode(["status" => false, "message" => "Gagal memeriksa email: " . $check->error]);
    exit;
}
if ($check->get_result()->num_rows > 0) {
    http_response_code(409);
    echo json_encode(["status" => false, "message" => "Email sudah terdaftar"]);
    exit;
}

$hashedPassword = password_hash($password, PASSWORD_DEFAULT);
$role = "user";
$insert = $conn->prepare("INSERT INTO users (nama_lengkap, no_whatsapp, email, password, role) VALUES (?, ?, ?, ?, ?)");
$insert->bind_param("sssss", $name, $phone, $email, $hashedPassword, $role);
if (!$insert->execute()) {
    http_response_code($insert->errno === 1062 ? 409 : 500);
    echo json_encode([
        "status" => false,
        "message" => $insert->errno === 1062 ? "Email sudah terdaftar" : "Gagal membuat akun: " . $insert->error,
    ]);
    exit;
}

echo json_encode([
    "status" => true,
    "message" => "Akun berhasil dibuat",
    "user" => [
        "id" => (int)$conn->insert_id,
        "nama" => $name,
        "email" => $email,
        "no_hp" => $phone,
        "role" => $role,
    ],
], JSON_UNESCAPED_UNICODE);
