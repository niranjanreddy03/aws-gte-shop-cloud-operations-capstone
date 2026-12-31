<?php
mysqli_report(MYSQLI_REPORT_ERROR | MYSQLI_REPORT_STRICT);
$config = require '/etc/gte-shop/db.php';
$products = []; $error = false;
try {
  $conn = mysqli_init();
  $conn->options(MYSQLI_OPT_CONNECT_TIMEOUT, 5);
  $conn->options(MYSQLI_OPT_SSL_VERIFY_SERVER_CERT, true);
  $conn->ssl_set(null, null, '/etc/gte-shop/rds-ca.pem',
    null, null);
  $conn->real_connect(
    $config['host'], $config['user'], $config['password'],
    $config['database'], 3306, null, MYSQLI_CLIENT_SSL
  );
  $result = $conn->query(
    "SELECT id, name, price FROM products ORDER BY id"
  );
  $products = $result->fetch_all(MYSQLI_ASSOC);
  $conn->close();
} catch (Throwable $e) {
  http_response_code(503);
  error_log("GTE-Shop DB error: " . $e->getMessage());
  $error = true;
}
?>
<!doctype html>
<html lang="en">
<head>
<meta charset="utf-8">
<title>GTE-Shop</title>
<style>
body{font-family:Arial,sans-serif;background:#f1f5f9;
margin:40px;color:#172554}
.product{background:#fff;padding:16px;margin:12px 0;
border-radius:8px}
</style>
</head>
<body>
<h1>GTE-Shop</h1>
<p>AWS Day 15 Capstone Project</p>
<p>Server: <?= htmlspecialchars(gethostname()) ?></p>
<?php if ($error): ?>
<p>Database temporarily unavailable.</p>
<?php else: ?>
<p>Database connected successfully.</p>
<?php foreach ($products as $product): ?>
<div class="product">
<h2><?= htmlspecialchars($product['name']) ?></h2>
<p>Price: INR <?= htmlspecialchars($product['price']) ?></p>
</div>
<?php endforeach; endif; ?>
</body></html>
