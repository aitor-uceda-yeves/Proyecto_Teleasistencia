-- =====================================================================
-- Sistema de teleasistencia · Fase 1 · Modelo de datos v2 (3FN)
-- IES Villaverde · 2º DAW · Bases de Datos
-- Requiere MySQL 8.0.16 o superior (antes, MySQL ignoraba los CHECK)
-- Convención de nombres: ver sección 7 de la memoria
-- =====================================================================
-- Fichero 1 de 3: borra y crea la base de datos y las 15 tablas.

DROP DATABASE IF EXISTS teleasistencia;
CREATE DATABASE teleasistencia CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci;
USE teleasistencia;

-- 1. PROVINCIA
-- Catálogo de provincias. Lo creamos para quitar la dependencia código postal → localidad → provincia que arrastraba la v1.
CREATE TABLE PROVINCIA (
    id_provincia INT AUTO_INCREMENT PRIMARY KEY,
    nombre       VARCHAR(60) NOT NULL,
    CONSTRAINT uq_provincia_nombre UNIQUE (nombre)
) ENGINE=InnoDB;

-- 2. LOCALIDAD
-- Catálogo de localidades. Cada localidad pertenece a una sola provincia y sustituye al texto libre de la v1.
CREATE TABLE LOCALIDAD (
    id_localidad INT AUTO_INCREMENT PRIMARY KEY,
    nombre       VARCHAR(100) NOT NULL,
    id_provincia INT NOT NULL,
    CONSTRAINT uq_localidad_nombre_provincia UNIQUE (nombre, id_provincia),
    CONSTRAINT fk_localidad_provincia FOREIGN KEY (id_provincia)
        REFERENCES PROVINCIA (id_provincia) ON DELETE RESTRICT
) ENGINE=InnoDB;

-- 3. RECURSOS_LOCALIDAD
-- Recursos del municipio (ambulatorio, ambulancia, urgencias, policía, bomberos). En la v2 cuelgan de la localidad y no del beneficiario.
CREATE TABLE RECURSOS_LOCALIDAD (
    id_localidad INT PRIMARY KEY,
    ambulatorio  BOOLEAN NOT NULL DEFAULT FALSE,
    ambulancia   BOOLEAN NOT NULL DEFAULT FALSE,
    urgencias    BOOLEAN NOT NULL DEFAULT FALSE,
    policia      BOOLEAN NOT NULL DEFAULT FALSE,
    bomberos     BOOLEAN NOT NULL DEFAULT FALSE,
    CONSTRAINT fk_recursos_localidad_localidad FOREIGN KEY (id_localidad)
        REFERENCES LOCALIDAD (id_localidad) ON DELETE CASCADE
) ENGINE=InnoDB;

-- 4. USUARIO_SISTEMA
-- Usuarios que entran por el login (p. 1–2). Registran llamadas y alertas y, según su rol (perfiles de la Fase 0), tienen unos permisos u otros.
CREATE TABLE USUARIO_SISTEMA (
    id_usuario INT AUTO_INCREMENT PRIMARY KEY,
    usuario    VARCHAR(50)  NOT NULL,
    clave_hash VARCHAR(255) NOT NULL,
    rol        VARCHAR(20)  NOT NULL DEFAULT 'OPERADOR',
    activo     BOOLEAN      NOT NULL DEFAULT TRUE,
    CONSTRAINT uq_usuario_sistema_usuario UNIQUE (usuario),
    CONSTRAINT ck_usuario_sistema_rol CHECK (rol IN
        ('ADMINISTRADOR', 'COORDINADOR', 'OPERADOR', 'TRABAJADOR_SOCIAL', 'PROFESORADO'))
) ENGINE=InnoDB;

-- 5. BENEFICIARIO
-- La persona atendida por el servicio. Su clave natural es el DNI y los campos salen del formulario de alta (p. 4).
CREATE TABLE BENEFICIARIO (
    dni                  CHAR(9) PRIMARY KEY,
    nombre               VARCHAR(50)  NOT NULL,
    apellidos            VARCHAR(100) NOT NULL,
    fecha_nacimiento     DATE         NOT NULL,
    telefono             CHAR(9)      NOT NULL,
    num_seguridad_social CHAR(12)     NOT NULL,
    sexo                 VARCHAR(10)  NOT NULL,
    estado_civil         VARCHAR(20)  NOT NULL,
    tipo_beneficiario    VARCHAR(30)  NOT NULL DEFAULT 'Mayor de 65',
    direccion            VARCHAR(150) NOT NULL,
    codigo_postal        CHAR(5)      NOT NULL,
    id_localidad         INT          NOT NULL,
    CONSTRAINT uq_beneficiario_num_seguridad_social UNIQUE (num_seguridad_social),
    CONSTRAINT ck_beneficiario_fecha_nacimiento CHECK (fecha_nacimiento >= '1900-01-01'),
    CONSTRAINT ck_beneficiario_telefono CHECK (CHAR_LENGTH(telefono) = 9),
    CONSTRAINT ck_beneficiario_num_seguridad_social CHECK (CHAR_LENGTH(num_seguridad_social) = 12),
    CONSTRAINT ck_beneficiario_sexo CHECK (sexo IN ('Hombre', 'Mujer')),
    CONSTRAINT ck_beneficiario_estado_civil CHECK (estado_civil IN ('Soltero', 'Casado', 'Divorciado', 'Viudo')),
    CONSTRAINT ck_beneficiario_codigo_postal CHECK (CHAR_LENGTH(codigo_postal) = 5),
    CONSTRAINT fk_beneficiario_localidad FOREIGN KEY (id_localidad)
        REFERENCES LOCALIDAD (id_localidad) ON DELETE RESTRICT
) ENGINE=InnoDB;

