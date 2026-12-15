<?php
require_once "config.php";
requireAdminLogin();
require_once __DIR__ . "/../pawlie_api/ensure_notifications_schema.php";
require_once __DIR__ . "/../pawlie_api/ensure_app_data_columns.php";

try {
    ensureAppDataColumns($conn, "booking_perawatan");
    ensureAppDataColumns($conn, "donasi");
    ensureKunjunganShelterTable($conn);
    ensureAppDataColumns($conn, "kunjungan_shelter");
    ensureAppDataColumns($conn, "pengajuan_adopsi");
    ensureLegacyAdoptionSurveyRecords($conn);
    ensureDirectAdoptionTable($conn);
} catch (Throwable $e) {
    http_response_code(500);
    exit("Gagal menyiapkan skema data admin: " . htmlspecialchars($e->getMessage()));
}

$tab = $_GET["tab"] ?? "dashboard";
$allowedTabs = ["dashboard", "hewan", "perawatan", "booking", "donasi", "adopsi", "kunjungan"];
if (!in_array($tab, $allowedTabs, true)) {
    $tab = "dashboard";
}

$msg = $_GET["msg"] ?? "";
$err = $_GET["err"] ?? "";

function createAdminNotification(mysqli $conn, int $userId, string $title, string $message, string $status): void
{
    if ($userId > 0) {
        $stmt = $conn->prepare("INSERT INTO notifikasi (user_id, judul, pesan, status_booking) VALUES (?, ?, ?, ?)");
        if (!$stmt) {
            throw new RuntimeException("Gagal menyiapkan notifikasi: " . $conn->error);
        }
        $stmt->bind_param("isss", $userId, $title, $message, $status);
    } else {
        $stmt = $conn->prepare("INSERT INTO notifikasi (judul, pesan, status_booking) VALUES (?, ?, ?)");
        if (!$stmt) {
            throw new RuntimeException("Gagal menyiapkan notifikasi: " . $conn->error);
        }
        $stmt->bind_param("sss", $title, $message, $status);
    }

    if (!$stmt->execute()) {
        throw new RuntimeException("Gagal mengirim notifikasi: " . $stmt->error);
    }
}

