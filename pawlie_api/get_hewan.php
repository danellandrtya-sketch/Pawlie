<?php
require_once "koneksi.php";
header("Content-Type: application/json; charset=UTF-8");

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

function buildFotoUrl($raw) {
    $host = $_SERVER["HTTP_HOST"] ?? "localhost";
    $scheme = (!empty($_SERVER["HTTPS"]) && $_SERVER["HTTPS"] !== "off") ? "https" : "http";
    $clean = trim((string)$raw);
    if ($clean === "") return "";
    if (str_starts_with($clean, "http://") || str_starts_with($clean, "https://")) {
        return preg_replace(
            "#^https?://(localhost|127\.0\.0\.1|10\.0\.2\.2)(:\d+)?#i",
            $scheme . "://" . $host,
            $clean
        );
    }

    $clean = ltrim($clean, "/");
    $clean = preg_replace("#^(pawlie/)?pawlie_api/#i", "", $clean);
    $apiPath = rtrim(dirname($_SERVER["SCRIPT_NAME"] ?? "/pawlie/pawlie_api/get_hewan.php"), "/");
    return $scheme . "://" . $host . $apiPath . "/" . $clean;
}

$data = [];
while ($row = $result->fetch_assoc()) {
    $rawFoto = trim((string)($row["foto"] ?? ""));
    $parts = preg_split("/[|,]/", $rawFoto);
    $fotoList = [];
    foreach ($parts as $p) {
        $u = buildFotoUrl($p);
        if ($u !== "" && !in_array($u, $fotoList, true)) {
            $fotoList[] = $u;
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
        "foto" => $fotoList[0] ?? "",
        "fotos" => $fotoList,
        "status" => (string)($row["status"] ?? "Tersedia"),
        "created_at" => (string)($row["created_at"] ?? ""),
    ];
}

echo json_encode([
    "status" => true,
    "data" => $data
]);