CREATE INDEX idx_beneficiario_apellidos_nombre ON BENEFICIARIO (apellidos, nombre);

-- 6. CONTACTO
-- Persona de contacto de un beneficiario (p. 6–7 y 32–34). La web solo deja asignar una, de ahí la UNIQUE sobre dni_beneficiario.
CREATE TABLE CONTACTO (
    id_contacto      INT AUTO_INCREMENT PRIMARY KEY,
    dni_beneficiario CHAR(9)      NOT NULL,
    nombre           VARCHAR(50)  NOT NULL,
    apellidos        VARCHAR(100) NOT NULL,
    telefono         CHAR(9)      NOT NULL,
    tipo_contacto    VARCHAR(30)  NOT NULL,
    direccion        VARCHAR(150) NULL,
    codigo_postal    CHAR(5)      NULL,
    id_localidad     INT          NULL,
    CONSTRAINT uq_contacto_dni_beneficiario UNIQUE (dni_beneficiario),
    CONSTRAINT ck_contacto_telefono CHECK (CHAR_LENGTH(telefono) = 9),
    CONSTRAINT ck_contacto_tipo_contacto CHECK (tipo_contacto IN ('Familiar', 'Amigo', 'Vecino', 'Otro')),
    CONSTRAINT ck_contacto_codigo_postal CHECK (codigo_postal IS NULL OR CHAR_LENGTH(codigo_postal) = 5),
    CONSTRAINT fk_contacto_beneficiario FOREIGN KEY (dni_beneficiario)
        REFERENCES BENEFICIARIO (dni) ON DELETE CASCADE,
    CONSTRAINT fk_contacto_localidad FOREIGN KEY (id_localidad)
        REFERENCES LOCALIDAD (id_localidad) ON DELETE SET NULL
) ENGINE=InnoDB;

-- 7. DATOS_INTERES
-- Horas preferentes de llamada (mañana, tarde y noche, p. 37–39). Es 1:1 con BENEFICIARIO, así que la PK es también FK.
CREATE TABLE DATOS_INTERES (
    dni_beneficiario    CHAR(9) PRIMARY KEY,
    hora_llamada_manana TIME NULL,
    hora_llamada_tarde  TIME NULL,
    hora_llamada_noche  TIME NULL,
    CONSTRAINT ck_datos_interes_hora_manana CHECK (hora_llamada_manana BETWEEN '08:00:00' AND '13:59:59'),
    CONSTRAINT ck_datos_interes_hora_tarde CHECK (hora_llamada_tarde BETWEEN '14:00:00' AND '20:59:59'),
    CONSTRAINT ck_datos_interes_hora_noche CHECK (hora_llamada_noche >= '21:00:00' OR hora_llamada_noche < '06:00:00'),
    CONSTRAINT fk_datos_interes_beneficiario FOREIGN KEY (dni_beneficiario)
        REFERENCES BENEFICIARIO (dni) ON DELETE CASCADE
) ENGINE=InnoDB;

-- 8. CONDICION_SALUD
-- Catálogo de enfermedades y alergias (p. 35). Así no se repiten textos y se pueden sacar estadísticas.
CREATE TABLE CONDICION_SALUD (
    id_condicion INT AUTO_INCREMENT PRIMARY KEY,
    nombre       VARCHAR(100) NOT NULL,
    tipo         VARCHAR(10)  NOT NULL,
    CONSTRAINT uq_condicion_salud_nombre_tipo UNIQUE (nombre, tipo),
    CONSTRAINT ck_condicion_salud_tipo CHECK (tipo IN ('ENFERMEDAD', 'ALERGIA'))
) ENGINE=InnoDB;

