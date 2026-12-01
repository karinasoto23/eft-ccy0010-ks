#!/bin/bash
# User data del Launch Template LT-KS (Amazon Linux 2023)
# Las credenciales reales se ingresan solo en AWS; aquí van como marcadores.

# === 1. Instalar Apache, PHP y cliente MySQL ===
dnf update -y
dnf install -y httpd php php-mysqlnd mariadb105
systemctl enable --now php-fpm httpd

# === 2. Identidad de la instancia (IMDSv2) ===
TOKEN=$(curl -sX PUT http://169.254.169.254/latest/api/token -H "X-aws-ec2-metadata-token-ttl-seconds: 21600")
INSTANCE_ID=$(curl -s -H "X-aws-ec2-metadata-token: $TOKEN" http://169.254.169.254/latest/meta-data/instance-id)
AZ=$(curl -s -H "X-aws-ec2-metadata-token: $TOKEN" http://169.254.169.254/latest/meta-data/placement/availability-zone)

# === 3. Datos de conexión ===
DB_HOST="CAMBIAR_ENDPOINT_RDS"
DB_USER="admin"
DB_PASS="CAMBIAR_PASSWORD"
DB_NAME="appdb"
S3_URL="https://s3-ks-estaticos-2611.s3.amazonaws.com/static"

# Configuración fuera de /var/www/html (no se puede descargar por web)
cat > /var/www/config.php <<EOF
<?php
define('DB_HOST', '$DB_HOST');
define('DB_USER', '$DB_USER');
define('DB_PASS', '$DB_PASS');
define('DB_NAME', '$DB_NAME');
define('S3_URL', '$S3_URL');
define('INSTANCE_ID', '$INSTANCE_ID');
define('AZ', '$AZ');
EOF

# === 4. Health check para el ALB ===
echo "OK" > /var/www/html/health.html

# === 5. Crear tabla en RDS (si no existe) ===
mysql -h "$DB_HOST" -u "$DB_USER" -p"$DB_PASS" "$DB_NAME" -e "CREATE TABLE IF NOT EXISTS visitas (id INT AUTO_INCREMENT PRIMARY KEY, nombre VARCHAR(100) NOT NULL, mensaje VARCHAR(255) NOT NULL, creado TIMESTAMP DEFAULT CURRENT_TIMESTAMP);"

# === 6. Página principal ===
# El contenido es el mismo de app/index.php de este repositorio.
cat > /var/www/html/index.php <<'EOF'
<?php
require '/var/www/config.php';
$error = '';
$db = @new mysqli(DB_HOST, DB_USER, DB_PASS, DB_NAME);
if ($db->connect_error) { $error = 'Error de conexion a RDS: ' . $db->connect_error; }
if (!$error && $_SERVER['REQUEST_METHOD'] === 'POST' && !empty($_POST['nombre']) && !empty($_POST['mensaje'])) {
  $stmt = $db->prepare('INSERT INTO visitas (nombre, mensaje) VALUES (?, ?)');
  $stmt->bind_param('ss', $_POST['nombre'], $_POST['mensaje']);
  $stmt->execute();
  header('Location: /');
  exit;
}
$filas = [];
if (!$error) {
  $res = $db->query('SELECT nombre, mensaje, creado FROM visitas ORDER BY creado DESC LIMIT 10');
  if ($res) { $filas = $res->fetch_all(MYSQLI_ASSOC); }
}
?>
<!DOCTYPE html>
<html lang="es">
<head>
<meta charset="UTF-8">
<title>EFT Soluciones Cloud - KS</title>
<link rel="stylesheet" href="<?= S3_URL ?>/styles.css">
</head>
<body>
<img src="<?= S3_URL ?>/logo.png" alt="Logo KS">
<h1>Arquitectura 3 capas en AWS - Karina Soto</h1>
<p><strong>Atendido por:</strong> <?= INSTANCE_ID ?> en <?= AZ ?></p>
<?php if ($error): ?><p style="color:red"><?= htmlspecialchars($error) ?></p><?php endif; ?>
<h2>Dejar un mensaje</h2>
<form method="post">
<input name="nombre" placeholder="Nombre" required>
<input name="mensaje" placeholder="Mensaje" required>
<button type="submit">Guardar en RDS</button>
</form>
<h2>Ultimos mensajes (desde RDS MySQL)</h2>
<ul>
<?php foreach ($filas as $f): ?>
<li><strong><?= htmlspecialchars($f['nombre']) ?></strong>: <?= htmlspecialchars($f['mensaje']) ?> <small>(<?= $f['creado'] ?>)</small></li>
<?php endforeach; ?>
</ul>
</body>
</html>
EOF

chown -R apache:apache /var/www/html
systemctl restart php-fpm httpd
