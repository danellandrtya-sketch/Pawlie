<?php
$host = "localhost";
$user = "root";
$pass = "";
$db   = "db_pawlie";

$conn = new mysqli($host, $user, $pass, $db);
if ($conn->connect_error) {
    die("Koneksi database db_pawlie gagal: " . $conn->connect_error);
}
$conn->set_charset("utf8mb4");

function formatRupiah($angka) {
    return "Rp " . number_format((int)$angka, 0, ",", ".");
}

function getFotoUrl($foto) {
    if (empty($foto)) return "";
    if (str_starts_with($foto, "http://") || str_starts_with($foto, "https://")) {
        return $foto;
    }
    return "http://localhost/pawlie/pawlie_api/" . ltrim($foto, "/");
}