-- 9. BENEFICIARIO_CONDICION
-- Tabla de unión N:M entre beneficiario y condición de salud.
CREATE TABLE BENEFICIARIO_CONDICION (
    dni_beneficiario CHAR(9) NOT NULL,
    id_condicion     INT     NOT NULL,
    PRIMARY KEY (dni_beneficiario, id_condicion),
    CONSTRAINT fk_beneficiario_condicion_beneficiario FOREIGN KEY (dni_beneficiario)
        REFERENCES BENEFICIARIO (dni) ON DELETE CASCADE,
    CONSTRAINT fk_beneficiario_condicion_condicion_salud FOREIGN KEY (id_condicion)
        REFERENCES CONDICION_SALUD (id_condicion) ON DELETE RESTRICT
) ENGINE=InnoDB;

-- 10. AGENDA_MEDICACION
-- Medicación por franja horaria (p. 35). Cada fila es un medicamento en una franja; es la «agenda de medicación» de la rúbrica.
CREATE TABLE AGENDA_MEDICACION (
    id_medicacion    INT AUTO_INCREMENT PRIMARY KEY,
    dni_beneficiario CHAR(9)      NOT NULL,
    medicamento      VARCHAR(100) NOT NULL,
    dosis            VARCHAR(50)  NOT NULL,
    franja           VARCHAR(10)  NOT NULL,
    CONSTRAINT uq_agenda_medicacion_dni_medicamento_franja UNIQUE (dni_beneficiario, medicamento, franja),
    CONSTRAINT ck_agenda_medicacion_franja CHECK (franja IN ('MANANA', 'TARDE', 'NOCHE')),
    CONSTRAINT fk_agenda_medicacion_beneficiario FOREIGN KEY (dni_beneficiario)
        REFERENCES BENEFICIARIO (dni) ON DELETE CASCADE
) ENGINE=InnoDB;

-- 11. LLAMADA_ENTRANTE
-- Llamada que recibe el operador y registra para un beneficiario (p. 11–18, 42–51). El tipo es uno de los seis motivos del menú.
CREATE TABLE LLAMADA_ENTRANTE (
    id_llamada_ent   INT AUTO_INCREMENT PRIMARY KEY,
    dni_beneficiario CHAR(9)     NOT NULL,
    id_usuario       INT         NOT NULL,
    fecha_hora       DATETIME    NOT NULL DEFAULT CURRENT_TIMESTAMP,
    tipo             VARCHAR(30) NOT NULL,
    observaciones    TEXT,
    CONSTRAINT ck_llamada_entrante_tipo CHECK (tipo IN
        ('CONVERSAR', 'INFORMACION', 'CITA_MEDICA', 'ASISTENCIA_MEDICA', 'ACCIDENTE_DOMESTICO', 'OTROS')),
    CONSTRAINT fk_llamada_entrante_beneficiario FOREIGN KEY (dni_beneficiario)
        REFERENCES BENEFICIARIO (dni) ON DELETE CASCADE,
    CONSTRAINT fk_llamada_entrante_usuario_sistema FOREIGN KEY (id_usuario)
        REFERENCES USUARIO_SISTEMA (id_usuario) ON DELETE RESTRICT
) ENGINE=InnoDB;

CREATE INDEX idx_llamada_entrante_dni_fecha ON LLAMADA_ENTRANTE (dni_beneficiario, fecha_hora);

-- 12. LLAMADA_SALIENTE
-- Llamada que hace el operador a un beneficiario (p. 19–25, 52–61). También tiene seis tipos.
CREATE TABLE LLAMADA_SALIENTE (
    id_llamada_sal   INT AUTO_INCREMENT PRIMARY KEY,
    dni_beneficiario CHAR(9)     NOT NULL,
    id_usuario       INT         NOT NULL,
    fecha_hora       DATETIME    NOT NULL DEFAULT CURRENT_TIMESTAMP,
    tipo             VARCHAR(30) NOT NULL,
    observaciones    TEXT,
    CONSTRAINT ck_llamada_saliente_tipo CHECK (tipo IN
        ('RUTINARIA_MANANA', 'RUTINARIA_TARDE', 'RUTINARIA_NOCHE', 'RECORDATORIO_CITA',
         'FELICITACION_CUMPLEANOS', 'OTROS')),
    CONSTRAINT fk_llamada_saliente_beneficiario FOREIGN KEY (dni_beneficiario)
        REFERENCES BENEFICIARIO (dni) ON DELETE CASCADE,
    CONSTRAINT fk_llamada_saliente_usuario_sistema FOREIGN KEY (id_usuario)
        REFERENCES USUARIO_SISTEMA (id_usuario) ON DELETE RESTRICT
) ENGINE=InnoDB;

CREATE INDEX idx_llamada_saliente_dni_fecha ON LLAMADA_SALIENTE (dni_beneficiario, fecha_hora);

