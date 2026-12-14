-- =====================================================================
-- Sistema de teleasistencia · Fase 1 · Modelo de datos v2 (3FN)
-- IES Villaverde · 2º DAW · Bases de Datos
-- Requiere MySQL 8.0.16 o superior (antes, MySQL ignoraba los CHECK)
-- Convención de nombres: ver sección 7 de la memoria
-- =====================================================================
-- Fichero 2 de 3: datos de prueba. Ejecutar después de teleasistencia_v2_schema.sql

USE teleasistencia;

-- Provincias y localidades (nombres normalizados: la web muestra 'madrid' en minúsculas y 'Alava/Araba')
INSERT INTO PROVINCIA (nombre) VALUES ('Madrid'), ('Ciudad Real'), ('Vizcaya'), ('Valladolid'), ('Álava');

INSERT INTO LOCALIDAD (nombre, id_provincia) VALUES
    ('Madrid',      (SELECT id_provincia FROM PROVINCIA WHERE nombre = 'Madrid')),
    ('Puertollano', (SELECT id_provincia FROM PROVINCIA WHERE nombre = 'Ciudad Real')),
    ('Barakaldo',   (SELECT id_provincia FROM PROVINCIA WHERE nombre = 'Vizcaya')),
    ('Valladolid',  (SELECT id_provincia FROM PROVINCIA WHERE nombre = 'Valladolid')),
    ('Alcobendas',  (SELECT id_provincia FROM PROVINCIA WHERE nombre = 'Madrid')),
    ('Vitoria',     (SELECT id_provincia FROM PROVINCIA WHERE nombre = 'Álava'));

-- Recursos del municipio (p. 36): solo Madrid tiene 'Sí' en todo
INSERT INTO RECURSOS_LOCALIDAD (id_localidad, ambulatorio, ambulancia, urgencias, policia, bomberos)
SELECT id_localidad, TRUE, TRUE, TRUE, TRUE, TRUE FROM LOCALIDAD WHERE nombre = 'Madrid';

-- Operador de la web (p. 2: 'Estás identificado como JAH'). El hash es solo un ejemplo, no una clave real.
INSERT INTO USUARIO_SISTEMA (usuario, clave_hash, rol) VALUES
    ('JAH',   '$2y$10$ejemplo.de.hash.no.real.para.pruebas', 'OPERADOR'),
    ('admin', '$2y$10$ejemplo.de.hash.no.real.para.pruebas', 'ADMINISTRADOR');   -- inventado, para probar roles y auditoría

-- Beneficiarios (p. 27). Fechas pasadas de DD-MM-AAAA a AAAA-MM-DD.
INSERT INTO BENEFICIARIO (dni, nombre, apellidos, fecha_nacimiento, telefono, num_seguridad_social,
                          sexo, estado_civil, tipo_beneficiario, direccion, codigo_postal, id_localidad) VALUES
('98192866R', 'Nicasio', 'Fernandez Gomez', '1960-11-13', '678435698', '123456789098', 'Hombre', 'Viudo',
    'Mayor de 65', 'Unanimidad 30', '28041', (SELECT id_localidad FROM LOCALIDAD WHERE nombre = 'Madrid')),
('60121438J', 'Pilar', 'Garcia', '1961-05-04', '645781293', '067420745632', 'Mujer', 'Soltero',
    'Mayor de 65', 'Don Quijote', '27076', (SELECT id_localidad FROM LOCALIDAD WHERE nombre = 'Puertollano')),
-- OJO: el CP 23056 no es de Vizcaya (23 = Jaén). Lo dejamos como aparece en la web y lo anotamos en la memoria.
('Y6517210J', 'Carmen', 'Iturriaga', '1942-02-03', '673832910', '043768173278', 'Mujer', 'Divorciado',
    'Mayor de 65', 'Eduardo Barreiros', '23056', (SELECT id_localidad FROM LOCALIDAD WHERE nombre = 'Barakaldo')),
-- OJO: la web muestra 04-01-1410 (imposible). Usamos 1940 como valor provisional; con 1410 el CHECK lo rechaza (prueba P14).
('66804525J', 'Isabel', 'La Catolica', '1940-01-04', '123097634', '096693555071', 'Mujer', 'Casado',
    'Mayor de 65', 'Palacio Real 23', '28041', (SELECT id_localidad FROM LOCALIDAD WHERE nombre = 'Valladolid')),
