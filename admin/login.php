<?php
require_once "config.php";

if (isAdminLoggedIn()) {
    header("Location: index.php");
    exit;
}

$errorMsg = "";
if ($_SERVER["REQUEST_METHOD"] === "POST") {
    $username = trim($_POST["username"] ?? "");
    $password = (string)($_POST["password"] ?? "");

    if (ADMIN_USERNAME !== "" &&
        ADMIN_PASSWORD_HASH !== "" &&
        hash_equals(ADMIN_USERNAME, $username) &&
        password_verify($password, ADMIN_PASSWORD_HASH)) {
        session_regenerate_id(true);
        $_SESSION["pawlie_admin_logged_in"] = true;
        $_SESSION["pawlie_admin_user"] = $username;
        header("Location: index.php");
        exit;
    } else {
        $errorMsg = "Username atau password salah. Silakan coba lagi.";
    }
}
?>
<!DOCTYPE html>
<html lang="id">
<head>
  <meta charset="UTF-8">
  <meta name="viewport" content="width=device-width, initial-scale=1.0">
  <title>Login Admin — Pawlie Shelter</title>
  <link href="https://cdn.jsdelivr.net/npm/bootstrap@5.3.3/dist/css/bootstrap.min.css" rel="stylesheet">
  <style>
    body {
      background: linear-gradient(135deg, #16294a 0%, #244376 100%);
      min-height: 100vh;
      display: flex;
      align-items: center;
      justify-content: center;
      font-family: 'Segoe UI', system-ui, sans-serif;
      padding: 16px;
    }
    .login-card {
      width: 100%;
      max-width: 400px;
      border: none;
      border-radius: 20px;
      box-shadow: 0 14px 36px rgba(0, 0, 0, 0.22);
    }
    .btn-orange {
      background-color: #f97316;
      border-color: #f97316;
      color: #fff;
      font-weight: 600;
    }
    .btn-orange:hover {
      background-color: #ea580c;
      border-color: #ea580c;
      color: #fff;
    }
  </style>
</head>
<body>

<div class="card login-card p-4 p-md-5 bg-white">
  <div class="text-center mb-4">
    <span class="badge bg-warning text-dark mb-2">Pawlie Admin Panel</span>
    <h4 class="fw-bold text-dark mb-1">Masuk ke Panel Admin</h4>
    <p class="text-muted small mb-0">Shelter Pawlie Wonokromo, Surabaya</p>
  </div>

  <?php if ($errorMsg !== ""): ?>
    <div class="alert alert-danger small rounded-3 py-2" role="alert">
      <?= htmlspecialchars($errorMsg) ?>
    </div>
  <?php endif; ?>

  <form method="POST" autocomplete="off">
    <div class="mb-3">
      <label class="form-label small fw-semibold">Username</label>
      <input type="text" name="username" class="form-control form-control-lg" placeholder="admin" required autofocus>
    </div>
    <div class="mb-4">
      <label class="form-label small fw-semibold">Password</label>
      <input type="password" name="password" class="form-control form-control-lg" placeholder="••••••••" required>
    </div>
    <button type="submit" class="btn btn-orange btn-lg w-100 rounded-pill">Masuk</button>
  </form>
</div>

</body>
</html>