if ($_SERVER["REQUEST_METHOD"] === "POST") {
    $action = $_POST["action"] ?? "";

    if ($action === "tambah_hewan") {
        $nama = trim($_POST["nama"] ?? "");
        $kategori = trim($_POST["kategori"] ?? "Anjing");
        $ras = trim($_POST["ras"] ?? "");
        $usia = trim($_POST["usia"] ?? "");
        $jenis_kelamin = trim($_POST["jenis_kelamin"] ?? "Jantan");
        $sudah_vaksin = isset($_POST["sudah_vaksin"]) ? 1 : 0;
        $sudah_steril = isset($_POST["sudah_steril"]) ? 1 : 0;
        $deskripsi = trim($_POST["deskripsi"] ?? "");
        $status = trim($_POST["status"] ?? "Tersedia");
        $fotoPath = "";

        if (!empty($_FILES["foto"]["name"]) && $_FILES["foto"]["error"] === UPLOAD_ERR_OK) {
            $ext = strtolower(pathinfo($_FILES["foto"]["name"], PATHINFO_EXTENSION));
            $allowed = ["jpg", "jpeg", "png", "webp"];
            if (in_array($ext, $allowed)) {
                $fileName = "hewan_" . time() . "_" . rand(100, 999) . "." . $ext;
                $targetFile = "C:/laragon/www/pawlie/pawlie_api/uploads/hewan/" . $fileName;
                if (move_uploaded_file($_FILES["foto"]["tmp_name"], $targetFile)) {
                    $fotoPath = "uploads/hewan/" . $fileName;
                }
            }
        }

        if ($nama !== "") {
            $stmt = $conn->prepare("INSERT INTO hewan (nama, kategori, ras, usia, jenis_kelamin, sudah_vaksin, sudah_steril, deskripsi, foto, status) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)");
            $stmt->bind_param("sssssiisss", $nama, $kategori, $ras, $usia, $jenis_kelamin, $sudah_vaksin, $sudah_steril, $deskripsi, $fotoPath, $status);
            if ($stmt->execute()) {
                header("Location: index.php?tab=hewan&msg=" . urlencode("Data hewan berhasil ditambahkan!"));
                exit;
            } else {
                header("Location: index.php?tab=hewan&err=" . urlencode("Gagal simpan hewan: " . $stmt->error));
                exit;
            }
        }
    }

    if ($action === "update_hewan") {
        $id = intval($_POST["id"] ?? 0);
        $status = trim($_POST["status"] ?? "Tersedia");
        $fotoLama = trim($_POST["foto_lama"] ?? "");
        $resetFoto = isset($_POST["reset_foto"]);
        $fotoBaru = $resetFoto ? "" : $fotoLama;

        if (!empty($_FILES["foto"]["name"]) && $_FILES["foto"]["error"] === UPLOAD_ERR_OK) {
            $ext = strtolower(pathinfo($_FILES["foto"]["name"], PATHINFO_EXTENSION));
            $allowed = ["jpg", "jpeg", "png", "webp"];
            if (in_array($ext, $allowed)) {
                $fileName = "hewan_" . time() . "_" . rand(100, 999) . "." . $ext;
                $targetFile = "C:/laragon/www/pawlie/pawlie_api/uploads/hewan/" . $fileName;
                if (move_uploaded_file($_FILES["foto"]["tmp_name"], $targetFile)) {
                    $addedPath = "uploads/hewan/" . $fileName;
                    $existing = $resetFoto ? [] : array_filter(array_map("trim", explode("|", $fotoLama)), fn($x) => $x !== "");
                    $existing[] = $addedPath;
                    $fotoBaru = implode("|", $existing);
                }
            }
        }

        $hasFullEdit = array_key_exists("nama", $_POST);
        if ($id > 0) {
            if ($hasFullEdit) {
                $nama = trim($_POST["nama"] ?? "");
                $kategori = trim($_POST["kategori"] ?? "Anjing");
                $jenis_kelamin = trim($_POST["jenis_kelamin"] ?? "Jantan");
                $ras = trim($_POST["ras"] ?? "");
                $usia = trim($_POST["usia"] ?? "");
                $sudah_vaksin = isset($_POST["sudah_vaksin"]) ? 1 : 0;
                $sudah_steril = isset($_POST["sudah_steril"]) ? 1 : 0;
                $deskripsi = trim($_POST["deskripsi"] ?? "");

                if ($nama !== "") {
                    $stmt = $conn->prepare("UPDATE hewan SET nama = ?, kategori = ?, ras = ?, usia = ?, jenis_kelamin = ?, sudah_vaksin = ?, sudah_steril = ?, deskripsi = ?, foto = ?, status = ? WHERE id = ?");
                    $stmt->bind_param("sssssiisssi", $nama, $kategori, $ras, $usia, $jenis_kelamin, $sudah_vaksin, $sudah_steril, $deskripsi, $fotoBaru, $status, $id);
                    $stmt->execute();
                }
            } else {
                $stmt = $conn->prepare("UPDATE hewan SET status = ?, foto = ? WHERE id = ?");
                $stmt->bind_param("ssi", $status, $fotoBaru, $id);
                $stmt->execute();
            }
            header("Location: index.php?tab=hewan&msg=" . urlencode("Data hewan #$id berhasil diperbarui!"));
            exit;
        }
    }

    if ($action === "hapus_hewan") {
        $id = intval($_POST["id"] ?? 0);
        if ($id > 0) {
            $stmt = $conn->prepare("DELETE FROM hewan WHERE id = ?");
            $stmt->bind_param("i", $id);
            $stmt->execute();
            header("Location: index.php?tab=hewan&msg=" . urlencode("Data hewan dihapus."));
            exit;
        }
    }

    if ($action === "tambah_paket") {
        $nama = trim($_POST["nama"] ?? "");
        $kategori = trim($_POST["kategori"] ?? "Anjing");
        $harga = intval($_POST["harga"] ?? 0);
        $durasi = trim($_POST["durasi"] ?? "60 Menit");
        $deskripsi = trim($_POST["deskripsi"] ?? "");
        $rincianRaw = trim($_POST["rincian"] ?? "");
        $lines = array_filter(array_map("trim", explode("\n", $rincianRaw)), fn($x) => $x !== "");
        $rincian = implode("|", $lines);

        if ($nama !== "") {
            $stmt = $conn->prepare("INSERT INTO paket_perawatan (nama, kategori, harga, durasi, deskripsi, rincian) VALUES (?, ?, ?, ?, ?, ?)");
            $stmt->bind_param("ssisss", $nama, $kategori, $harga, $durasi, $deskripsi, $rincian);
            if ($stmt->execute()) {
                header("Location: index.php?tab=perawatan&msg=" . urlencode("Paket perawatan berhasil ditambahkan!"));
                exit;
            } else {
                header("Location: index.php?tab=perawatan&err=" . urlencode("Gagal simpan paket: " . $stmt->error));
                exit;
            }
        }
    }

    if ($action === "hapus_paket") {
        $id = intval($_POST["id"] ?? 0);
        if ($id > 0) {
            $stmt = $conn->prepare("DELETE FROM paket_perawatan WHERE id = ?");
            $stmt->bind_param("i", $id);
            $stmt->execute();
            header("Location: index.php?tab=perawatan&msg=" . urlencode("Paket perawatan dihapus."));
            exit;
        }
    }

    if ($action === "update_booking") {
        $id = intval($_POST["id"] ?? 0);
        $status = trim($_POST["status"] ?? "");
        $allowedStatuses = ["Menunggu Konfirmasi", "Dikonfirmasi", "Selesai", "Ditolak"];
        if ($id <= 0 || !in_array($status, $allowedStatuses, true)) {
            header("Location: index.php?tab=booking&err=" . urlencode("Status booking tidak valid."));
            exit;
        }

        try {
            ensureNotificationsSchema($conn);
            $conn->begin_transaction();
            $infoStmt = $conn->prepare("SELECT b.user_id, b.status, b.nama_hewan, b.tanggal_perawatan, b.sesi_jam, p.nama AS nama_paket FROM booking_perawatan b LEFT JOIN paket_perawatan p ON b.paket_id = p.id WHERE b.id = ? FOR UPDATE");
            if (!$infoStmt) {
                throw new RuntimeException("Gagal menyiapkan data booking: " . $conn->error);
            }
            $infoStmt->bind_param("i", $id);
            $infoStmt->execute();
            $booking = $infoStmt->get_result()->fetch_assoc();
            if (!$booking) {
                throw new RuntimeException("Booking tidak ditemukan.");
            }

            $updateStmt = $conn->prepare("UPDATE booking_perawatan SET status = ? WHERE id = ?");
            $updateStmt->bind_param("si", $status, $id);
            if (!$updateStmt->execute()) {
                throw new RuntimeException("Gagal memperbarui booking: " . $updateStmt->error);
            }

            if ($booking["status"] !== $status) {
                $petName = trim((string)$booking["nama_hewan"]);
                $packageName = trim((string)($booking["nama_paket"] ?? "Perawatan"));
                $message = "Status booking $packageName untuk $petName kini: $status.";
                createAdminNotification(
                    $conn,
                    (int)($booking["user_id"] ?? 0),
                    "Status Booking Diperbarui",
                    $message,
                    $status
                );
            }
            $conn->commit();
            header("Location: index.php?tab=booking&msg=" . urlencode("Status booking #$id berhasil diperbarui."));
            exit;
        } catch (Throwable $e) {
            $conn->rollback();
            header("Location: index.php?tab=booking&err=" . urlencode($e->getMessage()));
            exit;
        }
    }

    if ($action === "record_direct_adoption") {
        $petId = intval($_POST["hewan_id"] ?? 0);
        $adopterName = trim((string)($_POST["nama_pengadopsi"] ?? ""));
        $phone = trim((string)($_POST["no_whatsapp"] ?? ""));
        $notes = trim((string)($_POST["catatan"] ?? ""));
        $nameLength = preg_match_all('/./us', $adopterName);
        $notesLength = preg_match_all('/./us', $notes);
        if ($petId <= 0 ||
            $adopterName === "" || $nameLength === false || $nameLength > 100 ||
            !preg_match('/^\+?[0-9][0-9 \-()]{7,19}$/', $phone) ||
            $notesLength === false || $notesLength > 5000) {
            header("Location: index.php?tab=adopsi&err=" . urlencode("Data adopsi langsung tidak valid. Periksa nama, nomor WhatsApp, dan catatan."));
            exit;
        }

        try {
            $conn->begin_transaction();
            $petStmt = $conn->prepare("SELECT id FROM hewan WHERE id = ? AND status = 'Tersedia' FOR UPDATE");
            if (!$petStmt) {
                throw new RuntimeException("Gagal menyiapkan pemeriksaan hewan: " . $conn->error);
            }
            $petStmt->bind_param("i", $petId);
            if (!$petStmt->execute()) {
                throw new RuntimeException("Gagal memeriksa ketersediaan hewan: " . $petStmt->error);
            }
            $petResult = $petStmt->get_result();
            $available = $petResult && $petResult->num_rows === 1;
            if ($petResult) {
                $petResult->free();
            }
            if (!$available) {
                throw new RuntimeException("Hewan tidak ditemukan atau sudah tidak tersedia.");
            }

            $recordedBy = (string)($_SESSION["pawlie_admin_username"] ?? "Admin");
            $insert = $conn->prepare(
                "INSERT INTO adopsi_langsung (hewan_id, nama_pengadopsi, no_whatsapp, catatan, dicatat_oleh)
                 VALUES (?, ?, ?, ?, ?)"
            );
            if (!$insert) {
                throw new RuntimeException("Gagal menyiapkan pencatatan adopsi: " . $conn->error);
            }
            $insert->bind_param("issss", $petId, $adopterName, $phone, $notes, $recordedBy);
            if (!$insert->execute()) {
                throw new RuntimeException("Gagal menyimpan pencatatan adopsi: " . $insert->error);
            }

            $updatePet = $conn->prepare("UPDATE hewan SET status = 'Teradopsi' WHERE id = ? AND status = 'Tersedia'");
            if (!$updatePet) {
                throw new RuntimeException("Gagal menyiapkan pembaruan status hewan: " . $conn->error);
            }
            $updatePet->bind_param("i", $petId);
            if (!$updatePet->execute() || $updatePet->affected_rows !== 1) {
                throw new RuntimeException("Gagal menandai hewan sebagai teradopsi.");
            }
            if (!$conn->commit()) {
                throw new RuntimeException("Gagal mengesahkan pencatatan adopsi langsung: " . $conn->error);
            }
            header("Location: index.php?tab=adopsi&msg=" . urlencode("Adopsi langsung berhasil dicatat."));
            exit;
        } catch (Throwable $e) {
            $conn->rollback();
            header("Location: index.php?tab=adopsi&err=" . urlencode($e->getMessage()));
            exit;
        }
    }

    if ($action === "update_adopsi") {
        $id = intval($_POST["id"] ?? 0);
        $status = trim($_POST["status"] ?? "");
        $adminNote = trim($_POST["catatan_admin"] ?? "");
        $handoverDate = trim($_POST["tanggal_serah_terima"] ?? "");
        $handoverSlot = trim($_POST["sesi_serah_terima"] ?? "");
        $shippingFee = max(0, intval($_POST["ongkir"] ?? 0));
        $allowedStatuses = ["Menunggu Tinjauan", "Disetujui", "Ditolak", "Selesai"];
        if ($id <= 0 || !in_array($status, $allowedStatuses, true)) {
            header("Location: index.php?tab=adopsi&err=" . urlencode("Status pengajuan adopsi tidak valid."));
            exit;
        }
        if (in_array($status, ["Disetujui", "Selesai"], true) &&
            ($handoverDate === "" || $handoverSlot === "")) {
            header("Location: index.php?tab=adopsi&err=" . urlencode("Tanggal dan sesi serah terima wajib diisi saat menyetujui adopsi."));
            exit;
        }

        try {
            ensureNotificationsSchema($conn);
            $conn->begin_transaction();
            $infoStmt = $conn->prepare("SELECT pa.user_id, pa.hewan_id, pa.kunjungan_id, pa.status, pa.catatan_admin, pa.status_pembayaran, pa.ongkir, pa.metode_serah_terima, pa.tanggal_serah_terima, pa.sesi_serah_terima, pa.alamat_pengantaran, pa.invoice_number, pa.nomor_sertifikat, pa.tanggal_selesai, h.nama AS nama_hewan, h.status AS status_hewan, k.status AS status_survei FROM pengajuan_adopsi pa LEFT JOIN hewan h ON h.id = pa.hewan_id LEFT JOIN kunjungan k ON k.id = pa.kunjungan_id WHERE pa.id = ? FOR UPDATE");
            if (!$infoStmt) {
                throw new RuntimeException("Gagal menyiapkan data adopsi: " . $conn->error);
            }
            $infoStmt->bind_param("i", $id);
            if (!$infoStmt->execute()) {
                throw new RuntimeException("Gagal membaca pengajuan adopsi: " . $infoStmt->error);
            }
            $application = $infoStmt->get_result();
            $adoption = $application ? $application->fetch_assoc() : null;
            if (!$adoption) {
                throw new RuntimeException("Pengajuan adopsi tidak ditemukan.");
            }
            $handoverMethod = trim((string)($adoption["metode_serah_terima"] ?? ""));
            $deliveryAddress = trim((string)($adoption["alamat_pengantaran"] ?? ""));
            if (in_array($status, ["Disetujui", "Selesai"], true)) {
                if (!in_array($handoverMethod, ["Ambil di Shelter", "Diantar ke Rumah"], true)) {
                    throw new RuntimeException("Pemohon belum memilih metode serah terima.");
                }
                if ($handoverMethod === "Diantar ke Rumah" && $deliveryAddress === "") {
                    throw new RuntimeException("Alamat pengiriman belum diisi oleh pemohon.");
                }
                if ($handoverMethod === "Ambil di Shelter") {
                    $shippingFee = 0;
                    $deliveryAddress = "";
                }
            }
            if ($adoption["status"] === "Selesai" && $status !== "Selesai") {
                throw new RuntimeException("Adopsi yang sudah selesai tidak dapat dibuka kembali.");
            }
            if ($status === "Disetujui" &&
                $adoption["kunjungan_id"] !== null &&
                $adoption["status_survei"] !== "Selesai Berkunjung") {
                throw new RuntimeException("Kunjungan fisik terkait harus selesai sebelum pengajuan ini disetujui.");
            }
            if ($status === "Disetujui" &&
                $adoption["status_hewan"] !== "Tersedia" &&
                $adoption["status"] !== "Disetujui") {
                throw new RuntimeException("Hewan ini sudah tidak tersedia untuk pengajuan baru.");
            }
            if ($status === "Disetujui") {
                $otherApproved = $conn->prepare(
                    "SELECT id FROM pengajuan_adopsi
                     WHERE hewan_id = ? AND id <> ? AND status IN ('Disetujui', 'Selesai')
                     LIMIT 1 FOR UPDATE"
                );
                if (!$otherApproved) {
                    throw new RuntimeException("Gagal menyiapkan pemeriksaan pengajuan lain: " . $conn->error);
                }
                $otherApproved->bind_param("ii", $adoption["hewan_id"], $id);
                if (!$otherApproved->execute()) {
                    throw new RuntimeException("Gagal memeriksa pengajuan lain: " . $otherApproved->error);
                }
                if ($otherApproved->get_result()->num_rows > 0) {
                    throw new RuntimeException("Hewan ini sudah disetujui untuk pengajuan lain.");
                }
            }

            if ($adoption["status_pembayaran"] === "Lunas" &&
                ((int)$adoption["ongkir"] !== $shippingFee ||
                    ($adoption["metode_serah_terima"] ?? "") !== $handoverMethod)) {
                throw new RuntimeException("Metode serah terima atau ongkir tidak dapat diubah setelah pembayaran tercatat.");
            }
            if ($adoption["status_pembayaran"] === "Lunas" &&
                !in_array($status, ["Disetujui", "Selesai"], true)) {
                throw new RuntimeException("Pengajuan yang sudah tercatat lunas tidak dapat dikembalikan ke status sebelum persetujuan.");
            }
            if ($status === "Selesai" &&
                !in_array($adoption["status"], ["Disetujui", "Selesai"], true)) {
                throw new RuntimeException("Setujui pengajuan terlebih dahulu sebelum menyelesaikan serah terima.");
            }

            $paymentStatus = (string)$adoption["status_pembayaran"];
            $invoiceNumber = $adoption["invoice_number"];
            $certificateNumber = $adoption["nomor_sertifikat"];
            if ($status === "Disetujui" && $shippingFee === 0) {
                $paymentStatus = "Lunas";
                $invoiceNumber = $invoiceNumber ?: "ADP-" . $id . "-GRATIS";
            } elseif ($status === "Disetujui" && $paymentStatus !== "Lunas") {
                $paymentStatus = "Menunggu Pembayaran";
                $invoiceNumber = null;
            }
            if ($status === "Selesai" && $paymentStatus !== "Lunas") {
                throw new RuntimeException("Pembayaran ongkir harus selesai sebelum serah terima dinyatakan selesai.");
            }
            if ($status === "Selesai" && empty($certificateNumber)) {
                $certificateNumber = "CERT-" . date("Y") . "-" . str_pad((string)$id, 6, "0", STR_PAD_LEFT);
            }
            $completedDate = $status === "Selesai"
                ? ($adoption["tanggal_selesai"] ?: date("Y-m-d"))
                : null;

            $handoverDateValue = $handoverDate !== "" ? $handoverDate : null;
            $handoverSlotValue = $handoverSlot !== "" ? $handoverSlot : null;
            $updateStmt = $conn->prepare(
                "UPDATE pengajuan_adopsi
                 SET status = ?, catatan_admin = ?, tanggal_serah_terima = ?,
                     sesi_serah_terima = ?, ongkir = ?, status_pembayaran = ?,
                     invoice_number = ?, nomor_sertifikat = ?,
                 tanggal_selesai = ?
                 WHERE id = ?"
            );
            $updateStmt->bind_param(
                "ssssissssi",
                $status,
                $adminNote,
                $handoverDateValue,
                $handoverSlotValue,
                $shippingFee,
                $paymentStatus,
                $invoiceNumber,
                $certificateNumber,
                $completedDate,
                $id
            );
            if (!$updateStmt->execute()) {
                throw new RuntimeException("Gagal memperbarui pengajuan adopsi: " . $updateStmt->error);
            }

            if ($status === "Selesai") {
                $petStmt = $conn->prepare("UPDATE hewan SET status = 'Teradopsi' WHERE id = (SELECT hewan_id FROM pengajuan_adopsi WHERE id = ?)");
                $petStmt->bind_param("i", $id);
                if (!$petStmt->execute()) {
                    throw new RuntimeException("Gagal memperbarui status hewan: " . $petStmt->error);
                }
            }

            if ($adoption["status"] !== $status ||
                (string)($adoption["catatan_admin"] ?? "") !== $adminNote ||
                (int)$adoption["ongkir"] !== $shippingFee ||
                ($adoption["metode_serah_terima"] ?? "") !== $handoverMethod ||
                ($adoption["tanggal_serah_terima"] ?? "") !== $handoverDate ||
                ($adoption["sesi_serah_terima"] ?? "") !== $handoverSlot ||
                ($adoption["alamat_pengantaran"] ?? "") !== $deliveryAddress) {
                $petName = trim((string)($adoption["nama_hewan"] ?? "Hewan"));
                createAdminNotification(
                    $conn,
                    (int)$adoption["user_id"],
                    "Status Pengajuan Adopsi Diperbarui",
                    "Pengajuan adopsi $petName kini berstatus: $status. " .
                        ($status === "Disetujui"
                            ? ($shippingFee > 0
                                ? "Ongkir yang perlu dibayar: " . formatRupiah($shippingFee) . "."
                                : "Tidak ada biaya adopsi atau ongkir karena hewan diambil di shelter.")
                            : "") .
                        (in_array($status, ["Disetujui", "Selesai"], true)
                            ? " Serah terima: $handoverMethod pada $handoverDate, sesi $handoverSlot." .
                                ($deliveryAddress !== "" ? " Alamat pengantaran: $deliveryAddress." : "")
                            : "") .
                        ($adminNote !== "" ? " Catatan admin: $adminNote" : ""),
                    $status
                );
            }
            $conn->commit();
            header("Location: index.php?tab=adopsi&msg=" . urlencode("Pengajuan adopsi #$id berhasil diperbarui."));
            exit;
        } catch (Throwable $e) {
            $conn->rollback();
            header("Location: index.php?tab=adopsi&err=" . urlencode($e->getMessage()));
            exit;
        }
    }

    if ($action === "update_kunjungan") {
        $id = intval($_POST["id"] ?? 0);
        $status = trim($_POST["status"] ?? "");
        $allowedStatuses = ["Menunggu Konfirmasi", "Dikonfirmasi", "Selesai", "Dibatalkan"];
        if ($id <= 0 || !in_array($status, $allowedStatuses, true)) {
            header("Location: index.php?tab=kunjungan&err=" . urlencode("Status kunjungan tidak valid."));
            exit;
        }

        try {
            ensureNotificationsSchema($conn);
            $conn->begin_transaction();
            $infoStmt = $conn->prepare("SELECT user_id, status, nama_hewan, tanggal_kunjungan, sesi_jam FROM kunjungan_shelter WHERE id = ? FOR UPDATE");
            if (!$infoStmt) {
                throw new RuntimeException("Gagal menyiapkan data kunjungan: " . $conn->error);
            }
            $infoStmt->bind_param("i", $id);
            $infoStmt->execute();
            $visit = $infoStmt->get_result()->fetch_assoc();
            if (!$visit) {
                throw new RuntimeException("Jadwal kunjungan tidak ditemukan.");
            }

            $updateStmt = $conn->prepare("UPDATE kunjungan_shelter SET status = ? WHERE id = ?");
            $updateStmt->bind_param("si", $status, $id);
            if (!$updateStmt->execute()) {
                throw new RuntimeException("Gagal memperbarui kunjungan: " . $updateStmt->error);
            }

            if ($visit["status"] !== $status) {
                createAdminNotification(
                    $conn,
                    (int)($visit["user_id"] ?? 0),
                    "Status Kunjungan Shelter Diperbarui",
                    "Jadwal kunjungan untuk " . $visit["nama_hewan"] . " pada " .
                        $visit["tanggal_kunjungan"] . " (" . $visit["sesi_jam"] . ") kini berstatus: $status.",
                    $status
                );
            }
            $conn->commit();
            header("Location: index.php?tab=kunjungan&msg=" . urlencode("Jadwal kunjungan #$id berhasil diperbarui."));
            exit;
        } catch (Throwable $e) {
            $conn->rollback();
            header("Location: index.php?tab=kunjungan&err=" . urlencode($e->getMessage()));
            exit;
        }
    }

    if ($action === "update_kunjungan_adopsi") {
        $id = intval($_POST["id"] ?? 0);
        $status = trim($_POST["status"] ?? "");
        $allowedStatuses = ["Menunggu Konfirmasi", "Terkonfirmasi", "Selesai Berkunjung", "Ditolak"];
        if ($id <= 0 || !in_array($status, $allowedStatuses, true)) {
            header("Location: index.php?tab=kunjungan&err=" . urlencode("Status survei adopsi tidak valid."));
            exit;
        }

        try {
            ensureNotificationsSchema($conn);
            $conn->begin_transaction();
            $infoStmt = $conn->prepare("SELECT k.user_id, k.status, k.tanggal_kunjungan, k.sesi_jam, h.nama AS nama_hewan FROM kunjungan k LEFT JOIN hewan h ON h.id = k.hewan_id WHERE k.id = ? FOR UPDATE");
            if (!$infoStmt) {
                throw new RuntimeException("Gagal menyiapkan data survei adopsi: " . $conn->error);
            }
            $infoStmt->bind_param("i", $id);
            if (!$infoStmt->execute()) {
                throw new RuntimeException("Gagal membaca survei adopsi: " . $infoStmt->error);
            }
            $visit = $infoStmt->get_result()->fetch_assoc();
            if (!$visit) {
                throw new RuntimeException("Survei adopsi tidak ditemukan.");
            }

            $updateStmt = $conn->prepare("UPDATE kunjungan SET status = ? WHERE id = ?");
            $updateStmt->bind_param("si", $status, $id);
            if (!$updateStmt->execute()) {
                throw new RuntimeException("Gagal memperbarui survei adopsi: " . $updateStmt->error);
            }

            if ($visit["status"] !== $status) {
                createAdminNotification(
                    $conn,
                    (int)$visit["user_id"],
                    "Status Survei Adopsi Diperbarui",
                    "Survei adopsi untuk " . ($visit["nama_hewan"] ?? "hewan") . " pada " .
                        $visit["tanggal_kunjungan"] . " (" . $visit["sesi_jam"] . ") kini berstatus: $status.",
                    $status
                );
            }
            $conn->commit();
            header("Location: index.php?tab=kunjungan&msg=" . urlencode("Status survei adopsi #$id berhasil diperbarui."));
            exit;
        } catch (Throwable $e) {
            $conn->rollback();
            header("Location: index.php?tab=kunjungan&err=" . urlencode($e->getMessage()));
            exit;
        }
    }

    if ($action === "tambah_kampanye") {
        $judul = trim($_POST["judul"] ?? "");
        $kategori = trim($_POST["kategori"] ?? "Operasional Shelter");
        $target_dana = intval($_POST["target_dana"] ?? 1000000);
        $dana_terkumpul = intval($_POST["dana_terkumpul"] ?? 0);
        $deskripsi = trim($_POST["deskripsi"] ?? "");
        $status = trim($_POST["status"] ?? "Aktif");

        if ($judul !== "") {
            $stmt = $conn->prepare("INSERT INTO kampanye_donasi (judul, kategori, target_dana, dana_terkumpul, deskripsi, status) VALUES (?, ?, ?, ?, ?, ?)");
            $stmt->bind_param("ssiiss", $judul, $kategori, $target_dana, $dana_terkumpul, $deskripsi, $status);
            if ($stmt->execute()) {
                header("Location: index.php?tab=donasi&msg=" . urlencode("Kampanye donasi berhasil ditambahkan!"));
                exit;
            } else {
                header("Location: index.php?tab=donasi&err=" . urlencode("Gagal simpan kampanye: " . $stmt->error));
                exit;
            }
        }
    }

    if ($action === "hapus_kampanye") {
        $id = intval($_POST["id"] ?? 0);
        if ($id > 0) {
            $stmt = $conn->prepare("DELETE FROM kampanye_donasi WHERE id = ?");
            $stmt->bind_param("i", $id);
            $stmt->execute();
            header("Location: index.php?tab=donasi&msg=" . urlencode("Kampanye donasi dihapus."));
            exit;
        }
    }
}

