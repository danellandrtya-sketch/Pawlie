<?php

function getPrivateAdoptionStorageDirectory(): string
{
    $configuredRoot = getenv("PAWLIE_PRIVATE_UPLOAD_DIR");
    $storageRoot = is_string($configuredRoot) && trim($configuredRoot) !== ""
        ? trim($configuredRoot)
        : dirname(__DIR__, 3) . DIRECTORY_SEPARATOR . "pawlie_private";
    $directory = $storageRoot . DIRECTORY_SEPARATOR . "adoption_ktp";

    if (!is_dir($directory) && !mkdir($directory, 0700, true) && !is_dir($directory)) {
        throw new RuntimeException("Gagal membuat penyimpanan dokumen adopsi.");
    }

    $resolvedDirectory = realpath($directory);
    if ($resolvedDirectory === false) {
        throw new RuntimeException("Lokasi penyimpanan dokumen adopsi tidak valid.");
    }

    $documentRoot = realpath((string)($_SERVER["DOCUMENT_ROOT"] ?? ""));
    if ($documentRoot !== false &&
        str_starts_with(
            strtolower($resolvedDirectory . DIRECTORY_SEPARATOR),
            strtolower(rtrim($documentRoot, DIRECTORY_SEPARATOR) . DIRECTORY_SEPARATOR)
        )) {
        throw new RuntimeException("Dokumen adopsi harus disimpan di luar document root.");
    }

    return $resolvedDirectory;
}

function privateAdoptionDocumentPath(string $token): string
{
    if (!preg_match('/^[a-f0-9]{48}\.(jpg|png|pdf)$/', $token)) {
        throw new InvalidArgumentException("Dokumen adopsi tidak valid.");
    }

    return getPrivateAdoptionStorageDirectory() . DIRECTORY_SEPARATOR . $token;
}