('Y6479633H', 'Paquita', 'La del barrio', '1956-05-07', '678347620', '267317805664', 'Mujer', 'Soltero',
    'Mayor de 65', 'Puerto Real 12', '28045', (SELECT id_localidad FROM LOCALIDAD WHERE nombre = 'Alcobendas')),
('Z5633763X', 'Benito', 'Perez Galdos', '1943-05-07', '675981243', '479161600716', 'Hombre', 'Viudo',
    'Mayor de 65', 'Calle del Gato 32', '28020', (SELECT id_localidad FROM LOCALIDAD WHERE nombre = 'Madrid'));

-- Contacto de Nicasio (p. 32-34)
INSERT INTO CONTACTO (dni_beneficiario, nombre, apellidos, telefono, tipo_contacto, direccion, codigo_postal, id_localidad)
VALUES ('98192866R', 'Sinforosa', 'Gomez Torres', '876324589', 'Familiar', 'real 43', '28041',
        (SELECT id_localidad FROM LOCALIDAD WHERE nombre = 'Vitoria'));

-- Datos de interés de Nicasio (p. 37-39): 10:00, 17:00 y 21:00
INSERT INTO DATOS_INTERES (dni_beneficiario, hora_llamada_manana, hora_llamada_tarde, hora_llamada_noche)
VALUES ('98192866R', '10:00:00', '17:00:00', '21:00:00');

-- Enfermedades de Nicasio (p. 35). La web las guarda en un texto libre; aquí las separamos una a una.
-- Alergias: la web pone 'ninguna', así que no hay filas de tipo ALERGIA.
INSERT INTO CONDICION_SALUD (nombre, tipo) VALUES
    ('Hipertensión', 'ENFERMEDAD'),
    ('Diabetes', 'ENFERMEDAD'),
    ('Artrosis en rodillas y cadera', 'ENFERMEDAD'),
    ('Pérdida de visión', 'ENFERMEDAD'),
    ('Mareos ocasionales', 'ENFERMEDAD'),
    ('Movilidad reducida (usa bastón)', 'ENFERMEDAD');

INSERT INTO BENEFICIARIO_CONDICION (dni_beneficiario, id_condicion)
SELECT '98192866R', id_condicion FROM CONDICION_SALUD;

-- Medicación de Nicasio (p. 35): mañana y noche; por la tarde 'no toma', así que no hay fila
INSERT INTO AGENDA_MEDICACION (dni_beneficiario, medicamento, dosis, franja) VALUES
    ('98192866R', 'Depakine', '1 pastilla (5 ml)', 'MANANA'),
    ('98192866R', 'Diazepam', '1 pastilla', 'NOCHE');

-- ---------------------------------------------------------------------------
-- DATOS INVENTADOS (no salen de las capturas: los listados de llamadas salen vacíos en la web).
-- Los necesitamos para poder probar relaciones, cascadas y consultas.
-- ---------------------------------------------------------------------------
INSERT INTO LLAMADA_ENTRANTE (dni_beneficiario, id_usuario, fecha_hora, tipo, observaciones) VALUES
    ('98192866R', 1, CURRENT_TIMESTAMP,        'CONVERSAR',           'Llamada de compañía'),
    ('60121438J', 1, '2026-11-02 09:30:00',    'CITA_MEDICA',         'Pide cita con el médico de cabecera'),
    ('98192866R', 1, '2026-11-01 10:00:00',    'ACCIDENTE_DOMESTICO', 'Caída en el baño');

INSERT INTO LLAMADA_SALIENTE (dni_beneficiario, id_usuario, fecha_hora, tipo, observaciones) VALUES
    ('98192866R', 1, CURRENT_TIMESTAMP, 'RUTINARIA_MANANA', 'Todo bien');

INSERT INTO CITA_MEDICA (dni_beneficiario, id_llamada_ent, fecha, hora, observaciones) VALUES
    ('60121438J', 2, '2026-11-10', '11:15:00', 'Revisión');

INSERT INTO ALERTA (dni_beneficiario, id_llamada_ent, id_usuario, tipo, estado, fecha_hora, descripcion) VALUES
    ('98192866R', 3, 1, 'ACCIDENTE_DOMESTICO', 'ABIERTA', '2026-11-01 10:00:00', 'Se envía ambulancia');

INSERT INTO AUDITORIA (tabla_origen, id_registro, accion, id_usuario, fecha_hora, detalle) VALUES
    ('BENEFICIARIO', '98192866R', 'UPDATE', 2, '2026-11-02 12:00:00', 'Cambio de teléfono');
