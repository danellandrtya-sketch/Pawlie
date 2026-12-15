<?php

function ensureKunjunganShelterTable(mysqli $conn): void
{
    $result = $conn->query("CREATE TABLE IF NOT EXISTS kunjungan_shelter (
        id INT AUTO_INCREMENT PRIMARY KEY,
        jenis_kunjungan VARCHAR(80) NOT NULL,
        nama_hewan VARCHAR(120) NOT NULL,
        tanggal_kunjungan VARCHAR(40) NOT NULL,
        sesi_jam VARCHAR(50) NOT NULL,
        jumlah_pengunjung INT NOT NULL DEFAULT 1,
        nama_pengunjung VARCHAR(120) NOT NULL,
        no_hp VARCHAR(40) NOT NULL,
        catatan TEXT NULL,
        status VARCHAR(40) NOT NULL DEFAULT 'Menunggu Konfirmasi',
        created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
    ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4");
    if (!$result) {
        throw new RuntimeException("Gagal menyiapkan tabel kunjungan_shelter: " . $conn->error);
    }
}

function ensureAppDataColumns(mysqli $conn, string $table): void
{
    $schemas = [
        "booking_perawatan" => [
            "user_id" => "INT NULL",
            "status_pembayaran" => "VARCHAR(30) NOT NULL DEFAULT 'Menunggu Pembayaran'",
            "invoice_number" => "VARCHAR(50) NULL",
        ],
        "donasi" => [
            "user_id" => "INT NULL",
            "status_pembayaran" => "VARCHAR(30) NOT NULL DEFAULT 'Menunggu Pembayaran'",
            "invoice_number" => "VARCHAR(50) NULL",
        ],
        "kunjungan_shelter" => [
            "user_id" => "INT NULL",
            "adoption_visit_id" => "INT NULL",
        ],
        "pengajuan_adopsi" => [
            "status_pembayaran" => "VARCHAR(30) NOT NULL DEFAULT 'Belum Ditentukan'",
            "metode_pembayaran_adopsi" => "VARCHAR(30) NULL",
            "invoice_number" => "VARCHAR(50) NULL",
            "nomor_sertifikat" => "VARCHAR(50) NULL",
        ],
    ];

    if (!isset($schemas[$table])) {
        throw new InvalidArgumentException("Tabel data aplikasi tidak didukung");
    }

    foreach ($schemas[$table] as $column => $definition) {
        $existing = $conn->query("SHOW COLUMNS FROM `$table` LIKE '$column'");
        if (!$existing) {
            throw new RuntimeException("Gagal memeriksa kolom $table.$column: " . $conn->error);
        }
        if ($existing->num_rows === 0) {
            try {
                $conn->query("ALTER TABLE `$table` ADD COLUMN `$column` $definition");
            } catch (mysqli_sql_exception $e) {
                $existing = $conn->query("SHOW COLUMNS FROM `$table` LIKE '$column'");
                if (!$existing || $existing->num_rows === 0) {
                    throw new RuntimeException(
                        "Gagal menambahkan kolom $table.$column: " . $e->getMessage(),
                        0,
                        $e
                    );
                }
            }
        }
    }
}

function ensureLegacyAdoptionSurveyRecords(mysqli $conn): void
{
    $conn->begin_transaction();
    try {
        $result = $conn->query(
            "SELECT ks.id, ks.user_id, ks.nama_hewan, ks.tanggal_kunjungan, ks.sesi_jam,
                    ks.jumlah_pengunjung, ks.nama_pengunjung, ks.no_hp, ks.catatan, ks.status,
                    (SELECT COUNT(*) FROM hewan h WHERE h.nama = ks.nama_hewan) AS matching_pets,
                    (SELECT MIN(h.id) FROM hewan h WHERE h.nama = ks.nama_hewan) AS hewan_id
             FROM kunjungan_shelter ks
             WHERE ks.jenis_kunjungan = 'Survei Adopsi'
               AND ks.user_id IS NOT NULL
               AND ks.adoption_visit_id IS NULL
             ORDER BY ks.id
             FOR UPDATE"
        );
        if (!$result) {
            throw new RuntimeException("Gagal memeriksa survei adopsi lama: " . $conn->error);
        }

        $months = [
            "Jan" => "01", "Feb" => "02", "Mar" => "03", "Apr" => "04",
            "Mei" => "05", "Jun" => "06", "Jul" => "07", "Agu" => "08",
            "Sep" => "09", "Okt" => "10", "Nov" => "11", "Des" => "12",
        ];
        $statusMap = [
            "Menunggu Konfirmasi" => "Menunggu Konfirmasi",
            "Dikonfirmasi" => "Terkonfirmasi",
            "Selesai" => "Selesai Berkunjung",
            "Selesai Berkunjung" => "Selesai Berkunjung",
            "Dibatalkan" => "Ditolak",
            "Ditolak" => "Ditolak",
        ];

        while ($visit = $result->fetch_assoc()) {
            if ((int)$visit["matching_pets"] !== 1 || strlen((string)$visit["no_hp"]) > 20) {
                continue;
            }
            if (!preg_match(
                '/^(\d{1,2})\s+(Jan|Feb|Mar|Apr|Mei|Jun|Jul|Agu|Sep|Okt|Nov|Des)\s+(\d{4})$/',
                trim((string)$visit["tanggal_kunjungan"]),
                $dateParts
            )) {
                continue;
            }

            $date = sprintf(
                "%04d-%s-%02d",
                (int)$dateParts[3],
                $months[$dateParts[2]],
                (int)$dateParts[1]
            );
            $parsedDate = DateTime::createFromFormat("!Y-m-d", $date);
            if (!$parsedDate || $parsedDate->format("Y-m-d") !== $date) {
                continue;
            }

            $userId = (int)$visit["user_id"];
            $petId = (int)$visit["hewan_id"];
            $visitorName = (string)$visit["nama_pengunjung"];
            $phone = (string)$visit["no_hp"];
            $slot = (string)$visit["sesi_jam"];
            $visitorCount = (int)$visit["jumlah_pengunjung"];
            $notes = (string)($visit["catatan"] ?? "");
            $status = $statusMap[(string)$visit["status"]] ?? "Menunggu Konfirmasi";

            $insert = $conn->prepare(
                "INSERT INTO kunjungan
                    (user_id, hewan_id, nama_pengunjung, no_whatsapp, tanggal_kunjungan,
                     sesi_jam, jumlah_pengunjung, catatan, status)
                 VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)"
            );
            if (!$insert) {
                throw new RuntimeException("Gagal menyiapkan migrasi survei: " . $conn->error);
            }
            $insert->bind_param(
                "iissssiss",
                $userId,
                $petId,
                $visitorName,
                $phone,
                $date,
                $slot,
                $visitorCount,
                $notes,
                $status
            );
            if (!$insert->execute()) {
                throw new RuntimeException("Gagal menautkan survei lama: " . $insert->error);
            }
            $adoptionVisitId = (int)$conn->insert_id;

            $link = $conn->prepare(
                "UPDATE kunjungan_shelter SET adoption_visit_id = ? WHERE id = ?"
            );
            if (!$link) {
                throw new RuntimeException("Gagal menyiapkan tautan survei lama: " . $conn->error);
            }
            $shelterVisitId = (int)$visit["id"];
            $link->bind_param("ii", $adoptionVisitId, $shelterVisitId);
            if (!$link->execute()) {
                throw new RuntimeException("Gagal menyimpan tautan survei lama: " . $link->error);
            }
        }
        $conn->commit();
    } catch (Throwable $e) {
        $conn->rollback();
        throw $e;
    }
}
