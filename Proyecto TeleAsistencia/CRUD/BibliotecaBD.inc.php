<?php
/* =====================================================================
 * BibliotecaBD.inc.php · CRUD completo de la BD teleasistencia (15 tablas)
 * Por cada tabla hay 5 funciones:
 *   insertarX($datos)  modificarX($clave,$datos)  eliminarX($clave)
 *   consultarX($pagina=null,$porPagina=10)  obtenerX($clave)
 * ($clave puede ser un valor suelto o un array columna=>valor si la PK es compuesta)
 * Todas usan PDO con consultas preparadas y lanzan excepciones si algo falla.
 * ===================================================================== */
require_once __DIR__ . '/DatosConexionBD.inc.php';

function h($s) { return htmlspecialchars((string)$s, ENT_QUOTES, 'UTF-8'); }

function bd_conectar(): PDO {
    static $pdo = null;
    if ($pdo === null) {
        $pdo = new PDO('mysql:host=' . BD_HOST . ';port=' . BD_PUERTO . ';dbname=' . BD_NOMBRE . ';charset=utf8mb4',
            BD_USUARIO, BD_CLAVE, [
                PDO::ATTR_ERRMODE            => PDO::ERRMODE_EXCEPTION,
                PDO::ATTR_DEFAULT_FETCH_MODE => PDO::FETCH_ASSOC,
                PDO::ATTR_EMULATE_PREPARES   => false,
            ]);
    }
    return $pdo;
}

/* ---------- Metadatos de las tablas (t=tipo, req=obligatorio, def=se omite si va vacío, ini=valor inicial) ---------- */
function bd_c($t, $req = 0, $x = []) { return ['t' => $t, 'req' => $req] + $x; }

