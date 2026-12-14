<?php
require_once 'BibliotecaBD.inc.php';

$tabla = $_GET['tabla'] ?? 'BENEFICIARIO';
if (!isset(bd_tablas()[$tabla])) $tabla = 'BENEFICIARIO';
$m = bd_meta($tabla);
$porPagina = 10;

bd_cabecera(bd_nombre_tabla($tabla), $tabla);
if (isset($_GET['msg'])) echo "<div class='msg " . (isset($_GET['ok']) ? 'ok' : 'err') . "'>" . h($_GET['msg']) . "</div>";

try {
    $r = bd_consultar($tabla, (int)($_GET['pagina'] ?? 1), $porPagina);
} catch (Throwable $e) {
    echo "<div class='msg err'>Error de base de datos: " . h($e->getMessage()) . "</div>"; bd_pie(); exit;
}

echo "<h3>" . h(bd_nombre_tabla($tabla)) . " <small>({$r['total']} registros)</small></h3>
<a class='btn b-new' href='FormularioInsertarRegistro.php?tabla=" . h($tabla) . "'>+ Nuevo registro</a>
<table><tr>";
$cols = array_filter($m['cols'], fn($d) => $d['t'] !== 'password');
foreach ($cols as $c => $d) echo "<th>" . h(bd_nombre_tabla($c)) . "</th>";
echo "<th>Acciones</th></tr>";

foreach ($r['filas'] as $f) {
    echo "<tr>";
    foreach ($cols as $c => $d) {
        $v = $f[$c . '__txt'] ?? $f[$c];
        if ($d['t'] === 'bool') $v = $v ? 'Sí' : 'No';
        elseif ($v === null) $v = '—';
        elseif (mb_strlen($v) > 60) $v = mb_substr($v, 0, 60) . '…';
        echo "<td>" . h($v) . "</td>";
    }
    $pk = []; $hid = '';
    foreach ($m['pk'] as $c) { $pk[$c] = $f[$c]; $hid .= "<input type='hidden' name='pk[" . h($c) . "]' value='" . h($f[$c]) . "'>"; }
    echo "<td class='acc'>
      <a class='btn b-ed' href='FormularioActualizarRegistro.php?" . h(http_build_query(['tabla' => $tabla, 'pk' => $pk])) . "'>Editar</a>
      <form method='post' action='EliminarRegistro.php' onsubmit=\"return confirm('¿Eliminar este registro?')\">
        <input type='hidden' name='tabla' value='" . h($tabla) . "'>$hid
        <button class='btn b-del' type='submit'>Eliminar</button></form></td></tr>";
}
if (!$r['filas']) echo "<tr><td colspan='" . (count($cols) + 1) . "'>No hay registros.</td></tr>";
echo "</table>";

// Paginación
$p = $r['pagina']; $n = $r['paginas']; $u = "ConsultarRegistros.php?tabla=" . urlencode($tabla) . "&pagina=";
echo "<div class='pag'>";
echo $p > 1 ? "<a href='{$u}1'>«</a><a href='$u" . ($p - 1) . "'>‹ Anterior</a>" : '';
for ($i = max(1, $p - 2); $i <= min($n, $p + 2); $i++)
    echo $i == $p ? "<span class='cur'>$i</span>" : "<a href='$u$i'>$i</a>";
echo $p < $n ? "<a href='$u" . ($p + 1) . "'>Siguiente ›</a><a href='$u$n'>»</a>" : '';
echo "<span>Página $p de $n</span></div>";
bd_pie();
