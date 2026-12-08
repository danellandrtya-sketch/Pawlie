<?php
require_once "koneksi.php";

$sql = "SELECT id, judul, kategori, target_dana, dana_terkumpul, deskripsi, status FROM kampanye_donasi ORDER BY id ASC";
$result = $conn->query($sql);

if (!$result) {
    http_response_code(500);
    echo json_encode(["status" => false, "message" => "Query gagal: " . $conn->error]);
    exit;
}

$data = [];
while ($row = $result->fetch_assoc()) {
    $data[] = [
        "id" => (string)$row["id"],
        "judul" => (string)($row["judul"] ?? ""),
        "kategori" => (string)($row["kategori"] ?? "Operasional Shelter"),
        "target_dana" => isset($row["target_dana"]) ? (int)$row["target_dana"] : 0,
        "dana_terkumpul" => isset($row["dana_terkumpul"]) ? (int)$row["dana_terkumpul"] : 0,
        "deskripsi" => (string)($row["deskripsi"] ?? ""),
        "status" => (string)($row["status"] ?? "Aktif"),
    ];
}

echo json_encode(["status" => true, "data" => $data]);