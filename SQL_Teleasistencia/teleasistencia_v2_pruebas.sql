-- =====================================================================
-- Sistema de teleasistencia · Fase 1 · Modelo de datos v2 (3FN)
-- IES Villaverde · 2º DAW · Bases de Datos
-- Requiere MySQL 8.0.16 o superior (antes, MySQL ignoraba los CHECK)
-- Convención de nombres: ver sección 7 de la memoria
-- =====================================================================
-- Fichero 3 de 3: pruebas de integridad.
-- Cada prueba va dentro de una transacción que se deshace (ROLLBACK), así la base no cambia.
-- Las marcadas 'DEBE FALLAR' tienen que dar error. Si no lo dan, hay un hueco en el esquema.
-- Para ejecutarlo de golpe aunque haya errores:  mysql --force -u root -p < teleasistencia_v2_pruebas.sql
-- (también se puede pegar prueba a prueba en Workbench y mirar el panel de salida)

USE teleasistencia;

-- P01 · DEBE FALLAR · DNI duplicado (clave primaria)
START TRANSACTION;
INSERT INTO BENEFICIARIO (dni, nombre, apellidos, fecha_nacimiento, telefono, num_seguridad_social, sexo, estado_civil, direccion, codigo_postal, id_localidad) VALUES ('98192866R', 'Prueba', 'Test', '1950-01-01', '600000000', '000000000002', 'Hombre', 'Soltero', 'Calle Falsa 1', '28001', 1);
ROLLBACK;

-- P02 · DEBE FALLAR · Número de la Seguridad Social repetido (UNIQUE)
START TRANSACTION;
INSERT INTO BENEFICIARIO (dni, nombre, apellidos, fecha_nacimiento, telefono, num_seguridad_social, sexo, estado_civil, direccion, codigo_postal, id_localidad) VALUES ('11111111A', 'Prueba', 'Test', '1950-01-01', '600000000', '123456789098', 'Hombre', 'Soltero', 'Calle Falsa 1', '28001', 1);
ROLLBACK;

-- P03 · DEBE FALLAR · Segundo contacto para el mismo beneficiario (cardinalidad 0,1)
START TRANSACTION;
INSERT INTO CONTACTO (dni_beneficiario, nombre, apellidos, telefono, tipo_contacto) VALUES ('98192866R', 'Otro', 'Contacto', '611111111', 'Amigo');
ROLLBACK;

-- P04 · DEBE FALLAR · Contacto de un beneficiario que no existe (clave foránea)
START TRANSACTION;
INSERT INTO CONTACTO (dni_beneficiario, nombre, apellidos, telefono, tipo_contacto) VALUES ('00000000X', 'Fantasma', 'Inexistente', '611111111', 'Amigo');
ROLLBACK;

-- P05 · DEBE FALLAR · Segunda fila de datos de interés para el mismo beneficiario (1:1)
START TRANSACTION;
INSERT INTO DATOS_INTERES (dni_beneficiario, hora_llamada_manana) VALUES ('98192866R', '09:00:00');
ROLLBACK;

-- P06 · DEBE FALLAR · Una misma llamada no puede originar dos citas (0,1 en los dos sentidos)
START TRANSACTION;
INSERT INTO CITA_MEDICA (dni_beneficiario, id_llamada_ent, fecha) VALUES ('60121438J', 2, '2026-12-01');
ROLLBACK;

-- P07 · DEBE FALLAR · La misma condición de salud dos veces para un beneficiario (PK compuesta)
START TRANSACTION;
INSERT INTO BENEFICIARIO_CONDICION (dni_beneficiario, id_condicion) VALUES ('98192866R', 1);
ROLLBACK;

-- P08 · DEBE FALLAR · Borrar un operador que ha registrado llamadas (ON DELETE RESTRICT)
START TRANSACTION;
DELETE FROM USUARIO_SISTEMA WHERE id_usuario = 1;
ROLLBACK;

-- P09 · DEBE FALLAR · Borrar una localidad que tiene beneficiarios (ON DELETE RESTRICT)
START TRANSACTION;
DELETE FROM LOCALIDAD WHERE nombre = 'Madrid';
ROLLBACK;

-- P10 · DEBE FALLAR · Borrar una condición de salud asignada a un beneficiario (ON DELETE RESTRICT)
START TRANSACTION;
DELETE FROM CONDICION_SALUD WHERE id_condicion = 1;
ROLLBACK;

