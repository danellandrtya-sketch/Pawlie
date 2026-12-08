<?php
require_once "config.php";

$tab = $_GET["tab"] ?? "hewan";
$msg = $_GET["msg"] ?? "";
$err = $_GET["err"] ?? "";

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
        $fotoBaru = $fotoLama;

        if (!empty($_FILES["foto"]["name"]) && $_FILES["foto"]["error"] === UPLOAD_ERR_OK) {
            $ext = strtolower(pathinfo($_FILES["foto"]["name"], PATHINFO_EXTENSION));
            $allowed = ["jpg", "jpeg", "png", "webp"];
            if (in_array($ext, $allowed)) {
                $fileName = "hewan_" . time() . "_" . rand(100, 999) . "." . $ext;
                $targetFile = "C:/laragon/www/pawlie/pawlie_api/uploads/hewan/" . $fileName;
                if (move_uploaded_file($_FILES["foto"]["tmp_name"], $targetFile)) {
                    $fotoBaru = "uploads/hewan/" . $fileName;
                }
            }
        }

        if ($id > 0) {
            $stmt = $conn->prepare("UPDATE hewan SET status = ?, foto = ? WHERE id = ?");
            $stmt->bind_param("ssi", $status, $fotoBaru, $id);
            $stmt->execute();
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
        $status = trim($_POST["status"] ?? "Dikonfirmasi");
        if ($id > 0) {
            $stmt = $conn->prepare("UPDATE booking_perawatan SET status = ? WHERE id = ?");
            $stmt->bind_param("si", $status, $id);
            $stmt->execute();
            header("Location: index.php?tab=booking&msg=" . urlencode("Status booking #$id diperbarui!"));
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
$totalKampanye = $conn->query("SELECT COUNT(*) c FROM kampanye_donasi")->fetch_assoc()["c"] ?? 0;
$totalDonasiDana = $conn->query("SELECT COALESCE(SUM(dana_terkumpul),0) s FROM kampanye_donasi")->fetch_assoc()["s"] ?? 0;
?>
<!DOCTYPE html>
<html lang="id">
<head>
  <meta charset="UTF-8">
  <meta name="viewport" content="width=device-width, initial-scale=1.0">
  <title>Pawlie Admin — Shelter Wonokromo</title>
  <link href="https://cdn.jsdelivr.net/npm/bootstrap@5.3.3/dist/css/bootstrap.min.css" rel="stylesheet">
  <style>
    body { background-color: #f3f6fb; font-family: 'Segoe UI', system-ui, sans-serif; }
    .navbar-pawlie { background-color: #16294a; }
    .btn-orange { background-color: #f97316; border-color: #f97316; color: #fff; font-weight: 600; }
    .btn-orange:hover { background-color: #ea580c; border-color: #ea580c; color: #fff; }
    .card-stat { border: none; border-radius: 16px; box-shadow: 0 4px 14px rgba(22, 41, 74, 0.06); }
    .card-main { border: none; border-radius: 18px; box-shadow: 0 4px 18px rgba(22, 41, 74, 0.06); }
    .nav-pills .nav-link { color: #16294a; font-weight: 600; border-radius: 12px; }
    .nav-pills .nav-link.active { background-color: #16294a; color: #fff; }
    .pet-thumb { width: 56px; height: 56px; object-fit: cover; border-radius: 12px; background: #e2e8f0; }
  </style>
</head>
<body>

<nav class="navbar navbar-dark navbar-pawlie py-3 mb-4">
  <div class="container">
    <span class="navbar-brand fw-bold d-flex align-items-center gap-2">
      <span>Pawlie Admin Panel</span>
      <span class="badge bg-warning text-dark">db_pawlie</span>
    </span>
    <span class="text-white-50 small">Shelter Pawlie Wonokromo, Surabaya</span>
  </div>
</nav>

<div class="container pb-5">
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

  <div class="row g-3 mb-4">
    <div class="col-6 col-md-3">
      <div class="card card-stat p-3">
        <div class="text-muted small fw-semibold">Total Hewan</div>
        <div class="fs-3 fw-bold text-primary"><?= $totalHewan ?></div>
      </div>
    </div>
    <div class="col-6 col-md-3">
      <div class="card card-stat p-3">
        <div class="text-muted small fw-semibold">Booking Perawatan</div>
        <div class="fs-3 fw-bold text-dark"><?= $totalBooking ?></div>
      </div>
    </div>
    <div class="col-6 col-md-3">
      <div class="card card-stat p-3">
        <div class="text-muted small fw-semibold">Kampanye Donasi</div>
        <div class="fs-3 fw-bold text-success"><?= $totalKampanye ?></div>
      </div>
    </div>
    <div class="col-6 col-md-3">
      <div class="card card-stat p-3">
        <div class="text-muted small fw-semibold">Dana Donasi Terkumpul</div>
        <div class="fs-5 fw-bold text-warning mt-1"><?= formatRupiah($totalDonasiDana) ?></div>
      </div>
    </div>
  </div>

  <ul class="nav nav-pills gap-2 mb-4">
    <li class="nav-item">
      <a class="nav-link <?= $tab === 'hewan' ? 'active' : '' ?>" href="?tab=hewan">Kelola Hewan & Foto</a>
    </li>
    <li class="nav-item">
      <a class="nav-link <?= $tab === 'perawatan' ? 'active' : '' ?>" href="?tab=perawatan">Paket Perawatan</a>
    </li>
    <li class="nav-item">
      <a class="nav-link <?= $tab === 'booking' ? 'active' : '' ?>" href="?tab=booking">Booking Masuk</a>
    </li>
    <li class="nav-item">
      <a class="nav-link <?= $tab === 'donasi' ? 'active' : '' ?>" href="?tab=donasi">Kampanye & Riwayat Donasi</a>
    </li>
  </ul>

  <?php if ($tab === 'hewan'): ?>
    <div class="row g-4">
      <div class="col-lg-4">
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
                <option value="Proses Adopsi">Proses Adopsi</option>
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

      <div class="col-lg-8">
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
                        <option value="Proses Adopsi" <?= $h["status"] === "Proses Adopsi" ? "selected" : "" ?>>Proses Adopsi</option>
                        <option value="Teradopsi" <?= $h["status"] === "Teradopsi" ? "selected" : "" ?>>Teradopsi</option>
                      </select>
                      <input type="file" name="foto" accept=".jpg,.jpeg,.png,.webp" class="form-control form-control-sm">
                      <button type="submit" class="btn btn-sm btn-outline-primary">Update</button>
                    </form>
                  </td>
                  <td>
                    <form method="POST" onsubmit="return confirm('Hapus hewan ini?');">
                      <input type="hidden" name="action" value="hapus_hewan">
                      <input type="hidden" name="id" value="<?= $h["id"] ?>">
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

  <?php elseif ($tab === 'perawatan'): ?>
    <div class="row g-4">
      <div class="col-lg-4">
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

      <div class="col-lg-8">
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
              <th>Paket</th>
              <th>Hewan</th>
              <th>Jadwal</th>
              <th>Pembayaran</th>
              <th>Status</th>
            </tr>
          </thead>
          <tbody>
            <?php
            $resBook = $conn->query("SELECT b.*, p.nama AS nama_paket FROM booking_perawatan b LEFT JOIN paket_perawatan p ON b.paket_id = p.id ORDER BY b.id DESC");
            while ($b = $resBook->fetch_assoc()):
            ?>
            <tr>
              <td>#<?= $b["id"] ?></td>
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

  <?php elseif ($tab === 'donasi'): ?>
    <div class="row g-4">
      <div class="col-lg-4">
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

      <div class="col-lg-8">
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
                </tr>
              </thead>
              <tbody>
                <?php
                $resDon = $conn->query("SELECT d.*, k.judul AS judul_kampanye FROM donasi d LEFT JOIN kampanye_donasi k ON d.kampanye_id = k.id ORDER BY d.id DESC LIMIT 20");
                while ($d = $resDon->fetch_assoc()):
                ?>
                <tr>
                  <td>
                    <div class="fw-semibold"><?= htmlspecialchars($d["nama_donatur"]) ?></div>
                    <div class="small text-muted"><?= htmlspecialchars($d["pesan"] ?: "-") ?></div>
                  </td>
                  <td class="small"><?= htmlspecialchars($d["judul_kampanye"] ?? "-") ?></td>
                  <td class="fw-bold text-success"><?= formatRupiah($d["nominal"]) ?></td>
                  <td class="small"><?= htmlspecialchars($d["metode_pembayaran"]) ?></td>
                </tr>
                <?php endwhile; ?>
              </tbody>
            </table>
          </div>
        </div>
      </div>
    </div>
  <?php endif; ?>
</div>

<script src="https://cdn.jsdelivr.net/npm/bootstrap@5.3.3/dist/js/bootstrap.bundle.min.js"></script>
</body>
</html>