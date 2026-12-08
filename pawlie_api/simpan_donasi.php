<?php
require_once "koneksi.php";

$raw = file_get_contents("php://input");
$input = json_decode($raw, true);

if (!is_array($input)) {
    http_response_code(400);
    echo json_encode(["status" => false, "message" => "Payload JSON tidak valid"]);
    exit;
}

$kampanyeId = intval($input["kampanye_id"] ?? 0);
$namaDonatur = trim((string)($input["nama_donatur"] ?? ""));
$nominal = intval($input["nominal"] ?? 0);
$metodePembayaran = trim((string)($input["metode_pembayaran"] ?? "QRIS"));
$pesan = trim((string)($input["pesan"] ?? ""));

if ($kampanyeId <= 0 || $nominal <= 0) {
    http_response_code(400);
    echo json_encode(["status" => false, "message" => "Kampanye dan nominal donasi wajib valid"]);
    exit;
}

if ($namaDonatur === "") {
    $namaDonatur = "Donatur Baik";
}

$conn->begin_transaction();

try {
    $stmt = $conn->prepare("INSERT INTO donasi (kampanye_id, nama_donatur, nominal, metode_pembayaran, pesan) VALUES (?, ?, ?, ?, ?)");
    $stmt->bind_param("isiss", $kampanyeId, $namaDonatur, $nominal, $metodePembayaran, $pesan);
    if (!$stmt->execute()) {
        throw new Exception($stmt->error);
    }

    $upd = $conn->prepare("UPDATE kampanye_donasi SET dana_terkumpul = dana_terkumpul + ? WHERE id = ?");
    $upd->bind_param("ii", $nominal, $kampanyeId);
    if (!$upd->execute()) {
        throw new Exception($upd->error);
    }

    $conn->commit();
    echo json_encode([
        "status" => true,
        "message" => "Donasi berhasil dicatat",
        "id" => $conn->insert_id
    ]);
} catch (Exception $e) {
    $conn->rollback();
    http_response_code(500);
    echo json_encode(["status" => false, "message" => "Gagal menyimpan donasi: " . $e->getMessage()]);
}