$totalHewan = $conn->query("SELECT COUNT(*) c FROM hewan")->fetch_assoc()["c"] ?? 0;
$totalBooking = $conn->query("SELECT COUNT(*) c FROM booking_perawatan")->fetch_assoc()["c"] ?? 0;
$totalAdopsi = $conn->query("SELECT COUNT(*) c FROM pengajuan_adopsi")->fetch_assoc()["c"] ?? 0;
$adopsiMenunggu = $conn->query("SELECT COUNT(*) c FROM pengajuan_adopsi WHERE status = 'Menunggu Tinjauan'")->fetch_assoc()["c"] ?? 0;
$totalKunjunganShelter = $conn->query("SELECT COUNT(*) c FROM kunjungan_shelter")->fetch_assoc()["c"] ?? 0;
$totalKunjunganAdopsi = $conn->query("SELECT COUNT(*) c FROM kunjungan")->fetch_assoc()["c"] ?? 0;
$totalKunjungan = $totalKunjunganShelter + $totalKunjunganAdopsi;
$kunjunganMenunggu = $conn->query("SELECT COUNT(*) c FROM kunjungan_shelter WHERE status = 'Menunggu Konfirmasi'")->fetch_assoc()["c"] ?? 0;
$kunjunganMenunggu += $conn->query("SELECT COUNT(*) c FROM kunjungan WHERE status = 'Menunggu Konfirmasi'")->fetch_assoc()["c"] ?? 0;
$totalKampanye = $conn->query("SELECT COUNT(*) c FROM kampanye_donasi")->fetch_assoc()["c"] ?? 0;
$totalDonasiDana = $conn->query("SELECT COALESCE(SUM(dana_terkumpul),0) s FROM kampanye_donasi")->fetch_assoc()["s"] ?? 0;
$targetDonasiDana = $conn->query("SELECT COALESCE(SUM(target_dana),0) s FROM kampanye_donasi")->fetch_assoc()["s"] ?? 0;
$hewanTersedia = $conn->query("SELECT COUNT(*) c FROM hewan WHERE status = 'Tersedia'")->fetch_assoc()["c"] ?? 0;
$bookingMenunggu = $conn->query("SELECT COUNT(*) c FROM booking_perawatan WHERE status = 'Menunggu Konfirmasi'")->fetch_assoc()["c"] ?? 0;
$recentBookings = $conn->query("SELECT b.*, p.nama AS nama_paket FROM booking_perawatan b LEFT JOIN paket_perawatan p ON b.paket_id = p.id ORDER BY b.id DESC LIMIT 5");
$topCampaigns = $conn->query("SELECT * FROM kampanye_donasi ORDER BY id DESC LIMIT 4");