function bd_tablas(): array {
    static $T = null;
    if ($T) return $T;
    $T = [
     'PROVINCIA' => ['pk'=>['id_provincia'], 'label'=>'nombre', 'cols'=>[
        'id_provincia'=>bd_c('auto'), 'nombre'=>bd_c('text',1)]],
     'LOCALIDAD' => ['pk'=>['id_localidad'], 'label'=>'nombre', 'cols'=>[
        'id_localidad'=>bd_c('auto'), 'nombre'=>bd_c('text',1), 'id_provincia'=>bd_c('fk',1,['ref'=>'PROVINCIA'])]],
     'RECURSOS_LOCALIDAD' => ['pk'=>['id_localidad'], 'label'=>'id_localidad', 'cols'=>[
        'id_localidad'=>bd_c('fk',1,['ref'=>'LOCALIDAD']), 'ambulatorio'=>bd_c('bool'), 'ambulancia'=>bd_c('bool'),
        'urgencias'=>bd_c('bool'), 'policia'=>bd_c('bool'), 'bomberos'=>bd_c('bool')]],
     'USUARIO_SISTEMA' => ['pk'=>['id_usuario'], 'label'=>'usuario', 'cols'=>[
        'id_usuario'=>bd_c('auto'), 'usuario'=>bd_c('text',1), 'clave_hash'=>bd_c('password',1),
        'rol'=>bd_c('enum',0,['op'=>['ADMINISTRADOR','COORDINADOR','OPERADOR','TRABAJADOR_SOCIAL','PROFESORADO'],'def'=>1,'ini'=>'OPERADOR']),
        'activo'=>bd_c('bool',0,['ini'=>1])]],
     'BENEFICIARIO' => ['pk'=>['dni'], 'label'=>"CONCAT(dni,' - ',nombre,' ',apellidos)", 'cols'=>[
        'dni'=>bd_c('text',1,['max'=>9]), 'nombre'=>bd_c('text',1), 'apellidos'=>bd_c('text',1),
        'fecha_nacimiento'=>bd_c('date',1), 'telefono'=>bd_c('text',1,['max'=>9]),
        'num_seguridad_social'=>bd_c('text',1,['max'=>12]),
        'sexo'=>bd_c('enum',1,['op'=>['Hombre','Mujer']]),
        'estado_civil'=>bd_c('enum',1,['op'=>['Soltero','Casado','Divorciado','Viudo']]),
        'tipo_beneficiario'=>bd_c('text',0,['def'=>1,'ini'=>'Mayor de 65']),
        'direccion'=>bd_c('text',1), 'codigo_postal'=>bd_c('text',1,['max'=>5]),
        'id_localidad'=>bd_c('fk',1,['ref'=>'LOCALIDAD'])]],
     'CONTACTO' => ['pk'=>['id_contacto'], 'label'=>"CONCAT(nombre,' ',apellidos)", 'cols'=>[
        'id_contacto'=>bd_c('auto'), 'dni_beneficiario'=>bd_c('fk',1,['ref'=>'BENEFICIARIO']),
        'nombre'=>bd_c('text',1), 'apellidos'=>bd_c('text',1), 'telefono'=>bd_c('text',1,['max'=>9]),
        'tipo_contacto'=>bd_c('enum',1,['op'=>['Familiar','Amigo','Vecino','Otro']]),
        'direccion'=>bd_c('text'), 'codigo_postal'=>bd_c('text',0,['max'=>5]),
        'id_localidad'=>bd_c('fk',0,['ref'=>'LOCALIDAD'])]],
     'DATOS_INTERES' => ['pk'=>['dni_beneficiario'], 'label'=>'dni_beneficiario', 'cols'=>[
        'dni_beneficiario'=>bd_c('fk',1,['ref'=>'BENEFICIARIO']), 'hora_llamada_manana'=>bd_c('time'),
        'hora_llamada_tarde'=>bd_c('time'), 'hora_llamada_noche'=>bd_c('time')]],
     'CONDICION_SALUD' => ['pk'=>['id_condicion'], 'label'=>"CONCAT(nombre,' (',tipo,')')", 'cols'=>[
        'id_condicion'=>bd_c('auto'), 'nombre'=>bd_c('text',1),
        'tipo'=>bd_c('enum',1,['op'=>['ENFERMEDAD','ALERGIA']])]],
     'BENEFICIARIO_CONDICION' => ['pk'=>['dni_beneficiario','id_condicion'], 'pkEditable'=>true, 'label'=>'dni_beneficiario', 'cols'=>[
        'dni_beneficiario'=>bd_c('fk',1,['ref'=>'BENEFICIARIO']), 'id_condicion'=>bd_c('fk',1,['ref'=>'CONDICION_SALUD'])]],
     'AGENDA_MEDICACION' => ['pk'=>['id_medicacion'], 'label'=>"CONCAT(medicamento,' (',franja,')')", 'cols'=>[
        'id_medicacion'=>bd_c('auto'), 'dni_beneficiario'=>bd_c('fk',1,['ref'=>'BENEFICIARIO']),
        'medicamento'=>bd_c('text',1), 'dosis'=>bd_c('text',1),
        'franja'=>bd_c('enum',1,['op'=>['MANANA','TARDE','NOCHE']])]],
     'LLAMADA_ENTRANTE' => ['pk'=>['id_llamada_ent'], 'label'=>"CONCAT('#',id_llamada_ent,' ',fecha_hora,' ',tipo)", 'cols'=>[
        'id_llamada_ent'=>bd_c('auto'), 'dni_beneficiario'=>bd_c('fk',1,['ref'=>'BENEFICIARIO']),
        'id_usuario'=>bd_c('fk',1,['ref'=>'USUARIO_SISTEMA']), 'fecha_hora'=>bd_c('datetime',0,['def'=>1]),
        'tipo'=>bd_c('enum',1,['op'=>['CONVERSAR','INFORMACION','CITA_MEDICA','ASISTENCIA_MEDICA','ACCIDENTE_DOMESTICO','OTROS']]),
        'observaciones'=>bd_c('textarea')]],
     'LLAMADA_SALIENTE' => ['pk'=>['id_llamada_sal'], 'label'=>"CONCAT('#',id_llamada_sal,' ',fecha_hora,' ',tipo)", 'cols'=>[
        'id_llamada_sal'=>bd_c('auto'), 'dni_beneficiario'=>bd_c('fk',1,['ref'=>'BENEFICIARIO']),
        'id_usuario'=>bd_c('fk',1,['ref'=>'USUARIO_SISTEMA']), 'fecha_hora'=>bd_c('datetime',0,['def'=>1]),
        'tipo'=>bd_c('enum',1,['op'=>['RUTINARIA_MANANA','RUTINARIA_TARDE','RUTINARIA_NOCHE','RECORDATORIO_CITA','FELICITACION_CUMPLEANOS','OTROS']]),
        'observaciones'=>bd_c('textarea')]],
     'CITA_MEDICA' => ['pk'=>['id_cita'], 'label'=>"CONCAT('#',id_cita,' ',fecha)", 'cols'=>[
        'id_cita'=>bd_c('auto'), 'dni_beneficiario'=>bd_c('fk',1,['ref'=>'BENEFICIARIO']),
        'id_llamada_ent'=>bd_c('fk',0,['ref'=>'LLAMADA_ENTRANTE']), 'fecha'=>bd_c('date',1),
        'hora'=>bd_c('time'), 'observaciones'=>bd_c('textarea')]],
     'ALERTA' => ['pk'=>['id_alerta'], 'label'=>"CONCAT('#',id_alerta,' ',tipo,' ',estado)", 'cols'=>[
        'id_alerta'=>bd_c('auto'), 'dni_beneficiario'=>bd_c('fk',1,['ref'=>'BENEFICIARIO']),
        'id_llamada_ent'=>bd_c('fk',0,['ref'=>'LLAMADA_ENTRANTE']), 'id_usuario'=>bd_c('fk',1,['ref'=>'USUARIO_SISTEMA']),
        'tipo'=>bd_c('enum',1,['op'=>['ACCIDENTE_DOMESTICO','ASISTENCIA_MEDICA','OTROS']]),
        'estado'=>bd_c('enum',0,['op'=>['ABIERTA','EN_CURSO','CERRADA'],'def'=>1,'ini'=>'ABIERTA']),
        'fecha_hora'=>bd_c('datetime',0,['def'=>1]), 'fecha_cierre'=>bd_c('datetime'), 'descripcion'=>bd_c('textarea')]],
     'AUDITORIA' => ['pk'=>['id_auditoria'], 'label'=>"CONCAT('#',id_auditoria,' ',tabla_origen)", 'cols'=>[
        'id_auditoria'=>bd_c('auto'), 'tabla_origen'=>bd_c('text',1), 'id_registro'=>bd_c('text',1),
        'accion'=>bd_c('enum',1,['op'=>['INSERT','UPDATE','DELETE']]), 'id_usuario'=>bd_c('fk',1,['ref'=>'USUARIO_SISTEMA']),
        'fecha_hora'=>bd_c('datetime',0,['def'=>1]), 'detalle'=>bd_c('textarea')]],
    ];
    return $T;
}

