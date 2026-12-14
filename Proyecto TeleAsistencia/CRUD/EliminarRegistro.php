<?php
require_once 'BibliotecaBD.inc.php';

$tabla = $_POST['tabla'] ?? 'BENEFICIARIO';
if (!isset(bd_tablas()[$tabla])) $tabla = 'BENEFICIARIO';
$ok = '';

try {
    if ($_SERVER['REQUEST_METHOD'] !== 'POST') throw new RuntimeException('Petición no válida.');
    bd_eliminar($tabla, $_POST['pk'] ?? []);
    $ok = '&ok=1'; $msg = 'Registro eliminado correctamente.';
} catch (PDOException $e) {
    $msg = $e->getCode() == 23000 ? 'No se puede eliminar: hay datos que dependen de este registro.' : $e->getMessage();
} catch (Throwable $e) { $msg = $e->getMessage(); }

header('Location: ConsultarRegistros.php?tabla=' . urlencode($tabla) . $ok . '&msg=' . urlencode($msg));
