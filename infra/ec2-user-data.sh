#!/bin/bash
set -euo pipefail
dnf install -y httpd php php-mysqlnd mariadb105
mkdir -p /etc/gte-shop
chmod 750 /etc/gte-shop
chown root:apache /etc/gte-shop
REGION="ap-south-1"
DB_HOST=$(aws ssm get-parameter --name /gte/shop/db-host \
  --region "$REGION" --query Parameter.Value --output text)
DB_USER=$(aws ssm get-parameter --name /gte/shop/db-user \
  --region "$REGION" --query Parameter.Value --output text)
DB_PASS=$(aws ssm get-parameter --name /gte/shop/db-password \
  --with-decryption --region "$REGION" \
  --query Parameter.Value --output text)
DB_NAME=$(aws ssm get-parameter --name /gte/shop/db-name \
  --region "$REGION" --query Parameter.Value --output text)
export DB_HOST DB_USER DB_PASS DB_NAME
umask 027
php -r '
$config = [
  "host" => getenv("DB_HOST"),
  "user" => getenv("DB_USER"),
  "password" => getenv("DB_PASS"),
  "database" => getenv("DB_NAME")
];
file_put_contents("/etc/gte-shop/db.php",
  "<?php return " . var_export($config, true) . ";");
'
chown root:apache /etc/gte-shop/db.php
chmod 640 /etc/gte-shop/db.php
unset DB_PASS
umask 022
# Download AWS RDS trust bundle for the encrypted connection.
curl -fsSL \
  https://truststore.pki.rds.amazonaws.com/global/global-bundle.pem \
  -o /etc/gte-shop/rds-ca.pem
chown root:apache /etc/gte-shop/rds-ca.pem
chmod 640 /etc/gte-shop/rds-ca.pem
printf 'OK\n' > /var/www/html/health.html
cat > /var/www/html/index.php <<'EOF'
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
EOF
if systemctl list-unit-files php-fpm.service | grep -q php-fpm; then
  systemctl enable --now php-fpm
fi
systemctl enable --now httpd
systemctl restart httpd
