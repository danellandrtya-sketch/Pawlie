<?php
require_once "koneksi.php";

$raw = file_get_contents("php://input");
$input = json_decode($raw, true);

if (!is_array($input)) {
    http_response_code(400);
    echo json_encode(["status" => false, "message" => "Payload JSON tidak valid"]);
    exit;
}

$paketId = intval($input["paket_id"] ?? 0);
$namaHewan = trim((string)($input["nama_hewan"] ?? ""));
$tanggalPerawatan = trim((string)($input["tanggal_perawatan"] ?? ""));
$sesiJam = trim((string)($input["sesi_jam"] ?? ""));
$catatan = trim((string)($input["catatan"] ?? ""));
$metodePembayaran = trim((string)($input["metode_pembayaran"] ?? "QRIS"));
$totalBayar = intval($input["total_bayar"] ?? 0);

if ($paketId <= 0 || $namaHewan === "" || $tanggalPerawatan === "") {
    http_response_code(400);
    echo json_encode(["status" => false, "message" => "Paket, nama hewan, dan tanggal perawatan wajib diisi"]);
    exit;
}

$stmt = $conn->prepare("INSERT INTO booking_perawatan (paket_id, nama_hewan, tanggal_perawatan, sesi_jam, catatan, metode_pembayaran, total_bayar, status) VALUES (?, ?, ?, ?, ?, ?, ?, 'Menunggu Konfirmasi')");
$stmt->bind_param("isssssi", $paketId, $namaHewan, $tanggalPerawatan, $sesiJam, $catatan, $metodePembayaran, $totalBayar);

if ($stmt->execute()) {
    echo json_encode([
        "status" => true,
        "message" => "Booking perawatan berhasil disimpan",
        "id" => $conn->insert_id
    ]);
} else {
    http_response_code(500);
    echo json_encode(["status" => false, "message" => "Gagal menyimpan booking: " . $stmt->error]);
}