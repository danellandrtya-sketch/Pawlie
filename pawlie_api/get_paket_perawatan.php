<?php
require_once "koneksi.php";

$sql = "SELECT id, nama, kategori, harga, durasi, deskripsi, rincian FROM paket_perawatan ORDER BY id ASC";
$result = $conn->query($sql);

if (!$result) {
    http_response_code(500);
    echo json_encode(["status" => false, "message" => "Query gagal: " . $conn->error]);
    exit;
}

$data = [];
while ($row = $result->fetch_assoc()) {
    $rincianRaw = (string)($row["rincian"] ?? "");
    $rincianList = array_values(array_filter(array_map("trim", explode("|", $rincianRaw)), fn($s) => $s !== ""));

    $data[] = [
        "id" => (string)$row["id"],
        "nama" => (string)($row["nama"] ?? ""),
        "kategori" => (string)($row["kategori"] ?? "Anjing"),
        "harga" => isset($row["harga"]) ? (int)$row["harga"] : 0,
        "durasi" => (string)($row["durasi"] ?? "60 Menit"),
        "deskripsi" => (string)($row["deskripsi"] ?? ""),
        "rincian" => $rincianList,
    ];
}

echo json_encode(["status" => true, "data" => $data]);