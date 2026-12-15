<?php
require_once __DIR__ . "/config.php";
requireAdminLogin();
require_once __DIR__ . "/../pawlie_api/ensure_app_data_columns.php";
require_once __DIR__ . "/../pawlie_api/private_adoption_storage.php";

$applicationId = intval($_GET["application_id"] ?? 0);
if ($applicationId <= 0) {
    http_response_code(400);
    exit("ID pengajuan tidak valid.");
}

try {
    ensureAppDataColumns($conn, "pengajuan_adopsi");
    $stmt = $conn->prepare(
        "SELECT ktp_file_token, ktp_mime_type
         FROM pengajuan_adopsi
         WHERE id = ?
         LIMIT 1"
    );
    if (!$stmt) {
        throw new RuntimeException("Gagal menyiapkan dokumen pengajuan.");
    }
    $stmt->bind_param("i", $applicationId);
    if (!$stmt->execute()) {
        throw new RuntimeException("Gagal mengambil dokumen pengajuan.");
    }
    $document = $stmt->get_result()->fetch_assoc();
    if (!$document || empty($document["ktp_file_token"])) {
        http_response_code(404);
        exit("Dokumen KTP tidak ditemukan.");
    }

    $path = privateAdoptionDocumentPath((string)$document["ktp_file_token"]);
    $directory = getPrivateAdoptionStorageDirectory();
    $resolvedPath = realpath($path);
    if ($resolvedPath === false ||
        !str_starts_with(
            strtolower($resolvedPath),
            strtolower($directory . DIRECTORY_SEPARATOR)
        ) ||
        !is_file($resolvedPath) ||
        !is_readable($resolvedPath)) {
        http_response_code(404);
        exit("Dokumen KTP tidak ditemukan.");
    }

    $mimeType = (new finfo(FILEINFO_MIME_TYPE))->file($resolvedPath);
    if (!in_array($mimeType, ["image/jpeg", "image/png", "application/pdf"], true) ||
        $mimeType !== $document["ktp_mime_type"]) {
        http_response_code(415);
        exit("Format dokumen tidak valid.");
    }

    header("Content-Type: " . $mimeType);
    header("Content-Length: " . filesize($resolvedPath));
    header('Content-Disposition: inline; filename="dokumen-ktp-pengajuan-' . $applicationId . '"');
    header("Cache-Control: private, no-store, max-age=0");
    header("X-Content-Type-Options: nosniff");
    readfile($resolvedPath);
} catch (Throwable $e) {
    error_log("Gagal membuka dokumen KTP pengajuan #$applicationId: " . $e->getMessage());
    http_response_code(500);
    exit("Gagal membuka dokumen KTP.");
}