-- 13. CITA_MEDICA
-- Cita médica de un beneficiario (p. 18, 40). Puede nacer de una llamada entrante o registrarse directamente.
CREATE TABLE CITA_MEDICA (
    id_cita          INT AUTO_INCREMENT PRIMARY KEY,
    dni_beneficiario CHAR(9) NOT NULL,
    id_llamada_ent   INT     NULL,
    fecha            DATE    NOT NULL,
    hora             TIME    NULL,
    observaciones    TEXT,
    CONSTRAINT uq_cita_medica_id_llamada_ent UNIQUE (id_llamada_ent),
    CONSTRAINT fk_cita_medica_beneficiario FOREIGN KEY (dni_beneficiario)
        REFERENCES BENEFICIARIO (dni) ON DELETE CASCADE,
    CONSTRAINT fk_cita_medica_llamada_entrante FOREIGN KEY (id_llamada_ent)
        REFERENCES LLAMADA_ENTRANTE (id_llamada_ent) ON DELETE SET NULL
) ENGINE=InnoDB;

CREATE INDEX idx_cita_medica_dni_fecha ON CITA_MEDICA (dni_beneficiario, fecha);

-- 14. ALERTA
-- Incidencia que necesita seguimiento (accidente doméstico, asistencia médica…). Es la «alerta» de la rúbrica y sus estados y fechas se vigilan con CHECK.
CREATE TABLE ALERTA (
    id_alerta        INT AUTO_INCREMENT PRIMARY KEY,
    dni_beneficiario CHAR(9)     NOT NULL,
    id_llamada_ent   INT         NULL,
    id_usuario       INT         NOT NULL,
    tipo             VARCHAR(30) NOT NULL,
    estado           VARCHAR(10) NOT NULL DEFAULT 'ABIERTA',
    fecha_hora       DATETIME    NOT NULL DEFAULT CURRENT_TIMESTAMP,
    fecha_cierre     DATETIME    NULL,
    descripcion      TEXT,
    CONSTRAINT uq_alerta_id_llamada_ent UNIQUE (id_llamada_ent),
    CONSTRAINT ck_alerta_tipo CHECK (tipo IN ('ACCIDENTE_DOMESTICO', 'ASISTENCIA_MEDICA', 'OTROS')),
    CONSTRAINT ck_alerta_estado CHECK (estado IN ('ABIERTA', 'EN_CURSO', 'CERRADA')),
    CONSTRAINT ck_alerta_cierre CHECK (
        (estado = 'CERRADA' AND fecha_cierre IS NOT NULL)
        OR (estado <> 'CERRADA' AND fecha_cierre IS NULL)),
    CONSTRAINT ck_alerta_fechas CHECK (fecha_cierre IS NULL OR fecha_cierre >= fecha_hora),
    CONSTRAINT fk_alerta_beneficiario FOREIGN KEY (dni_beneficiario)
        REFERENCES BENEFICIARIO (dni) ON DELETE CASCADE,
    CONSTRAINT fk_alerta_llamada_entrante FOREIGN KEY (id_llamada_ent)
        REFERENCES LLAMADA_ENTRANTE (id_llamada_ent) ON DELETE SET NULL,
    CONSTRAINT fk_alerta_usuario_sistema FOREIGN KEY (id_usuario)
        REFERENCES USUARIO_SISTEMA (id_usuario) ON DELETE RESTRICT
) ENGINE=InnoDB;

CREATE INDEX idx_alerta_estado_fecha ON ALERTA (estado, fecha_hora);

-- 15. AUDITORIA
-- Registro de cambios (RNF-06 de la Fase 0): quién hizo qué y cuándo. No lleva FK hacia la fila afectada para que el registro sobreviva a un borrado, como la baja de un beneficiario.
CREATE TABLE AUDITORIA (
    id_auditoria BIGINT AUTO_INCREMENT PRIMARY KEY,
    tabla_origen VARCHAR(40) NOT NULL,
    id_registro  VARCHAR(40) NOT NULL,
    accion       VARCHAR(10) NOT NULL,
    id_usuario   INT         NOT NULL,
    fecha_hora   DATETIME    NOT NULL DEFAULT CURRENT_TIMESTAMP,
    detalle      TEXT,
    CONSTRAINT ck_auditoria_accion CHECK (accion IN ('INSERT', 'UPDATE', 'DELETE')),
    CONSTRAINT fk_auditoria_usuario_sistema FOREIGN KEY (id_usuario)
        REFERENCES USUARIO_SISTEMA (id_usuario) ON DELETE RESTRICT
) ENGINE=InnoDB;

CREATE INDEX idx_auditoria_tabla_registro ON AUDITORIA (tabla_origen, id_registro);
CREATE INDEX idx_auditoria_fecha ON AUDITORIA (fecha_hora);
