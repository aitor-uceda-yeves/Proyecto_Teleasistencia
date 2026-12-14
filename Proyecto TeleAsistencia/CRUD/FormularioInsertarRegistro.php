<?php
require_once 'BibliotecaBD.inc.php';

$tabla = $_GET['tabla'] ?? $_POST['tabla'] ?? 'BENEFICIARIO';
if (!isset(bd_tablas()[$tabla])) $tabla = 'BENEFICIARIO';
$error = '';

if ($_SERVER['REQUEST_METHOD'] === 'POST') {
    try {
        bd_insertar($tabla, $_POST['c'] ?? []);
        header('Location: ConsultarRegistros.php?tabla=' . urlencode($tabla) . '&ok=1&msg=' . urlencode('Registro insertado correctamente.'));
        exit;
    } catch (Throwable $e) { $error = $e->getMessage(); }
}

bd_cabecera('Nuevo registro', $tabla);
echo "<h3>Nuevo registro · " . h(bd_nombre_tabla($tabla)) . "</h3>";
if ($error) echo "<div class='msg err'>" . h($error) . "</div>";
bd_formulario($tabla, $_POST['c'] ?? [], false, 'FormularioInsertarRegistro.php?tabla=' . urlencode($tabla));
bd_pie();
