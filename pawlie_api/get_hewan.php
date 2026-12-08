<?php
require_once "koneksi.php";

$sql = "SELECT id, nama, kategori, ras, usia, jenis_kelamin, sudah_vaksin, sudah_steril, deskripsi, foto, status, created_at FROM hewan ORDER BY id DESC";
$result = $conn->query($sql);

if (!$result) {
http_response_code(500);
echo json_encode([
    "status" => false,
    "message" => "Query gagal: " . $conn->error
]);
exit;
}

$data = [];
$scheme = (!empty($_SERVER["HTTPS"]) && $_SERVER["HTTPS"] !== "off") ? "https" : "http";
$host = $_SERVER["HTTP_HOST"] ?? "localhost";
$apiBaseUrl = $scheme . "://" . $host . "/pawlie/pawlie_api";
while ($row = $result->fetch_assoc()) {
$rawFoto = trim((string)($row["foto"] ?? ""));
$fotoUrl = "";
if ($rawFoto !== "") {
    if (str_starts_with($rawFoto, "http://") || str_starts_with($rawFoto, "https://")) {
        $photoHostPattern = '#^https?://(localhost|127\.0\.0\.1)(:\d+)?/#i';
        $fotoUrl = preg_replace($photoHostPattern, $scheme . "://" . $host . "/", $rawFoto);
        if ($fotoUrl === null) {
            http_response_code(500);
            echo json_encode(["status" => false, "message" => "URL foto tidak valid."]);
            exit;
        }
    } else {
        $fotoUrl = $apiBaseUrl . "/" . ltrim($rawFoto, "/");
    }
}

$data[] = [
    "id" => (string)$row["id"],
    "nama" => (string)($row["nama"] ?? ""),
    "kategori" => (string)($row["kategori"] ?? "Anjing"),
    "ras" => (string)($row["ras"] ?? ""),
    "usia" => (string)($row["usia"] ?? ""),
    "jenis_kelamin" => (string)($row["jenis_kelamin"] ?? "Jantan"),
    "sudah_vaksin" => !empty($row["sudah_vaksin"]),
    "sudah_steril" => !empty($row["sudah_steril"]),
    "deskripsi" => (string)($row["deskripsi"] ?? ""),
    "foto" => $fotoUrl,
    "status" => (string)($row["status"] ?? "Tersedia"),
    "created_at" => (string)($row["created_at"] ?? ""),
];
}

echo json_encode([
"status" => true,
"data" => $data
]);