function bd_meta(string $tabla): array {
    $T = bd_tablas();
    if (!isset($T[$tabla])) throw new InvalidArgumentException('Tabla no válida.');
    return $T[$tabla];
}

/* ---------- Utilidades internas ---------- */
function bd_clave(string $tabla, $clave): array {
    $pk = bd_meta($tabla)['pk'];
    if (!is_array($clave)) $clave = [$pk[0] => $clave];
    $r = [];
    foreach ($pk as $c) {
        if (!isset($clave[$c]) || $clave[$c] === '') throw new InvalidArgumentException("Falta la clave «$c».");
        $r[$c] = $clave[$c];
    }
    return $r;
}

function bd_where(array $clave, array &$p): string {
    $w = [];
    foreach ($clave as $c => $v) { $w[] = "`$c` = :pk_$c"; $p["pk_$c"] = $v; }
    return implode(' AND ', $w);
}

/** Devuelve [incluir?, valor] para una columna. */
function bd_valor(array $d, string $col, array $datos, bool $insertar): array {
    $v = $datos[$col] ?? null;
    if ($d['t'] === 'bool') return [true, empty($v) ? 0 : 1];
    if (is_string($v)) $v = trim($v);
    if ($v === null || $v === '') {
        if ($d['t'] === 'password' && !$insertar) return [false, null];
        if (!empty($d['def'])) return [false, null];
        if (!empty($d['req'])) throw new InvalidArgumentException("El campo «$col» es obligatorio.");
        return [true, null];
    }
    if ($d['t'] === 'datetime') $v = str_replace('T', ' ', $v);
    if ($d['t'] === 'password') $v = password_hash($v, PASSWORD_DEFAULT);
    return [true, $v];
}