$pageTitles = [
    "dashboard" => "Dashboard",
    "hewan" => "Kelola Hewan & Foto",
    "perawatan" => "Paket Perawatan",
    "booking" => "Booking Masuk",
    "donasi" => "Kampanye & Riwayat Donasi",
    "adopsi" => "Pengajuan Adopsi",
    "kunjungan" => "Kunjungan Shelter",
];
$currentTitle = $pageTitles[$tab] ?? "Dashboard";
$adminUser = $_SESSION["pawlie_admin_user"] ?? "admin";
?>
<!DOCTYPE html>
<html lang="id">
<head>
  <meta charset="UTF-8">
  <meta name="viewport" content="width=device-width, initial-scale=1.0">
  <title>Pawlie Admin — <?= htmlspecialchars($currentTitle) ?></title>
  <link href="https://cdn.jsdelivr.net/npm/bootstrap@5.3.3/dist/css/bootstrap.min.css" rel="stylesheet">
  <style>
    :root {
      --pawlie-navy: #16294a;
      --pawlie-orange: #f97316;
      --pawlie-orange-hover: #ea580c;
      --pawlie-bg: #f3f6fb;
    }
    body {
      background-color: var(--pawlie-bg);
      font-family: 'Segoe UI', system-ui, sans-serif;
      margin: 0;
    }
    .app-shell {
      display: flex;
      min-height: 100vh;
    }
    .sidebar-left {
      width: 260px;
      flex-shrink: 0;
      background-color: var(--pawlie-navy);
      color: #fff;
      display: flex;
      flex-direction: column;
      justify-content: space-between;
      padding: 24px 16px;
      position: sticky;
      top: 0;
      height: 100vh;
    }
    .sidebar-brand {
      padding: 0 8px 20px;
      border-bottom: 1px solid rgba(255, 255, 255, 0.12);
      margin-bottom: 18px;
    }
    .sidebar-menu {
      display: flex;
      flex-direction: column;
      gap: 6px;
    }
    .sidebar-link {
      display: flex;
      align-items: center;
      justify-content: space-between;
      padding: 12px 14px;
      border-radius: 12px;
      color: rgba(255, 255, 255, 0.8);
      text-decoration: none;
      font-weight: 600;
      font-size: 0.94rem;
      transition: all 0.15s ease;
    }
    .sidebar-link:hover {
      background-color: rgba(255, 255, 255, 0.08);
      color: #fff;
    }
    .sidebar-link.active {
      background-color: var(--pawlie-orange);
      color: #fff;
      box-shadow: 0 6px 16px rgba(249, 115, 22, 0.28);
    }
    .main-right {
      flex: 1;
      min-width: 0;
      display: flex;
      flex-direction: column;
    }
    .topbar-right {
      background-color: #fff;
      border-bottom: 1px solid #e5eaf2;
      padding: 16px 28px;
      display: flex;
      align-items: center;
      justify-content: space-between;
      gap: 16px;
      position: sticky;
      top: 0;
      z-index: 20;
    }
    .content-right {
      padding: 24px 28px 44px;
    }
    .btn-orange {
      background-color: var(--pawlie-orange);
      border-color: var(--pawlie-orange);
      color: #fff;
      font-weight: 600;
    }
    .btn-orange:hover {
      background-color: var(--pawlie-orange-hover);
      border-color: var(--pawlie-orange-hover);
      color: #fff;
    }
    .dash-banner {
      background: linear-gradient(120deg, #16294a 0%, #234275 100%);
      color: #fff;
      border-radius: 20px;
      padding: 22px 26px;
      box-shadow: 0 10px 24px rgba(22, 41, 74, 0.14);
    }
    .stat-icon-box {
      width: 44px;
      height: 44px;
      border-radius: 13px;
      display: flex;
      align-items: center;
      justify-content: center;
      font-weight: 700;
      font-size: 1.05rem;
      flex-shrink: 0;
    }
    .card-stat {
      border: none;
      border-radius: 18px;
      box-shadow: 0 4px 16px rgba(22, 41, 74, 0.06);
      background: #fff;
      padding: 22px 24px;
    }
    .card-main {
      border: none;
      border-radius: 18px;
      box-shadow: 0 4px 18px rgba(22, 41, 74, 0.05);
      background: #fff;
    }
    .pet-thumb {
      width: 58px;
      height: 58px;
      object-fit: cover;
      border-radius: 12px;
      background: #e2e8f0;
    }
    @media (max-width: 991.98px) {
      .app-shell {
        flex-direction: column;
      }
      .sidebar-left {
        width: 100%;
        height: auto;
        position: static;
        padding: 16px;
      }
      .sidebar-menu {
        flex-direction: row;
        flex-wrap: wrap;
      }
      .sidebar-link {
        flex: 1 1 46%;
        padding: 10px 12px;
        font-size: 0.86rem;
      }
      .topbar-right, .content-right {
        padding: 16px;
      }
    }
  </style>
</head>
<body>

<div class="app-shell">
  <!-- SIDEBAR KIRI -->
  <aside class="sidebar-left">
    <div>
      <div class="sidebar-brand">
        <div class="d-flex align-items-center justify-content-between mb-1">
          <span class="fw-bold fs-5">Pawlie Admin</span>
          <span class="badge bg-warning text-dark">db_pawlie</span>
        </div>
        <div class="small text-white-50">Shelter Pawlie Wonokromo, Surabaya</div>
      </div>

      <nav class="sidebar-menu">
        <a class="sidebar-link <?= $tab === 'dashboard' ? 'active' : '' ?>" href="?tab=dashboard">
          <span>Dashboard</span>
        </a>
        <a class="sidebar-link <?= $tab === 'hewan' ? 'active' : '' ?>" href="?tab=hewan">
          <span>Kelola Hewan & Foto</span>
        </a>
        <a class="sidebar-link <?= $tab === 'perawatan' ? 'active' : '' ?>" href="?tab=perawatan">
          <span>Paket Perawatan</span>
        </a>
        <a class="sidebar-link <?= $tab === 'booking' ? 'active' : '' ?>" href="?tab=booking">
          <span>Booking Masuk</span>
        </a>
        <a class="sidebar-link <?= $tab === 'adopsi' ? 'active' : '' ?>" href="?tab=adopsi">
          <span>Pengajuan Adopsi</span>
        </a>
        <a class="sidebar-link <?= $tab === 'kunjungan' ? 'active' : '' ?>" href="?tab=kunjungan">
          <span>Kunjungan Shelter</span>
        </a>
        <a class="sidebar-link <?= $tab === 'donasi' ? 'active' : '' ?>" href="?tab=donasi">
          <span>Kampanye & Donasi</span>
        </a>
      </nav>
    </div>

    <div class="pt-3 mt-4 border-top border-light border-opacity-10 d-none d-lg-block">
      <div class="small text-white-50 mb-2">Login sebagai: <strong class="text-white"><?= htmlspecialchars($adminUser) ?></strong></div>
      <a href="logout.php" class="btn btn-sm btn-outline-light w-100 rounded-pill">Logout</a>
    </div>
  </aside>

  <!-- KONTEN KANAN (MENGIKUTI MENU YANG DIPILIH) -->
  <div class="main-right">
    <header class="topbar-right">
      <div>
        <h4 class="fw-bold mb-0 text-dark"><?= htmlspecialchars($currentTitle) ?></h4>
        <div class="small text-muted">Manajemen data & operasional Shelter Pawlie</div>
      </div>
      <div class="d-flex align-items-center gap-2 d-lg-none">
        <a href="logout.php" class="btn btn-sm btn-outline-secondary rounded-pill px-3">Logout</a>
      </div>
    </header>

    <main class="content-right">
      <?php if ($msg): ?>
        <div class="alert alert-success alert-dismissible fade show rounded-4" role="alert">
          <?= htmlspecialchars($msg) ?>
          <button type="button" class="btn-close" data-bs-dismiss="alert"></button>
        </div>
      <?php endif; ?>
      <?php if ($err): ?>
        <div class="alert alert-danger alert-dismissible fade show rounded-4" role="alert">
          <?= htmlspecialchars($err) ?>
          <button type="button" class="btn-close" data-bs-dismiss="alert"></button>
        </div>
      <?php endif; ?>

      <?php if ($tab === 'dashboard'): ?>
        <?php $persenGlobal = $targetDonasiDana > 0 ? min(100, round(($totalDonasiDana / $targetDonasiDana) * 100)) : 0; ?>
        <div class="dash-banner mb-4 d-flex flex-column flex-lg-row align-items-lg-center justify-content-between gap-3">
          <div>
            <span class="badge bg-warning text-dark mb-2">Ringkasan Operasional</span>
            <h5 class="fw-bold mb-1">Selamat datang kembali, <?= htmlspecialchars($adminUser) ?></h5>
            <p class="mb-0 text-white-50 small">Pantau ketersediaan hewan shelter, jadwal perawatan masuk, dan progres donasi secara langsung.</p>
          </div>
          <div class="d-flex flex-wrap gap-2">
            <a href="?tab=hewan" class="btn btn-orange rounded-pill px-3 py-2 small">+ Kelola Hewan</a>
            <a href="?tab=booking" class="btn btn-outline-light rounded-pill px-3 py-2 small">Cek Booking</a>
            <a href="?tab=donasi" class="btn btn-outline-light rounded-pill px-3 py-2 small">Kelola Donasi</a>
          </div>
        </div>

        <div class="row g-3 mb-4">
          <div class="col-6 col-xl-3">
            <div class="card card-stat h-100">
              <div class="d-flex align-items-start justify-content-between gap-2 mb-2">
                <div>
                  <div class="text-muted small fw-semibold">Total Hewan</div>
                  <div class="fs-2 fw-bold text-primary mt-1"><?= $totalHewan ?></div>
                </div>
                <div class="stat-icon-box bg-primary bg-opacity-10 text-primary">HW</div>
              </div>
              <div class="small text-muted"><?= $hewanTersedia ?> tersedia untuk diadopsi</div>
            </div>
          </div>
          <div class="col-6 col-xl-3">
            <div class="card card-stat h-100">
              <div class="d-flex align-items-start justify-content-between gap-2 mb-2">
                <div>
                  <div class="text-muted small fw-semibold">Pengajuan Adopsi</div>
                  <div class="fs-2 fw-bold text-info mt-1"><?= $totalAdopsi ?></div>
                </div>
                <div class="stat-icon-box bg-info bg-opacity-10 text-info">AD</div>
              </div>
              <a class="small text-muted text-decoration-none" href="?tab=adopsi"><?= $adopsiMenunggu ?> menunggu tinjauan · Kelola</a>
            </div>
          </div>
          <div class="col-6 col-xl-3">
            <div class="card card-stat h-100">
              <div class="d-flex align-items-start justify-content-between gap-2 mb-2">
                <div>
                  <div class="text-muted small fw-semibold">Jadwal Kunjungan</div>
                  <div class="fs-2 fw-bold text-warning mt-1"><?= $totalKunjungan ?></div>
                </div>
                <div class="stat-icon-box bg-warning bg-opacity-10 text-warning">KJ</div>
              </div>
              <a class="small text-muted text-decoration-none" href="?tab=kunjungan"><?= $kunjunganMenunggu ?> menunggu konfirmasi · Kelola</a>
            </div>
          </div>
          <div class="col-6 col-xl-3">
            <div class="card card-stat h-100">
              <div class="d-flex align-items-start justify-content-between gap-2 mb-2">
                <div>
                  <div class="text-muted small fw-semibold">Booking Perawatan</div>
                  <div class="fs-2 fw-bold text-dark mt-1"><?= $totalBooking ?></div>
                </div>
                <div class="stat-icon-box bg-dark bg-opacity-10 text-dark">BK</div>
              </div>
              <div class="small text-muted"><?= $bookingMenunggu ?> menunggu konfirmasi</div>
            </div>
          </div>
          <div class="col-6 col-xl-3">
            <div class="card card-stat h-100">
              <div class="d-flex align-items-start justify-content-between gap-2 mb-2">
                <div>
                  <div class="text-muted small fw-semibold">Kampanye Donasi</div>
                  <div class="fs-2 fw-bold text-success mt-1"><?= $totalKampanye ?></div>
                </div>
                <div class="stat-icon-box bg-success bg-opacity-10 text-success">KP</div>
              </div>
              <div class="small text-muted">Program penggalangan dana aktif</div>
            </div>
          </div>
          <div class="col-6 col-xl-3">
            <div class="card card-stat h-100">
              <div class="d-flex align-items-start justify-content-between gap-2 mb-2">
                <div>
                  <div class="text-muted small fw-semibold">Dana Donasi Terkumpul</div>
                  <div class="fs-4 fw-bold text-warning mt-1"><?= formatRupiah($totalDonasiDana) ?></div>
                </div>
                <div class="stat-icon-box bg-warning bg-opacity-25 text-warning">DN</div>
              </div>
              <div class="small text-muted"><?= $persenGlobal ?>% dari total target dana</div>
            </div>
          </div>
        </div>

        <div class="row g-4">
          <div class="col-xl-7">
            <div class="card card-main p-4 h-100">
              <div class="d-flex align-items-center justify-content-between mb-3">
                <h6 class="fw-bold mb-0">Booking Perawatan Terbaru</h6>
                <a href="?tab=booking" class="small text-decoration-none fw-semibold">Lihat semua</a>
              </div>
              <div class="table-responsive">
                <table class="table table-sm align-middle mb-0">
                  <thead class="table-light">
                    <tr>
                      <th>Hewan</th>
                      <th>Paket</th>
                      <th>Jadwal</th>
                      <th>Status</th>
                    </tr>
                  </thead>
                  <tbody>
                    <?php if ($recentBookings && $recentBookings->num_rows > 0): ?>
                      <?php while ($rb = $recentBookings->fetch_assoc()): ?>
                        <tr>
                          <td class="fw-semibold"><?= htmlspecialchars($rb["nama_hewan"]) ?></td>
                          <td class="small"><?= htmlspecialchars($rb["nama_paket"] ?? "-") ?></td>
                          <td class="small text-muted"><?= htmlspecialchars($rb["tanggal_perawatan"]) ?></td>
                          <td><span class="badge bg-light text-dark border"><?= htmlspecialchars($rb["status"]) ?></span></td>
                        </tr>
                      <?php endwhile; ?>
                    <?php else: ?>
                      <tr>
                        <td colspan="4" class="text-center text-muted small py-3">Belum ada booking perawatan masuk.</td>
                      </tr>
                    <?php endif; ?>
                  </tbody>
                </table>
              </div>
            </div>
          </div>

          <div class="col-xl-5">
            <div class="card card-main p-4 h-100">
              <div class="d-flex align-items-center justify-content-between mb-3">
                <h6 class="fw-bold mb-0">Progres Kampanye Donasi</h6>
                <a href="?tab=donasi" class="small text-decoration-none fw-semibold">Kelola</a>
              </div>
              <div class="d-flex flex-column gap-3">
                <?php if ($topCampaigns && $topCampaigns->num_rows > 0): ?>
                  <?php while ($tc = $topCampaigns->fetch_assoc()):
                    $pCamp = $tc["target_dana"] > 0 ? min(100, round(($tc["dana_terkumpul"] / $tc["target_dana"]) * 100)) : 0;
                  ?>
                    <div>
                      <div class="d-flex justify-content-between small mb-1">
                        <span class="fw-semibold text-dark"><?= htmlspecialchars($tc["judul"]) ?></span>
                        <span class="text-muted"><?= $pCamp ?>%</span>
                      </div>
                      <div class="progress" style="height: 7px; border-radius: 99px;">
                        <div class="progress-bar bg-warning" style="width: <?= $pCamp ?>%"></div>
                      </div>
                      <div class="small text-muted mt-1"><?= formatRupiah($tc["dana_terkumpul"]) ?> / <?= formatRupiah($tc["target_dana"]) ?></div>
                    </div>
                  <?php endwhile; ?>
                <?php else: ?>
                  <div class="text-center text-muted small py-3">Belum ada kampanye donasi.</div>
                <?php endif; ?>
              </div>
            </div>
          </div>
        </div>

      <?php elseif ($tab === 'hewan'): ?>
        <div class="row g-4">
          <div class="col-xl-4">
            <div class="card card-main p-4">
              <h5 class="fw-bold mb-3">Tambah Hewan Baru</h5>
              <form method="POST" enctype="multipart/form-data">
                <input type="hidden" name="action" value="tambah_hewan">
                <div class="mb-2">
                  <label class="form-label small fw-semibold">Nama Hewan</label>
                  <input type="text" name="nama" class="form-control" placeholder="Contoh: Milo" required>
                </div>
                <div class="row g-2 mb-2">
                  <div class="col-6">
                    <label class="form-label small fw-semibold">Kategori</label>
                    <select name="kategori" class="form-select">
                      <option value="Anjing">Anjing</option>
                      <option value="Kucing">Kucing</option>
                    </select>
                  </div>
                  <div class="col-6">
                    <label class="form-label small fw-semibold">Jenis Kelamin</label>
                    <select name="jenis_kelamin" class="form-select">
                      <option value="Jantan">Jantan</option>
                      <option value="Betina">Betina</option>
                    </select>
                  </div>
                </div>
                <div class="row g-2 mb-2">
                  <div class="col-6">
                    <label class="form-label small fw-semibold">Ras</label>
                    <input type="text" name="ras" class="form-control" placeholder="Golden / Persia" required>
                  </div>
                  <div class="col-6">
                    <label class="form-label small fw-semibold">Usia</label>
                    <input type="text" name="usia" class="form-control" placeholder="1.5 Tahun" required>
                  </div>
                </div>
                <div class="mb-2">
                  <label class="form-label small fw-semibold">Upload Foto (JPG/PNG/WEBP)</label>
                  <input type="file" name="foto" accept=".jpg,.jpeg,.png,.webp" class="form-control">
                </div>
                <div class="d-flex gap-3 my-2">
                  <div class="form-check">
                    <input class="form-check-input" type="checkbox" name="sudah_vaksin" id="chkVaksin" checked>
                    <label class="form-check-label small" for="chkVaksin">Sudah Vaksin</label>
                  </div>
                  <div class="form-check">
                    <input class="form-check-input" type="checkbox" name="sudah_steril" id="chkSteril">
                    <label class="form-check-label small" for="chkSteril">Sudah Steril</label>
                  </div>
                </div>
                <div class="mb-2">
                  <label class="form-label small fw-semibold">Status</label>
                  <select name="status" class="form-select">
                    <option value="Tersedia">Tersedia</option>
                    <option value="Teradopsi">Teradopsi</option>
                  </select>
                </div>
                <div class="mb-3">
                  <label class="form-label small fw-semibold">Deskripsi & Karakter</label>
                  <textarea name="deskripsi" rows="3" class="form-control" placeholder="Ceritakan karakter hewan..."></textarea>
                </div>
                <button type="submit" class="btn btn-orange w-100 rounded-pill py-2">Simpan Hewan</button>
              </form>
            </div>
          </div>

          <div class="col-xl-8">
            <div class="card card-main p-4">
              <h5 class="fw-bold mb-3">Daftar Hewan di Database (<?= $totalHewan ?>)</h5>
              <div class="table-responsive">
                <table class="table align-middle">
                  <thead class="table-light">
                    <tr>
                      <th>Foto</th>
                      <th>Info Hewan</th>
                      <th>Medis</th>
                      <th>Update Foto / Status</th>
                      <th>Aksi</th>
                    </tr>
                  </thead>
                  <tbody>
                    <?php
                    $resHewan = $conn->query("SELECT * FROM hewan ORDER BY id DESC");
                    while ($h = $resHewan->fetch_assoc()):
                      $fotoUrl = getFotoUrl($h["foto"] ?? "");
                    ?>
                    <tr>
                      <td>
                        <?php if ($fotoUrl): ?>
                          <img src="<?= htmlspecialchars($fotoUrl) ?>" class="pet-thumb" alt="foto">
                        <?php else: ?>
                          <div class="pet-thumb d-flex align-items-center justify-content-center text-muted small">No Img</div>
                        <?php endif; ?>
                      </td>
                      <td>
                        <div class="fw-bold"><?= htmlspecialchars($h["nama"]) ?> <span class="badge bg-light text-dark"><?= htmlspecialchars($h["kategori"]) ?></span></div>
                        <div class="small text-muted"><?= htmlspecialchars($h["ras"]) ?> • <?= htmlspecialchars($h["usia"]) ?> • <?= htmlspecialchars($h["jenis_kelamin"]) ?></div>
                      </td>
                      <td class="small">
                        <div><?= !empty($h["sudah_vaksin"]) ? "Vaksin: Ya" : "Vaksin: Belum" ?></div>
                        <div><?= !empty($h["sudah_steril"]) ? "Steril: Ya" : "Steril: Belum" ?></div>
                      </td>
                      <td>
                        <form method="POST" enctype="multipart/form-data" class="d-flex flex-column gap-1">
                          <input type="hidden" name="action" value="update_hewan">
                          <input type="hidden" name="id" value="<?= $h["id"] ?>">
                          <input type="hidden" name="foto_lama" value="<?= htmlspecialchars($h["foto"] ?? "") ?>">
                          <select name="status" class="form-select form-select-sm">
                            <option value="Tersedia" <?= $h["status"] === "Tersedia" ? "selected" : "" ?>>Tersedia</option>
                            <option value="Teradopsi" <?= $h["status"] === "Teradopsi" ? "selected" : "" ?>>Teradopsi</option>
                          </select>
                          <input type="file" name="foto" accept=".jpg,.jpeg,.png,.webp" class="form-control form-control-sm">
                          <button type="submit" class="btn btn-sm btn-outline-primary">Update</button>
                        </form>
                      </td>
                      <td>
                        <?php
                          $hewanPayload = htmlspecialchars(json_encode([
                            "id" => (int)$h["id"],
                            "nama" => (string)($h["nama"] ?? ""),
                            "kategori" => (string)($h["kategori"] ?? "Anjing"),
                            "jenis_kelamin" => (string)($h["jenis_kelamin"] ?? "Jantan"),
                            "ras" => (string)($h["ras"] ?? ""),
                            "usia" => (string)($h["usia"] ?? ""),
                            "sudah_vaksin" => !empty($h["sudah_vaksin"]),
                            "sudah_steril" => !empty($h["sudah_steril"]),
                            "deskripsi" => (string)($h["deskripsi"] ?? ""),
                            "foto" => (string)($h["foto"] ?? ""),
                            "status" => (string)($h["status"] ?? "Tersedia"),
                          ], JSON_UNESCAPED_UNICODE), ENT_QUOTES, "UTF-8");
                        ?>
                        <div class="d-flex flex-column gap-1">
                          <button type="button" class="btn btn-sm btn-outline-dark" onclick='openEditHewanModal(<?= $hewanPayload ?>)'>Edit</button>
                          <form method="POST" onsubmit="return confirm('Hapus hewan ini?');">
                            <input type="hidden" name="action" value="hapus_hewan">
                            <input type="hidden" name="id" value="<?= $h["id"] ?>">
                            <button type="submit" class="btn btn-sm btn-outline-danger w-100">Hapus</button>
                          </form>
                        </div>
                      </td>
                    </tr>
                    <?php endwhile; ?>
                  </tbody>
                </table>
              </div>
            </div>
          </div>
        </div>

      <?php elseif ($tab === 'perawatan'): ?>
        <div class="row g-4">
          <div class="col-xl-4">
            <div class="card card-main p-4">
              <h5 class="fw-bold mb-3">Tambah Paket Perawatan</h5>
              <form method="POST">
                <input type="hidden" name="action" value="tambah_paket">
                <div class="mb-2">
                  <label class="form-label small fw-semibold">Nama Paket</label>
                  <input type="text" name="nama" class="form-control" placeholder="Contoh: Grooming Kutu Kucing" required>
                </div>
                <div class="row g-2 mb-2">
                  <div class="col-6">
                    <label class="form-label small fw-semibold">Kategori</label>
                    <select name="kategori" class="form-select">
                      <option value="Anjing">Anjing</option>
                      <option value="Kucing">Kucing</option>
                    </select>
                  </div>
                  <div class="col-6">
                    <label class="form-label small fw-semibold">Durasi</label>
                    <input type="text" name="durasi" class="form-control" value="60 Menit" required>
                  </div>
                </div>
                <div class="mb-2">
                  <label class="form-label small fw-semibold">Harga (Rp)</label>
                  <input type="number" name="harga" class="form-control" placeholder="85000" required>
                </div>
                <div class="mb-2">
                  <label class="form-label small fw-semibold">Deskripsi Singkat</label>
                  <textarea name="deskripsi" rows="2" class="form-control" required></textarea>
                </div>
                <div class="mb-3">
                  <label class="form-label small fw-semibold">Rincian Layanan (1 baris = 1 poin)</label>
                  <textarea name="rincian" rows="4" class="form-control" placeholder="Mandi sampo anti kutu&#10;Potong kuku&#10;Pembersihan telinga" required></textarea>
                </div>
                <button type="submit" class="btn btn-orange w-100 rounded-pill py-2">Simpan Paket</button>
              </form>
            </div>
          </div>

          <div class="col-xl-8">
            <div class="card card-main p-4">
              <h5 class="fw-bold mb-3">Daftar Paket Perawatan</h5>
              <div class="table-responsive">
                <table class="table align-middle">
                  <thead class="table-light">
                    <tr>
                      <th>Paket</th>
                      <th>Kategori</th>
                      <th>Harga</th>
                      <th>Aksi</th>
                    </tr>
                  </thead>
                  <tbody>
                    <?php
                    $resPaket = $conn->query("SELECT * FROM paket_perawatan ORDER BY id DESC");
                    while ($p = $resPaket->fetch_assoc()):
                    ?>
                    <tr>
                      <td>
                        <div class="fw-bold"><?= htmlspecialchars($p["nama"]) ?></div>
                        <div class="small text-muted"><?= htmlspecialchars($p["durasi"]) ?> • <?= htmlspecialchars($p["deskripsi"]) ?></div>
                      </td>
                      <td><span class="badge bg-info text-dark"><?= htmlspecialchars($p["kategori"]) ?></span></td>
                      <td class="fw-bold text-nowrap"><?= formatRupiah($p["harga"]) ?></td>
                      <td>
                        <form method="POST" onsubmit="return confirm('Hapus paket ini?');">
                          <input type="hidden" name="action" value="hapus_paket">
                          <input type="hidden" name="id" value="<?= $p["id"] ?>">
                          <button type="submit" class="btn btn-sm btn-outline-danger">Hapus</button>
                        </form>
                      </td>
                    </tr>
                    <?php endwhile; ?>
                  </tbody>
                </table>
              </div>
            </div>
          </div>
        </div>

      <?php elseif ($tab === 'booking'): ?>
        <div class="card card-main p-4">
          <h5 class="fw-bold mb-3">Daftar Booking Perawatan Masuk</h5>
          <div class="table-responsive">
            <table class="table align-middle">
              <thead class="table-light">
                <tr>
                  <th>ID</th>
                  <th>Akun Pengguna</th>
                  <th>Paket</th>
                  <th>Hewan</th>
                  <th>Jadwal</th>
                  <th>Pembayaran</th>
                  <th>Status</th>
                </tr>
              </thead>
              <tbody>
                <?php
                $resBook = $conn->query("SELECT b.*, p.nama AS nama_paket, u.nama_lengkap, u.email FROM booking_perawatan b LEFT JOIN paket_perawatan p ON b.paket_id = p.id LEFT JOIN users u ON u.id = b.user_id ORDER BY b.id DESC");
                while ($b = $resBook->fetch_assoc()):
                ?>
                <tr>
                  <td>#<?= $b["id"] ?></td>
                  <td class="small">
                    <div class="fw-semibold"><?= htmlspecialchars($b["nama_lengkap"] ?? "Pengguna tamu") ?></div>
                    <div class="text-muted"><?= htmlspecialchars($b["email"] ?? "-") ?></div>
                  </td>
                  <td class="fw-semibold"><?= htmlspecialchars($b["nama_paket"] ?? "-") ?></td>
                  <td>
                    <div class="fw-bold"><?= htmlspecialchars($b["nama_hewan"]) ?></div>
                    <div class="small text-muted"><?= htmlspecialchars($b["catatan"] ?: "-") ?></div>
                  </td>
                  <td class="small">
                    <div><?= htmlspecialchars($b["tanggal_perawatan"]) ?></div>
                    <div class="text-muted"><?= htmlspecialchars($b["sesi_jam"]) ?></div>
                  </td>
                  <td class="small">
                    <div class="fw-bold"><?= formatRupiah($b["total_bayar"]) ?></div>
                    <div class="text-muted"><?= htmlspecialchars($b["metode_pembayaran"]) ?></div>
                    <span class="badge text-bg-<?= ($b["status_pembayaran"] ?? "") === "Lunas" ? "success" : "warning" ?>">
                      <?= htmlspecialchars($b["status_pembayaran"] ?? "Menunggu Pembayaran") ?>
                    </span>
                    <?php if (!empty($b["invoice_number"])): ?>
                      <div class="text-muted">Invoice: <?= htmlspecialchars($b["invoice_number"]) ?></div>
                    <?php endif; ?>
                  </td>
                  <td>
                    <form method="POST" class="d-flex gap-1">
                      <input type="hidden" name="action" value="update_booking">
                      <input type="hidden" name="id" value="<?= $b["id"] ?>">
                      <select name="status" class="form-select form-select-sm">
                        <option value="Menunggu Konfirmasi" <?= $b["status"] === "Menunggu Konfirmasi" ? "selected" : "" ?>>Menunggu Konfirmasi</option>
                        <option value="Dikonfirmasi" <?= $b["status"] === "Dikonfirmasi" ? "selected" : "" ?>>Dikonfirmasi</option>
                        <option value="Selesai" <?= $b["status"] === "Selesai" ? "selected" : "" ?>>Selesai</option>
                      </select>
                      <button type="submit" class="btn btn-sm btn-primary">Simpan</button>
                    </form>
                  </td>
                </tr>
                <?php endwhile; ?>
              </tbody>
            </table>
          </div>
        </div>

      <?php elseif ($tab === 'adopsi'): ?>
        <div class="card card-main p-4 mb-4">
          <h5 class="fw-bold mb-2">Catat adopsi langsung di shelter</h5>
          <p class="text-muted small">Gunakan untuk adopsi yang terjadi langsung tanpa pengajuan online. Hewan akan ditandai teradopsi setelah dicatat.</p>
          <?php $availablePets = $conn->query("SELECT id, nama FROM hewan WHERE status = 'Tersedia' ORDER BY nama"); ?>
          <?php if (!$availablePets): ?>
            <div class="text-danger">Gagal memuat daftar hewan: <?= htmlspecialchars($conn->error) ?></div>
          <?php elseif ($availablePets->num_rows === 0): ?>
            <div class="text-muted">Tidak ada hewan tersedia untuk dicatat.</div>
          <?php else: ?>
            <form method="POST" class="row g-2 align-items-end">
              <input type="hidden" name="action" value="record_direct_adoption">
              <div class="col-md-3">
                <label class="form-label small" for="direct-adoption-pet">Hewan</label>
                <select id="direct-adoption-pet" name="hewan_id" class="form-select" required>
                  <?php while ($availablePet = $availablePets->fetch_assoc()): ?>
                    <option value="<?= (int)$availablePet["id"] ?>"><?= htmlspecialchars($availablePet["nama"]) ?></option>
                  <?php endwhile; ?>
                </select>
              </div>
              <div class="col-md-3">
                <label class="form-label small">Nama pengadopsi</label>
                <input type="text" name="nama_pengadopsi" maxlength="100" class="form-control" required>
              </div>
              <div class="col-md-3">
                <label class="form-label small">Nomor WhatsApp</label>
                <input type="tel" name="no_whatsapp" maxlength="20" class="form-control" required>
              </div>
              <div class="col-md-3">
                <label class="form-label small">Catatan (opsional)</label>
                <input type="text" name="catatan" maxlength="5000" class="form-control">
              </div>
              <div class="col-12">
                <button type="submit" class="btn btn-primary">Catat adopsi langsung</button>
              </div>
            </form>
          <?php endif; ?>
        </div>
        <div class="card card-main p-4">
          <h5 class="fw-bold mb-3">Pengajuan Adopsi dari Pengguna</h5>
          <p class="text-muted small">Pemohon memilih metode serah terima dan mengisi alamat pengiriman. Admin meninjau pengajuan, mengonfirmasi ongkir, lalu menentukan tanggal serta sesi serah terima.</p>
          <div class="table-responsive">
            <table class="table align-middle">
              <thead class="table-light">
                <tr>
                  <th>ID / Tanggal</th>
                  <th>Pemohon</th>
                  <th>Hewan & Kunjungan</th>
                  <th>Profil & Alasan</th>
                  <th>Pilihan & Jadwal Serah Terima</th>
                  <th>Keputusan Admin</th>
                </tr>
              </thead>
              <tbody>
                <?php
                $resAdopsi = $conn->query(
                    "SELECT pa.*, u.nama_lengkap, u.email, u.no_whatsapp, h.nama AS nama_hewan,
                            k.tanggal_kunjungan, k.sesi_jam
                     FROM pengajuan_adopsi pa
                     LEFT JOIN users u ON u.id = pa.user_id
                     LEFT JOIN hewan h ON h.id = pa.hewan_id
                     LEFT JOIN kunjungan k ON k.id = pa.kunjungan_id
                     ORDER BY pa.created_at DESC, pa.id DESC"
                );
                ?>
                <?php if (!$resAdopsi): ?>
                  <tr><td colspan="6" class="text-center text-danger py-4">Gagal memuat pengajuan adopsi: <?= htmlspecialchars($conn->error) ?></td></tr>
                <?php elseif ($resAdopsi->num_rows > 0): ?>
                  <?php while ($a = $resAdopsi->fetch_assoc()): ?>
                    <tr>
                      <td class="small text-nowrap">
                        <div class="fw-bold">#<?= (int)$a["id"] ?></div>
                        <div class="text-muted"><?= htmlspecialchars($a["created_at"] ?? "-") ?></div>
                      </td>
                      <td class="small">
                        <div class="fw-semibold"><?= htmlspecialchars($a["nama_lengkap"] ?? "Akun tidak ditemukan") ?></div>
                        <div><?= htmlspecialchars($a["email"] ?? "-") ?></div>
                        <div class="text-muted"><?= htmlspecialchars($a["no_whatsapp"] ?? "-") ?></div>
                      </td>
                      <td class="small">
                        <div class="fw-semibold"><?= htmlspecialchars($a["nama_hewan"] ?? "Hewan tidak ditemukan") ?></div>
                        <?php if (!empty($a["kunjungan_id"])): ?>
                          <div>Kunjungan selesai: <?= htmlspecialchars($a["tanggal_kunjungan"] ?? "-") ?></div>
                          <div class="text-muted"><?= htmlspecialchars($a["sesi_jam"] ?? "-") ?></div>
                        <?php else: ?>
                          <div class="text-muted">Pengajuan online; kunjungan shelter opsional</div>
                        <?php endif; ?>
                      </td>
                      <td class="small" style="min-width: 190px;">
                        <div><strong>Tempat tinggal:</strong> <?= htmlspecialchars($a["status_tempat_tinggal"] ?? "-") ?></div>
                        <div><strong>Pengalaman:</strong> <?= htmlspecialchars($a["pengalaman_memelihara"] ?? "-") ?></div>
                        <div><strong>Persetujuan penghuni:</strong> <?= !empty($a["persetujuan_penghuni"]) ? "Ya" : "Tidak" ?></div>
                        <div class="text-muted text-break"><?= nl2br(htmlspecialchars($a["alasan_adopsi"] ?? "-")) ?></div>
                        <?php if (!empty($a["ktp_file_token"])): ?>
                          <a class="btn btn-sm btn-outline-primary mt-2" href="serve_adoption_document.php?application_id=<?= (int)$a["id"] ?>" target="_blank" rel="noopener">Lihat KTP</a>
                        <?php else: ?>
                          <div class="text-muted mt-2">Dokumen KTP tidak tersedia</div>
                        <?php endif; ?>
                      </td>
                      <td class="small" style="min-width: 170px;">
                        <div><strong>Pilihan pemohon:</strong> <?= htmlspecialchars($a["metode_serah_terima"] ?? "Belum dipilih") ?></div>
                        <?php if (empty($a["metode_serah_terima"])): ?>
                          <div class="text-warning">Pemohon perlu melengkapi pilihan serah terima di halaman Proses Adopsi sebelum pengajuan disetujui.</div>
                        <?php endif; ?>
                        <?php if (($a["metode_serah_terima"] ?? "") === "Diantar ke Rumah" && empty($a["alamat_pengantaran"])): ?>
                          <div class="text-danger">Alamat pengiriman belum diisi pemohon.</div>
                        <?php endif; ?>
                        <?php if (!empty($a["tanggal_serah_terima"])): ?>
                          <div><strong>Jadwal admin:</strong> <?= htmlspecialchars($a["tanggal_serah_terima"]) ?> · <?= htmlspecialchars($a["sesi_serah_terima"] ?? "-") ?></div>
                        <?php endif; ?>
                        <?php if (!empty($a["alamat_pengantaran"])): ?>
                          <div class="text-muted text-break"><strong>Alamat dari pemohon:</strong> <?= nl2br(htmlspecialchars($a["alamat_pengantaran"])) ?></div>
                        <?php endif; ?>
                        <?php if ((int)($a["ongkir"] ?? 0) > 0): ?>
                          <div>Ongkir: <?= formatRupiah($a["ongkir"]) ?> · <?= htmlspecialchars($a["metode_bayar_ongkir"] ?? "-") ?></div>
                        <?php endif; ?>
                      </td>
                      <td style="min-width: 280px;">
                        <form method="POST" class="d-grid gap-2">
                          <input type="hidden" name="action" value="update_adopsi">
                          <input type="hidden" name="id" value="<?= (int)$a["id"] ?>">
                          <select name="status" class="form-select form-select-sm">
                            <?php foreach (["Menunggu Tinjauan", "Disetujui", "Ditolak", "Selesai"] as $adopsiStatus): ?>
                              <option value="<?= htmlspecialchars($adopsiStatus) ?>" <?= ($a["status"] ?? "") === $adopsiStatus ? "selected" : "" ?>>
                                <?= htmlspecialchars($adopsiStatus) ?>
                              </option>
                            <?php endforeach; ?>
                          </select>
                          <input type="date" name="tanggal_serah_terima" class="form-control form-control-sm" value="<?= htmlspecialchars($a["tanggal_serah_terima"] ?? "") ?>" aria-label="Tanggal serah terima" title="Admin menentukan tanggal serah terima">
                          <input type="text" name="sesi_serah_terima" class="form-control form-control-sm" value="<?= htmlspecialchars($a["sesi_serah_terima"] ?? "") ?>" placeholder="Jam serah terima">
                          <?php if (($a["metode_serah_terima"] ?? "") === "Diantar ke Rumah"): ?>
                            <input type="number" min="0" name="ongkir" class="form-control form-control-sm" value="<?= (int)($a["ongkir"] ?? 0) ?>" placeholder="Konfirmasi ongkir (Rp)">
                          <?php else: ?>
                            <input type="hidden" name="ongkir" value="0">
                          <?php endif; ?>
                          <div class="small text-muted">
                            Pembayaran: <?= htmlspecialchars($a["status_pembayaran"] ?? "Belum Ditentukan") ?>
                            <?php if (!empty($a["invoice_number"])): ?>
                              · Invoice <?= htmlspecialchars($a["invoice_number"]) ?>
                            <?php endif; ?>
                            <?php if (!empty($a["nomor_sertifikat"])): ?>
                              · Sertifikat <?= htmlspecialchars($a["nomor_sertifikat"]) ?>
                            <?php endif; ?>
                          </div>
                          <textarea name="catatan_admin" class="form-control form-control-sm" rows="2" placeholder="Catatan untuk pemohon"><?= htmlspecialchars($a["catatan_admin"] ?? "") ?></textarea>
                          <button type="submit" class="btn btn-sm btn-primary">Simpan & Beri Notifikasi</button>
                        </form>
                      </td>
                    </tr>
                  <?php endwhile; ?>
                <?php else: ?>
                  <tr><td colspan="6" class="text-center text-muted py-4">Belum ada pengajuan adopsi dari pengguna.</td></tr>
                <?php endif; ?>
              </tbody>
            </table>
          </div>
        </div>

        <div class="card card-main p-4 mt-4">
          <h5 class="fw-bold mb-3">Riwayat adopsi langsung</h5>
          <div class="table-responsive">
            <table class="table align-middle">
              <thead class="table-light">
                <tr>
                  <th>Tanggal</th>
                  <th>Hewan</th>
                  <th>Pengadopsi</th>
                  <th>Kontak</th>
                  <th>Catatan</th>
                  <th>Dicatat oleh</th>
                </tr>
              </thead>
              <tbody>
                <?php $directAdoptions = $conn->query(
                    "SELECT da.*, h.nama AS nama_hewan
                     FROM adopsi_langsung da
                     LEFT JOIN hewan h ON h.id = da.hewan_id
                     ORDER BY da.created_at DESC, da.id DESC"
                ); ?>
                <?php if (!$directAdoptions): ?>
                  <tr><td colspan="6" class="text-center text-danger py-4">Gagal memuat riwayat: <?= htmlspecialchars($conn->error) ?></td></tr>
                <?php elseif ($directAdoptions->num_rows > 0): ?>
                  <?php while ($directAdoption = $directAdoptions->fetch_assoc()): ?>
                    <tr>
                      <td><?= htmlspecialchars($directAdoption["created_at"] ?? "-") ?></td>
                      <td><?= htmlspecialchars($directAdoption["nama_hewan"] ?? "Hewan tidak ditemukan") ?></td>
                      <td><?= htmlspecialchars($directAdoption["nama_pengadopsi"]) ?></td>
                      <td><?= htmlspecialchars($directAdoption["no_whatsapp"]) ?></td>
                      <td><?= nl2br(htmlspecialchars($directAdoption["catatan"] ?? "-")) ?></td>
                      <td><?= htmlspecialchars($directAdoption["dicatat_oleh"]) ?></td>
                    </tr>
                  <?php endwhile; ?>
                <?php else: ?>
                  <tr><td colspan="6" class="text-center text-muted py-4">Belum ada adopsi langsung yang dicatat.</td></tr>
                <?php endif; ?>
              </tbody>
            </table>
          </div>
        </div>

      <?php elseif ($tab === 'kunjungan'): ?>
        <div class="card card-main p-4 mb-4">
          <h5 class="fw-bold mb-3">Jadwal Kunjungan Shelter dari Aplikasi</h5>
          <div class="table-responsive">
            <table class="table align-middle">
              <thead class="table-light">
                <tr>
                  <th>ID</th>
                  <th>Pengunjung</th>
                  <th>Jenis / Hewan</th>
                  <th>Jadwal</th>
                  <th>Kontak & Catatan</th>
                  <th>Status</th>
                </tr>
              </thead>
              <tbody>
                <?php
                $resKunjungan = $conn->query(
                    "SELECT ks.*, u.nama_lengkap AS nama_akun, u.email
                     FROM kunjungan_shelter ks
                     LEFT JOIN users u ON u.id = ks.user_id
                     ORDER BY ks.created_at DESC, ks.id DESC"
                );
                ?>
                <?php if (!$resKunjungan): ?>
                  <tr><td colspan="6" class="text-center text-danger py-4">Gagal memuat jadwal kunjungan: <?= htmlspecialchars($conn->error) ?></td></tr>
                <?php elseif ($resKunjungan->num_rows > 0): ?>
                  <?php while ($k = $resKunjungan->fetch_assoc()): ?>
                    <tr>
                      <td class="small text-nowrap">
                        <div class="fw-bold">#<?= (int)$k["id"] ?></div>
                        <div class="text-muted"><?= htmlspecialchars($k["created_at"] ?? "-") ?></div>
                      </td>
                      <td class="small">
                        <div class="fw-semibold"><?= htmlspecialchars($k["nama_pengunjung"]) ?></div>
                        <div><?= htmlspecialchars($k["nama_akun"] ?? "Pengunjung") ?></div>
                        <div class="text-muted"><?= htmlspecialchars($k["email"] ?? "-") ?></div>
                      </td>
                      <td class="small">
                        <div class="fw-semibold"><?= htmlspecialchars($k["jenis_kunjungan"]) ?></div>
                        <div><?= htmlspecialchars($k["nama_hewan"]) ?></div>
                        <div class="text-muted"><?= (int)$k["jumlah_pengunjung"] ?> pengunjung</div>
                      </td>
                      <td class="small text-nowrap">
                        <div><?= htmlspecialchars($k["tanggal_kunjungan"]) ?></div>
                        <div class="text-muted"><?= htmlspecialchars($k["sesi_jam"]) ?></div>
                      </td>
                      <td class="small">
                        <div><?= htmlspecialchars($k["no_hp"]) ?></div>
                        <div class="text-muted text-break"><?= nl2br(htmlspecialchars($k["catatan"] ?: "-")) ?></div>
                      </td>
                      <td style="min-width: 210px;">
                        <form method="POST" class="d-grid gap-2">
                          <input type="hidden" name="action" value="update_kunjungan">
                          <input type="hidden" name="id" value="<?= (int)$k["id"] ?>">
                          <select name="status" class="form-select form-select-sm">
                            <?php foreach (["Menunggu Konfirmasi", "Dikonfirmasi", "Selesai", "Dibatalkan"] as $kunjunganStatus): ?>
                              <option value="<?= htmlspecialchars($kunjunganStatus) ?>" <?= ($k["status"] ?? "") === $kunjunganStatus ? "selected" : "" ?>>
                                <?= htmlspecialchars($kunjunganStatus) ?>
                              </option>
                            <?php endforeach; ?>
                          </select>
                          <button type="submit" class="btn btn-sm btn-primary">Simpan & Beri Notifikasi</button>
                        </form>
                      </td>
                    </tr>
                  <?php endwhile; ?>
                <?php else: ?>
                  <tr><td colspan="6" class="text-center text-muted py-4">Belum ada jadwal kunjungan shelter.</td></tr>
                <?php endif; ?>
              </tbody>
            </table>
          </div>
        </div>

        <div class="card card-main p-4">
          <h5 class="fw-bold mb-2">Riwayat survei adopsi lama</h5>
          <p class="text-muted small">Bagian ini hanya untuk meninjau atau menyelesaikan survei yang dibuat sebelum pengajuan adopsi online tersedia.</p>
          <div class="table-responsive">
            <table class="table align-middle">
              <thead class="table-light">
                <tr>
                  <th>ID</th>
                  <th>Pemohon</th>
                  <th>Hewan</th>
                  <th>Jadwal</th>
                  <th>Catatan</th>
                  <th>Status</th>
                </tr>
              </thead>
              <tbody>
                <?php
                $resSurvei = $conn->query(
                    "SELECT k.*, u.nama_lengkap, u.email, h.nama AS nama_hewan
                     FROM kunjungan k
                     LEFT JOIN users u ON u.id = k.user_id
                     LEFT JOIN hewan h ON h.id = k.hewan_id
                     ORDER BY k.created_at DESC, k.id DESC"
                );
                ?>
                <?php if (!$resSurvei): ?>
                  <tr><td colspan="6" class="text-center text-danger py-4">Gagal memuat survei adopsi: <?= htmlspecialchars($conn->error) ?></td></tr>
                <?php elseif ($resSurvei->num_rows > 0): ?>
                  <?php while ($s = $resSurvei->fetch_assoc()): ?>
                    <tr>
                      <td class="small text-nowrap">
                        <div class="fw-bold">#<?= (int)$s["id"] ?></div>
                        <div class="text-muted"><?= htmlspecialchars($s["created_at"] ?? "-") ?></div>
                      </td>
                      <td class="small">
                        <div class="fw-semibold"><?= htmlspecialchars($s["nama_lengkap"] ?? $s["nama_pengunjung"]) ?></div>
                        <div class="text-muted"><?= htmlspecialchars($s["email"] ?? "-") ?></div>
                      </td>
                      <td><?= htmlspecialchars($s["nama_hewan"] ?? "Hewan tidak ditemukan") ?></td>
                      <td class="small text-nowrap">
                        <div><?= htmlspecialchars($s["tanggal_kunjungan"]) ?></div>
                        <div class="text-muted"><?= htmlspecialchars($s["sesi_jam"]) ?></div>
                      </td>
                      <td class="small"><?= nl2br(htmlspecialchars($s["catatan"] ?? "-")) ?></td>
                      <td style="min-width: 220px;">
                        <form method="POST" class="d-grid gap-2">
                          <input type="hidden" name="action" value="update_kunjungan_adopsi">
                          <input type="hidden" name="id" value="<?= (int)$s["id"] ?>">
                          <select name="status" class="form-select form-select-sm">
                            <?php foreach (["Menunggu Konfirmasi", "Terkonfirmasi", "Selesai Berkunjung", "Ditolak"] as $surveiStatus): ?>
                              <option value="<?= htmlspecialchars($surveiStatus) ?>" <?= ($s["status"] ?? "") === $surveiStatus ? "selected" : "" ?>>
                                <?= htmlspecialchars($surveiStatus) ?>
                              </option>
                            <?php endforeach; ?>
                          </select>
                          <button type="submit" class="btn btn-sm btn-primary">Simpan & Beri Notifikasi</button>
                        </form>
                      </td>
                    </tr>
                  <?php endwhile; ?>
                <?php else: ?>
                  <tr><td colspan="6" class="text-center text-muted py-4">Belum ada jadwal survei adopsi.</td></tr>
                <?php endif; ?>
              </tbody>
            </table>
          </div>
        </div>

      <?php elseif ($tab === 'donasi'): ?>
        <div class="row g-4">
          <div class="col-xl-4">
            <div class="card card-main p-4">
              <h5 class="fw-bold mb-3">Tambah Kampanye Donasi</h5>
              <form method="POST">
                <input type="hidden" name="action" value="tambah_kampanye">
                <div class="mb-2">
                  <label class="form-label small fw-semibold">Judul Kampanye</label>
                  <input type="text" name="judul" class="form-control" placeholder="Contoh: Operasi Kucing Rescue" required>
                </div>
                <div class="mb-2">
                  <label class="form-label small fw-semibold">Kategori</label>
                  <input type="text" name="kategori" class="form-control" value="Kesehatan & Medis" required>
                </div>
                <div class="row g-2 mb-2">
                  <div class="col-6">
                    <label class="form-label small fw-semibold">Target Dana (Rp)</label>
                    <input type="number" name="target_dana" class="form-control" value="5000000" required>
                  </div>
                  <div class="col-6">
                    <label class="form-label small fw-semibold">Dana Awal (Rp)</label>
                    <input type="number" name="dana_terkumpul" class="form-control" value="0">
                  </div>
                </div>
                <div class="mb-2">
                  <label class="form-label small fw-semibold">Status</label>
                  <select name="status" class="form-select">
                    <option value="Aktif">Aktif</option>
                    <option value="Selesai">Selesai</option>
                  </select>
                </div>
                <div class="mb-3">
                  <label class="form-label small fw-semibold">Deskripsi Kampanye</label>
                  <textarea name="deskripsi" rows="3" class="form-control" required></textarea>
                </div>
                <button type="submit" class="btn btn-orange w-100 rounded-pill py-2">Simpan Kampanye</button>
              </form>
            </div>
          </div>

          <div class="col-xl-8">
            <div class="card card-main p-4 mb-4">
              <h5 class="fw-bold mb-3">Daftar Kampanye Donasi</h5>
              <div class="table-responsive">
                <table class="table align-middle">
                  <thead class="table-light">
                    <tr>
                      <th>Kampanye</th>
                      <th>Progres Dana</th>
                      <th>Aksi</th>
                    </tr>
                  </thead>
                  <tbody>
                    <?php
                    $resKamp = $conn->query("SELECT * FROM kampanye_donasi ORDER BY id DESC");
                    while ($k = $resKamp->fetch_assoc()):
                      $persen = $k["target_dana"] > 0 ? min(100, round(($k["dana_terkumpul"] / $k["target_dana"]) * 100)) : 0;
                    ?>
                    <tr>
                      <td>
                        <div class="fw-bold"><?= htmlspecialchars($k["judul"]) ?></div>
                        <div class="small text-muted"><?= htmlspecialchars($k["kategori"]) ?> • <?= htmlspecialchars($k["status"]) ?></div>
                      </td>
                      <td style="min-width: 210px;">
                        <div class="small fw-semibold"><?= formatRupiah($k["dana_terkumpul"]) ?> / <?= formatRupiah($k["target_dana"]) ?> (<?= $persen ?>%)</div>
                        <div class="progress mt-1" style="height: 6px;">
                          <div class="progress-bar bg-warning" style="width: <?= $persen ?>%"></div>
                        </div>
                      </td>
                      <td>
                        <form method="POST" onsubmit="return confirm('Hapus kampanye ini?');">
                          <input type="hidden" name="action" value="hapus_kampanye">
                          <input type="hidden" name="id" value="<?= $k["id"] ?>">
                          <button type="submit" class="btn btn-sm btn-outline-danger">Hapus</button>
                        </form>
                      </td>
                    </tr>
                    <?php endwhile; ?>
                  </tbody>
                </table>
              </div>
            </div>

            <div class="card card-main p-4">
              <h5 class="fw-bold mb-3">Riwayat Donasi Masuk</h5>
              <div class="table-responsive">
                <table class="table table-sm align-middle">
                  <thead class="table-light">
                    <tr>
                      <th>Donatur</th>
                      <th>Kampanye</th>
                      <th>Nominal</th>
                      <th>Metode</th>
                      <th>Status Bayar</th>
                    </tr>
                  </thead>
                  <tbody>
                    <?php
                    $resDon = $conn->query("SELECT d.*, k.judul AS judul_kampanye, u.nama_lengkap, u.email FROM donasi d LEFT JOIN kampanye_donasi k ON d.kampanye_id = k.id LEFT JOIN users u ON u.id = d.user_id ORDER BY d.id DESC LIMIT 20");
                    while ($d = $resDon->fetch_assoc()):
                    ?>
                    <tr>
                      <td>
                        <div class="fw-semibold"><?= htmlspecialchars($d["nama_donatur"]) ?></div>
                        <div class="small text-muted"><?= htmlspecialchars($d["email"] ?? "Donatur tamu") ?></div>
                        <div class="small text-muted"><?= htmlspecialchars($d["pesan"] ?: "-") ?></div>
                      </td>
                      <td class="small"><?= htmlspecialchars($d["judul_kampanye"] ?? "-") ?></td>
                      <td class="fw-bold text-success"><?= formatRupiah($d["nominal"]) ?></td>
                      <td class="small"><?= htmlspecialchars($d["metode_pembayaran"]) ?></td>
                      <td>
                        <span class="badge text-bg-<?= ($d["status_pembayaran"] ?? "") === "Lunas" ? "success" : "warning" ?>"><?= htmlspecialchars($d["status_pembayaran"] ?? "Menunggu Pembayaran") ?></span>
                        <?php if (!empty($d["invoice_number"])): ?>
                          <div class="small text-muted">Invoice: <?= htmlspecialchars($d["invoice_number"]) ?></div>
                        <?php endif; ?>
                      </td>
                    </tr>
                    <?php endwhile; ?>
                  </tbody>
                </table>
              </div>
            </div>
          </div>
        </div>
      <?php endif; ?>
    </main>
  </div>
</div>

<script src="https://cdn.jsdelivr.net/npm/bootstrap@5.3.3/dist/js/bootstrap.bundle.min.js"></script>
</body>
</html>