-- P11 · DEBE FUNCIONAR (cascada) · CASCADE: al dar de baja a un beneficiario se borran todos sus datos (aviso de la p. 10)
START TRANSACTION;
DELETE FROM BENEFICIARIO WHERE dni = '98192866R';
SELECT 'CONTACTO' AS tabla, COUNT(*) AS filas_restantes FROM CONTACTO WHERE dni_beneficiario = '98192866R';
SELECT 'DATOS_INTERES' AS tabla, COUNT(*) AS filas_restantes FROM DATOS_INTERES WHERE dni_beneficiario = '98192866R';
SELECT 'BENEFICIARIO_CONDICION' AS tabla, COUNT(*) AS filas_restantes FROM BENEFICIARIO_CONDICION WHERE dni_beneficiario = '98192866R';
SELECT 'AGENDA_MEDICACION' AS tabla, COUNT(*) AS filas_restantes FROM AGENDA_MEDICACION WHERE dni_beneficiario = '98192866R';
SELECT 'LLAMADA_ENTRANTE' AS tabla, COUNT(*) AS filas_restantes FROM LLAMADA_ENTRANTE WHERE dni_beneficiario = '98192866R';
SELECT 'LLAMADA_SALIENTE' AS tabla, COUNT(*) AS filas_restantes FROM LLAMADA_SALIENTE WHERE dni_beneficiario = '98192866R';
SELECT 'ALERTA' AS tabla, COUNT(*) AS filas_restantes FROM ALERTA WHERE dni_beneficiario = '98192866R';
ROLLBACK;

-- P12 · DEBE FUNCIONAR (SET NULL) · SET NULL: al borrar una llamada, la cita y la alerta se conservan sin llamada
START TRANSACTION;
DELETE FROM LLAMADA_ENTRANTE WHERE id_llamada_ent IN (2, 3);
SELECT id_cita, id_llamada_ent FROM CITA_MEDICA;   -- id_llamada_ent debe ser NULL
SELECT id_alerta, id_llamada_ent FROM ALERTA;      -- sigue existiendo, con NULL
ROLLBACK;

-- P13 · DEBE FALLAR · Sexo fuera de la lista permitida
START TRANSACTION;
INSERT INTO BENEFICIARIO (dni, nombre, apellidos, fecha_nacimiento, telefono, num_seguridad_social, sexo, estado_civil, direccion, codigo_postal, id_localidad) VALUES ('11111111A', 'Prueba', 'Test', '1950-01-01', '600000000', '000000000001', 'Otro', 'Soltero', 'Calle Falsa 1', '28001', 1);
ROLLBACK;

-- P14 · DEBE FALLAR · Fecha de nacimiento imposible (la 04-01-1410 de Isabel en la p. 27)
START TRANSACTION;
INSERT INTO BENEFICIARIO (dni, nombre, apellidos, fecha_nacimiento, telefono, num_seguridad_social, sexo, estado_civil, direccion, codigo_postal, id_localidad) VALUES ('11111111A', 'Prueba', 'Test', '1410-01-04', '600000000', '000000000001', 'Hombre', 'Soltero', 'Calle Falsa 1', '28001', 1);
ROLLBACK;

-- P15 · DEBE FALLAR · Teléfono de 8 dígitos
START TRANSACTION;
INSERT INTO BENEFICIARIO (dni, nombre, apellidos, fecha_nacimiento, telefono, num_seguridad_social, sexo, estado_civil, direccion, codigo_postal, id_localidad) VALUES ('11111111A', 'Prueba', 'Test', '1950-01-01', '60000000', '000000000001', 'Hombre', 'Soltero', 'Calle Falsa 1', '28001', 1);
ROLLBACK;

-- P16 · DEBE FALLAR · Hora de la llamada de mañana fuera de rango (18:00 no es mañana)
START TRANSACTION;
UPDATE DATOS_INTERES SET hora_llamada_manana = '18:00:00' WHERE dni_beneficiario = '98192866R';
ROLLBACK;

-- P17 · DEBE FALLAR · Hora de la llamada de noche dentro del día (14:00 no es noche)
START TRANSACTION;
UPDATE DATOS_INTERES SET hora_llamada_noche = '14:00:00' WHERE dni_beneficiario = '98192866R';
ROLLBACK;

-- P18 · DEBE FALLAR · Franja de medicación que no existe
START TRANSACTION;
INSERT INTO AGENDA_MEDICACION (dni_beneficiario, medicamento, dosis, franja) VALUES ('98192866R', 'Paracetamol', '1 pastilla', 'MEDIODIA');
ROLLBACK;

-- P19 · DEBE FALLAR · El mismo medicamento dos veces en la misma franja (UNIQUE)
START TRANSACTION;
INSERT INTO AGENDA_MEDICACION (dni_beneficiario, medicamento, dosis, franja) VALUES ('98192866R', 'Depakine', '2 pastillas', 'MANANA');
ROLLBACK;