/* ---------- Funciones genéricas CRUD ---------- */
function bd_insertar(string $tabla, array $datos) {
    $m = bd_meta($tabla); $cols = []; $vals = []; $p = [];
    foreach ($m['cols'] as $c => $d) {
        if ($d['t'] === 'auto') continue;
        [$inc, $v] = bd_valor($d, $c, $datos, true);
        if ($inc) { $cols[] = "`$c`"; $vals[] = ":$c"; $p[$c] = $v; }
    }
    $pdo = bd_conectar();
    $pdo->prepare("INSERT INTO `$tabla` (" . implode(',', $cols) . ") VALUES (" . implode(',', $vals) . ")")->execute($p);
    return $pdo->lastInsertId();
}

function bd_modificar(string $tabla, $clave, array $datos): int {
    $m = bd_meta($tabla); $clave = bd_clave($tabla, $clave); $set = []; $p = [];
    foreach ($m['cols'] as $c => $d) {
        if ($d['t'] === 'auto') continue;
        if (in_array($c, $m['pk'], true) && empty($m['pkEditable'])) continue;
        [$inc, $v] = bd_valor($d, $c, $datos, false);
        if ($inc) { $set[] = "`$c` = :n_$c"; $p["n_$c"] = $v; }
    }
    if (!$set) return 0;
    $st = bd_conectar()->prepare("UPDATE `$tabla` SET " . implode(', ', $set) . " WHERE " . bd_where($clave, $p));
    $st->execute($p);
    return $st->rowCount();
}

function bd_eliminar(string $tabla, $clave): int {
    $clave = bd_clave($tabla, $clave); $p = [];
    $st = bd_conectar()->prepare("DELETE FROM `$tabla` WHERE " . bd_where($clave, $p));
    $st->execute($p);
    return $st->rowCount();
}

function bd_obtener(string $tabla, $clave): ?array {
    bd_meta($tabla); $clave = bd_clave($tabla, $clave); $p = [];
    $st = bd_conectar()->prepare("SELECT * FROM `$tabla` WHERE " . bd_where($clave, $p));
    $st->execute($p);
    return $st->fetch() ?: null;
}

/** Con $pagina=null devuelve todas las filas; si no, la página pedida. Las FK traen su texto en columna «col__txt». */
function bd_consultar(string $tabla, ?int $pagina = null, int $porPagina = 10): array {
    $m = bd_meta($tabla); $T = bd_tablas(); $pdo = bd_conectar(); $sel = ['t.*'];
    foreach ($m['cols'] as $c => $d) {
        if ($d['t'] === 'fk') {
            $r = $T[$d['ref']];
            $sel[] = "(SELECT {$r['label']} FROM `{$d['ref']}` WHERE `{$r['pk'][0]}` = t.`$c`) AS `{$c}__txt`";
        }
    }
    $total = (int)$pdo->query("SELECT COUNT(*) FROM `$tabla`")->fetchColumn();
    $orden = implode(', ', array_map(fn($c) => "t.`$c`", $m['pk']));
    $sql = "SELECT " . implode(', ', $sel) . " FROM `$tabla` t ORDER BY $orden";
    $paginas = 1;
    if ($pagina !== null) {
        $porPagina = max(1, $porPagina);
        $paginas   = max(1, (int)ceil($total / $porPagina));
        $pagina    = min(max(1, $pagina), $paginas);
        $sql .= " LIMIT $porPagina OFFSET " . (($pagina - 1) * $porPagina);
    }
    return ['filas' => $pdo->query($sql)->fetchAll(), 'total' => $total, 'pagina' => $pagina ?? 1, 'paginas' => $paginas];
}

