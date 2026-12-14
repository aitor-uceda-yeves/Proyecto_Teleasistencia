<?php
require_once 'BibliotecaBD.inc.php';

$tabla = $_GET['tabla'] ?? 'BENEFICIARIO';
if (!isset(bd_tablas()[$tabla])) $tabla = 'BENEFICIARIO';
$pk = $_GET['pk'] ?? [];
$error = '';

try { $fila = bd_obtener($tabla, $pk); } catch (Throwable $e) { $fila = null; $error = $e->getMessage(); }

if ($fila && $_SERVER['REQUEST_METHOD'] === 'POST') {
    try {
        bd_modificar($tabla, $pk, $_POST['c'] ?? []);
        header('Location: ConsultarRegistros.php?tabla=' . urlencode($tabla) . '&ok=1&msg=' . urlencode('Registro actualizado correctamente.'));
        exit;
    } catch (Throwable $e) { $error = $e->getMessage(); $fila = array_merge($fila, $_POST['c'] ?? []); }
}

bd_cabecera('Editar registro', $tabla);
echo "<h3>Editar registro · " . h(bd_nombre_tabla($tabla)) . "</h3>";
if ($error) echo "<div class='msg err'>" . h($error) . "</div>";
if ($fila) bd_formulario($tabla, $fila, true, 'FormularioActualizarRegistro.php?' . http_build_query(['tabla' => $tabla, 'pk' => $pk]));
else echo "<p>Registro no encontrado.</p>";
bd_pie();
