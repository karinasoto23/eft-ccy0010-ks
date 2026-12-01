<?php
// Configuración generada por infra/user-data.sh fuera de la carpeta pública
require '/var/www/config.php';

$error = '';
$db = @new mysqli(DB_HOST, DB_USER, DB_PASS, DB_NAME);
if ($db->connect_error) {
  $error = 'Error de conexion a RDS: ' . $db->connect_error;
}

// Guardar mensaje con prepared statement (evita SQL injection)
if (!$error && $_SERVER['REQUEST_METHOD'] === 'POST' && !empty($_POST['nombre']) && !empty($_POST['mensaje'])) {
  $stmt = $db->prepare('INSERT INTO visitas (nombre, mensaje) VALUES (?, ?)');
  $stmt->bind_param('ss', $_POST['nombre'], $_POST['mensaje']);
  $stmt->execute();
  header('Location: /');
  exit;
}

// Últimos 10 mensajes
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