function bd_opciones(string $ref): array {
    $r = bd_meta($ref); $pk = $r['pk'][0];
    $st = bd_conectar()->query("SELECT `$pk` AS id, {$r['label']} AS txt FROM `$ref` ORDER BY txt");
    return $st->fetchAll(PDO::FETCH_KEY_PAIR);
}

/* ---------- Ayudas de interfaz (cabecera, formulario...) ---------- */
function bd_nombre_tabla(string $t): string { return ucfirst(strtolower(str_replace('_', ' ', $t))); }

function bd_cabecera(string $titulo, string $tablaActual = ''): void {
    echo "<!DOCTYPE html><html lang='es'><head><meta charset='utf-8'><meta name='viewport' content='width=device-width,initial-scale=1'>
<title>" . h($titulo) . "</title><style>
body{font-family:system-ui,Arial,sans-serif;margin:0;background:#f4f6f8;color:#222}
header{background:#1f4e79;color:#fff;padding:12px 20px}
nav{display:flex;flex-wrap:wrap;gap:6px;padding:10px 20px;background:#fff;border-bottom:1px solid #ddd}
nav a{padding:5px 10px;border-radius:14px;background:#e8eef5;color:#1f4e79;text-decoration:none;font-size:13px}
nav a.act{background:#1f4e79;color:#fff}
main{padding:20px;overflow-x:auto}
table{border-collapse:collapse;background:#fff;width:100%;font-size:14px}
th,td{border:1px solid #ddd;padding:6px 9px;text-align:left;vertical-align:top}
th{background:#1f4e79;color:#fff;white-space:nowrap}
.btn{display:inline-block;padding:5px 10px;border:0;border-radius:4px;color:#fff;font-size:13px;cursor:pointer;text-decoration:none}
.b-ed{background:#2e8b57}.b-del{background:#c0392b}.b-new{background:#1f4e79;margin:0 0 12px}.b-gr{background:#777}
.acc{white-space:nowrap}.acc form{display:inline}
.msg{padding:10px;border-radius:4px;margin-bottom:12px}.ok{background:#d4edda}.err{background:#f8d7da}
.pag{margin-top:14px;display:flex;gap:4px;flex-wrap:wrap;align-items:center}
.pag a,.pag span{padding:5px 10px;border:1px solid #ccc;background:#fff;border-radius:4px;text-decoration:none;color:#1f4e79}
.pag .cur{background:#1f4e79;color:#fff}
form.f{background:#fff;padding:18px;max-width:640px;border:1px solid #ddd;border-radius:6px}
form.f label{display:block;margin-top:10px;font-weight:600;font-size:13px}
form.f input[type=text],form.f input[type=date],form.f input[type=time],form.f input[type=datetime-local],form.f input[type=password],form.f select,form.f textarea{width:100%;padding:7px;box-sizing:border-box;border:1px solid #bbb;border-radius:4px}
</style></head><body><header><h2 style='margin:0'>Teleasistencia · Gestión de datos</h2></header><nav>";
    foreach (array_keys(bd_tablas()) as $t) {
        echo "<a" . ($t === $tablaActual ? " class='act'" : '') . " href='ConsultarRegistros.php?tabla=$t'>" . h(bd_nombre_tabla($t)) . "</a>";
    }
    echo "</nav><main>";
}
function bd_pie(): void { echo "</main></body></html>"; }

function bd_campo(string $c, array $d, $val, bool $ro = false, bool $editar = false): string {
    $n = h("c[$c]"); $id = "f_$c";
    $rq = (!empty($d['req']) && !in_array($d['t'], ['bool', 'password'])) ? ' required' : '';
    switch ($d['t']) {
        case 'bool':
            return "<input type='hidden' name='$n' value='0'><input type='checkbox' id='$id' name='$n' value='1'" . ($val ? ' checked' : '') . ">";
        case 'textarea':
            return "<textarea id='$id' name='$n' rows='3'>" . h($val) . "</textarea>";
        case 'enum': case 'fk':
            $ops = $d['t'] === 'enum' ? array_combine($d['op'], $d['op']) : bd_opciones($d['ref']);
            $o = (empty($d['req']) || $d['t'] === 'fk' && !$rq ? "<option value=''>— Seleccionar —</option>" : '');
            if (!empty($d['req']) && $d['t'] === 'fk') $o = "<option value=''>— Seleccionar —</option>";
            foreach ($ops as $k => $t) $o .= "<option value='" . h($k) . "'" . ((string)$k === (string)$val ? ' selected' : '') . ">" . h($t) . "</option>";
            return "<select id='$id' name='$n'$rq" . ($ro ? ' disabled' : '') . ">$o</select>";
        case 'password':
            return "<input type='password' id='$id' name='$n' autocomplete='new-password'" . ($editar ? " placeholder='Vacío = no cambiar'" : ($d['req'] ? ' required' : '')) . ">";
        case 'datetime': $tipo = 'datetime-local'; if ($val) $val = str_replace(' ', 'T', substr($val, 0, 16)); break;
        case 'time': $tipo = 'time'; if ($val) $val = substr($val, 0, 5); break;
        case 'date': $tipo = 'date'; break;
        default: $tipo = 'text';
    }
    $max = isset($d['max']) ? " maxlength='{$d['max']}'" : '';
    return "<input type='$tipo' id='$id' name='$n' value='" . h($val) . "'$max$rq" . ($ro ? ' readonly' : '') . ">";
}

function bd_formulario(string $tabla, array $valores, bool $editar, string $destino): void {
    $m = bd_meta($tabla);
    echo "<form class='f' method='post' action='" . h($destino) . "'>";
    foreach ($m['cols'] as $c => $d) {
        if ($d['t'] === 'auto') continue;
        $ro = $editar && in_array($c, $m['pk'], true) && empty($m['pkEditable']);
        $v = $valores[$c] ?? ($editar ? null : ($d['ini'] ?? null));
        echo "<label for='f_$c'>" . h(bd_nombre_tabla($c)) . (!empty($d['req']) ? ' *' : '') . "</label>" . bd_campo($c, $d, $v, $ro, $editar);
    }
    echo "<p><button class='btn b-ed' type='submit'>Guardar</button> <a class='btn b-gr' href='ConsultarRegistros.php?tabla=" . h($tabla) . "'>Cancelar</a></p></form>";
}

/* ---------- Funciones CRUD por tabla (generadas) ---------- */

// PROVINCIA
function insertarProvincia(array $datos) { return bd_insertar('PROVINCIA', $datos); }
function modificarProvincia($clave, array $datos) { return bd_modificar('PROVINCIA', $clave, $datos); }
function eliminarProvincia($clave) { return bd_eliminar('PROVINCIA', $clave); }
function consultarProvincia(?int $pagina = null, int $porPagina = 10) { return bd_consultar('PROVINCIA', $pagina, $porPagina); }
function obtenerProvincia($clave) { return bd_obtener('PROVINCIA', $clave); }

// LOCALIDAD
function insertarLocalidad(array $datos) { return bd_insertar('LOCALIDAD', $datos); }
function modificarLocalidad($clave, array $datos) { return bd_modificar('LOCALIDAD', $clave, $datos); }
function eliminarLocalidad($clave) { return bd_eliminar('LOCALIDAD', $clave); }
function consultarLocalidad(?int $pagina = null, int $porPagina = 10) { return bd_consultar('LOCALIDAD', $pagina, $porPagina); }
function obtenerLocalidad($clave) { return bd_obtener('LOCALIDAD', $clave); }

// RECURSOS_LOCALIDAD
function insertarRecursosLocalidad(array $datos) { return bd_insertar('RECURSOS_LOCALIDAD', $datos); }
function modificarRecursosLocalidad($clave, array $datos) { return bd_modificar('RECURSOS_LOCALIDAD', $clave, $datos); }
function eliminarRecursosLocalidad($clave) { return bd_eliminar('RECURSOS_LOCALIDAD', $clave); }
function consultarRecursosLocalidad(?int $pagina = null, int $porPagina = 10) { return bd_consultar('RECURSOS_LOCALIDAD', $pagina, $porPagina); }
function obtenerRecursosLocalidad($clave) { return bd_obtener('RECURSOS_LOCALIDAD', $clave); }

// USUARIO_SISTEMA
function insertarUsuarioSistema(array $datos) { return bd_insertar('USUARIO_SISTEMA', $datos); }
function modificarUsuarioSistema($clave, array $datos) { return bd_modificar('USUARIO_SISTEMA', $clave, $datos); }
function eliminarUsuarioSistema($clave) { return bd_eliminar('USUARIO_SISTEMA', $clave); }
function consultarUsuarioSistema(?int $pagina = null, int $porPagina = 10) { return bd_consultar('USUARIO_SISTEMA', $pagina, $porPagina); }
function obtenerUsuarioSistema($clave) { return bd_obtener('USUARIO_SISTEMA', $clave); }

// BENEFICIARIO
function insertarBeneficiario(array $datos) { return bd_insertar('BENEFICIARIO', $datos); }
function modificarBeneficiario($clave, array $datos) { return bd_modificar('BENEFICIARIO', $clave, $datos); }
function eliminarBeneficiario($clave) { return bd_eliminar('BENEFICIARIO', $clave); }
function consultarBeneficiario(?int $pagina = null, int $porPagina = 10) { return bd_consultar('BENEFICIARIO', $pagina, $porPagina); }
function obtenerBeneficiario($clave) { return bd_obtener('BENEFICIARIO', $clave); }

// CONTACTO
function insertarContacto(array $datos) { return bd_insertar('CONTACTO', $datos); }
function modificarContacto($clave, array $datos) { return bd_modificar('CONTACTO', $clave, $datos); }
function eliminarContacto($clave) { return bd_eliminar('CONTACTO', $clave); }
function consultarContacto(?int $pagina = null, int $porPagina = 10) { return bd_consultar('CONTACTO', $pagina, $porPagina); }
function obtenerContacto($clave) { return bd_obtener('CONTACTO', $clave); }

// DATOS_INTERES
function insertarDatosInteres(array $datos) { return bd_insertar('DATOS_INTERES', $datos); }
function modificarDatosInteres($clave, array $datos) { return bd_modificar('DATOS_INTERES', $clave, $datos); }
function eliminarDatosInteres($clave) { return bd_eliminar('DATOS_INTERES', $clave); }
function consultarDatosInteres(?int $pagina = null, int $porPagina = 10) { return bd_consultar('DATOS_INTERES', $pagina, $porPagina); }
function obtenerDatosInteres($clave) { return bd_obtener('DATOS_INTERES', $clave); }

// CONDICION_SALUD
function insertarCondicionSalud(array $datos) { return bd_insertar('CONDICION_SALUD', $datos); }
function modificarCondicionSalud($clave, array $datos) { return bd_modificar('CONDICION_SALUD', $clave, $datos); }
function eliminarCondicionSalud($clave) { return bd_eliminar('CONDICION_SALUD', $clave); }
function consultarCondicionSalud(?int $pagina = null, int $porPagina = 10) { return bd_consultar('CONDICION_SALUD', $pagina, $porPagina); }
function obtenerCondicionSalud($clave) { return bd_obtener('CONDICION_SALUD', $clave); }

// BENEFICIARIO_CONDICION
function insertarBeneficiarioCondicion(array $datos) { return bd_insertar('BENEFICIARIO_CONDICION', $datos); }
function modificarBeneficiarioCondicion($clave, array $datos) { return bd_modificar('BENEFICIARIO_CONDICION', $clave, $datos); }
function eliminarBeneficiarioCondicion($clave) { return bd_eliminar('BENEFICIARIO_CONDICION', $clave); }
function consultarBeneficiarioCondicion(?int $pagina = null, int $porPagina = 10) { return bd_consultar('BENEFICIARIO_CONDICION', $pagina, $porPagina); }
function obtenerBeneficiarioCondicion($clave) { return bd_obtener('BENEFICIARIO_CONDICION', $clave); }

// AGENDA_MEDICACION
function insertarAgendaMedicacion(array $datos) { return bd_insertar('AGENDA_MEDICACION', $datos); }
function modificarAgendaMedicacion($clave, array $datos) { return bd_modificar('AGENDA_MEDICACION', $clave, $datos); }
function eliminarAgendaMedicacion($clave) { return bd_eliminar('AGENDA_MEDICACION', $clave); }
function consultarAgendaMedicacion(?int $pagina = null, int $porPagina = 10) { return bd_consultar('AGENDA_MEDICACION', $pagina, $porPagina); }
function obtenerAgendaMedicacion($clave) { return bd_obtener('AGENDA_MEDICACION', $clave); }

// LLAMADA_ENTRANTE
function insertarLlamadaEntrante(array $datos) { return bd_insertar('LLAMADA_ENTRANTE', $datos); }
function modificarLlamadaEntrante($clave, array $datos) { return bd_modificar('LLAMADA_ENTRANTE', $clave, $datos); }
function eliminarLlamadaEntrante($clave) { return bd_eliminar('LLAMADA_ENTRANTE', $clave); }
function consultarLlamadaEntrante(?int $pagina = null, int $porPagina = 10) { return bd_consultar('LLAMADA_ENTRANTE', $pagina, $porPagina); }
function obtenerLlamadaEntrante($clave) { return bd_obtener('LLAMADA_ENTRANTE', $clave); }

// LLAMADA_SALIENTE
function insertarLlamadaSaliente(array $datos) { return bd_insertar('LLAMADA_SALIENTE', $datos); }
function modificarLlamadaSaliente($clave, array $datos) { return bd_modificar('LLAMADA_SALIENTE', $clave, $datos); }
function eliminarLlamadaSaliente($clave) { return bd_eliminar('LLAMADA_SALIENTE', $clave); }
function consultarLlamadaSaliente(?int $pagina = null, int $porPagina = 10) { return bd_consultar('LLAMADA_SALIENTE', $pagina, $porPagina); }
function obtenerLlamadaSaliente($clave) { return bd_obtener('LLAMADA_SALIENTE', $clave); }

// CITA_MEDICA
function insertarCitaMedica(array $datos) { return bd_insertar('CITA_MEDICA', $datos); }
function modificarCitaMedica($clave, array $datos) { return bd_modificar('CITA_MEDICA', $clave, $datos); }
function eliminarCitaMedica($clave) { return bd_eliminar('CITA_MEDICA', $clave); }
function consultarCitaMedica(?int $pagina = null, int $porPagina = 10) { return bd_consultar('CITA_MEDICA', $pagina, $porPagina); }
function obtenerCitaMedica($clave) { return bd_obtener('CITA_MEDICA', $clave); }

// ALERTA
function insertarAlerta(array $datos) { return bd_insertar('ALERTA', $datos); }
function modificarAlerta($clave, array $datos) { return bd_modificar('ALERTA', $clave, $datos); }
function eliminarAlerta($clave) { return bd_eliminar('ALERTA', $clave); }
function consultarAlerta(?int $pagina = null, int $porPagina = 10) { return bd_consultar('ALERTA', $pagina, $porPagina); }
function obtenerAlerta($clave) { return bd_obtener('ALERTA', $clave); }

// AUDITORIA
function insertarAuditoria(array $datos) { return bd_insertar('AUDITORIA', $datos); }
function modificarAuditoria($clave, array $datos) { return bd_modificar('AUDITORIA', $clave, $datos); }
function eliminarAuditoria($clave) { return bd_eliminar('AUDITORIA', $clave); }
function consultarAuditoria(?int $pagina = null, int $porPagina = 10) { return bd_consultar('AUDITORIA', $pagina, $porPagina); }
function obtenerAuditoria($clave) { return bd_obtener('AUDITORIA', $clave); }