-- P20 · DEBE FALLAR · Tipo de llamada que no está en la lista
START TRANSACTION;
INSERT INTO LLAMADA_ENTRANTE (dni_beneficiario, id_usuario, tipo) VALUES ('98192866R', 1, 'SPAM');
ROLLBACK;

-- P21 · DEBE FALLAR · Llamada sin beneficiario (NOT NULL)
START TRANSACTION;
INSERT INTO LLAMADA_ENTRANTE (dni_beneficiario, id_usuario, tipo) VALUES (NULL, 1, 'CONVERSAR');
ROLLBACK;

-- P22 · DEBE FALLAR · Alerta CERRADA sin fecha de cierre
START TRANSACTION;
UPDATE ALERTA SET estado = 'CERRADA' WHERE id_alerta = 1;
ROLLBACK;

-- P23 · DEBE FALLAR · Alerta con fecha de cierre anterior a su apertura
START TRANSACTION;
UPDATE ALERTA SET estado = 'CERRADA', fecha_cierre = '2026-10-31 09:00:00' WHERE id_alerta = 1;
ROLLBACK;

-- P24 · DEBE FALLAR · Alerta con un estado que no existe
START TRANSACTION;
UPDATE ALERTA SET estado = 'PENDIENTE' WHERE id_alerta = 1;
ROLLBACK;

-- P25 · DEBE FALLAR · Dos localidades con el mismo nombre en la misma provincia (UNIQUE)
START TRANSACTION;
INSERT INTO LOCALIDAD (nombre, id_provincia) VALUES ('Madrid', 1);
ROLLBACK;

-- P26 · DEBE FUNCIONAR · Flujo válido: cerrar una alerta con una fecha de cierre coherente
START TRANSACTION;
UPDATE ALERTA SET estado = 'CERRADA', fecha_cierre = '2026-11-01 11:30:00' WHERE id_alerta = 1;
ROLLBACK;

-- P27 · DEBE FALLAR · Usuario con un rol que no existe
START TRANSACTION;
INSERT INTO USUARIO_SISTEMA (usuario, clave_hash, rol) VALUES ('intruso', 'x', 'SUPERMAN');
ROLLBACK;

-- P28 · DEBE FALLAR · Auditoría con una acción que no existe
START TRANSACTION;
INSERT INTO AUDITORIA (tabla_origen, id_registro, accion, id_usuario) VALUES ('BENEFICIARIO', '98192866R', 'LEER', 1);
ROLLBACK;

-- P29 · DEBE FALLAR · Auditoría de un operador que no existe (clave foránea)
START TRANSACTION;
INSERT INTO AUDITORIA (tabla_origen, id_registro, accion, id_usuario) VALUES ('BENEFICIARIO', '98192866R', 'UPDATE', 99);
ROLLBACK;

-- P30 · DEBE FUNCIONAR (la auditoría se conserva) · El registro de auditoría sobrevive a la baja del beneficiario
START TRANSACTION;
DELETE FROM BENEFICIARIO WHERE dni = '98192866R';
SELECT COUNT(*) AS filas_auditoria FROM AUDITORIA WHERE id_registro = '98192866R';   -- debe seguir siendo 1
ROLLBACK;

-- Consultas de comprobación (solo lectura)

-- C01 · Beneficiarios con más de un contacto (debe salir vacío)
SELECT dni_beneficiario, COUNT(*) AS contactos FROM CONTACTO GROUP BY dni_beneficiario HAVING COUNT(*) > 1;

-- C02 · Citas que apuntan a una llamada que no existe (debe salir vacío)
SELECT c.id_cita FROM CITA_MEDICA c LEFT JOIN LLAMADA_ENTRANTE l ON l.id_llamada_ent = c.id_llamada_ent WHERE c.id_llamada_ent IS NOT NULL AND l.id_llamada_ent IS NULL;

-- C03 · Histórico de hoy de llamadas entrantes por beneficiario y tipo (como la p. 48)
SELECT b.nombre, b.apellidos, l.tipo, COUNT(*) AS llamadas FROM LLAMADA_ENTRANTE l JOIN BENEFICIARIO b ON b.dni = l.dni_beneficiario WHERE DATE(l.fecha_hora) = CURDATE() GROUP BY b.nombre, b.apellidos, l.tipo ORDER BY l.tipo;

-- C04 · Llamadas previstas para la mañana (como la p. 37): debe salir Nicasio a las 10:00
SELECT b.nombre, b.apellidos, b.telefono, d.hora_llamada_manana FROM DATOS_INTERES d JOIN BENEFICIARIO b ON b.dni = d.dni_beneficiario WHERE d.hora_llamada_manana IS NOT NULL ORDER BY d.hora_llamada_manana;
