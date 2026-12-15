<?php
if (session_status() === PHP_SESSION_NONE) {
    session_start();
}

$adminUsername = getenv("PAWLIE_ADMIN_USERNAME");
$adminPasswordHash = getenv("PAWLIE_ADMIN_PASSWORD_HASH");
define("ADMIN_USERNAME", is_string($adminUsername) ? $adminUsername : "");
define("ADMIN_PASSWORD_HASH", is_string($adminPasswordHash) ? $adminPasswordHash : "");

$host = "localhost";
$user = "root";
$pass = "";
$db   = "db_pawlie";

$conn = new mysqli($host, $user, $pass, $db);
if ($conn->connect_error) {
    die("Koneksi database db_pawlie gagal: " . $conn->connect_error);
}
$conn->set_charset("utf8mb4");

function isAdminLoggedIn(): bool {
    return !empty($_SESSION["pawlie_admin_logged_in"]) && $_SESSION["pawlie_admin_logged_in"] === true;
}

function requireAdminLogin(): void {
    if (!isAdminLoggedIn()) {
        header("Location: login.php");
        exit;
    }
}

function formatRupiah($angka) {
    return "Rp " . number_format((int)$angka, 0, ",", ".");
}

function getFotoUrl($foto) {
    if (empty($foto)) return "";
    if (str_starts_with($foto, "http://") || str_starts_with($foto, "https://")) {
        return $foto;
    }
    $parts = preg_split('/[|,]/', (string)$foto);
    foreach ($parts as $p) {
        $clean = trim($p);
        if ($clean !== "") {
            return "http://localhost/pawlie/pawlie_api/" . ltrim($clean, "/");
        }
    }
    return "";
}