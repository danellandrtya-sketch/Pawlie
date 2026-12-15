<?php

function ensureNotificationsSchema(mysqli $conn): void
{
    $created = $conn->query("CREATE TABLE IF NOT EXISTS notifikasi (
        id INT AUTO_INCREMENT PRIMARY KEY,
        user_id INT NULL,
        booking_id INT NULL,
        judul VARCHAR(150) NOT NULL,
        pesan TEXT NOT NULL,
        status_booking VARCHAR(50) NOT NULL DEFAULT 'Dikonfirmasi',
        is_read TINYINT(1) NOT NULL DEFAULT 0,
        created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
    ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4");
    if (!$created) {
        throw new RuntimeException("Gagal menyiapkan tabel notifikasi: " . $conn->error);
    }

    $definitions = [
        "user_id" => "INT NULL",
        "booking_id" => "INT NULL",
        "status_booking" => "VARCHAR(50) NOT NULL DEFAULT 'Dikonfirmasi'",
        "is_read" => "TINYINT(1) NOT NULL DEFAULT 0",
    ];

    foreach ($definitions as $column => $definition) {
        $existing = $conn->query("SHOW COLUMNS FROM notifikasi LIKE '$column'");
        if (!$existing) {
            throw new RuntimeException("Gagal memeriksa kolom notifikasi.$column: " . $conn->error);
        }

        if ($existing->num_rows === 0) {
            try {
                $conn->query("ALTER TABLE notifikasi ADD COLUMN `$column` $definition");
            } catch (mysqli_sql_exception $e) {
                $existing = $conn->query("SHOW COLUMNS FROM notifikasi LIKE '$column'");
                if (!$existing || $existing->num_rows === 0) {
                    throw new RuntimeException(
                        "Gagal menambahkan kolom notifikasi.$column: " . $e->getMessage(),
                        0,
                        $e
                    );
                }
            }
        } elseif ($column === "user_id") {
            $metadata = $existing->fetch_assoc();
            if (($metadata["Null"] ?? "YES") === "NO") {
                $conn->query("ALTER TABLE notifikasi MODIFY COLUMN user_id INT NULL");
            }
        }
    }
}
