-- ============================================================================
-- HOSPITAL SANASALUD - ÁREA DE STAGING (POSTGRESQL)
-- ============================================================================

CREATE SCHEMA IF NOT EXISTS staging;
SET search_path TO staging;

-- ============================================================================
-- 1. LIMPIEZA DE TABLAS EXISTENTES
-- ============================================================================
DROP TABLE IF EXISTS stg_errores_calidad CASCADE;
DROP TABLE IF EXISTS stg_reporte_calidad CASCADE;
DROP TABLE IF EXISTS etl_control_cargas CASCADE;

DROP TABLE IF EXISTS stg_polizas_consolidadas CASCADE;
DROP TABLE IF EXISTS stg_raw_epidemiologia CASCADE;
DROP TABLE IF EXISTS stg_raw_polizas_seguros CASCADE;
DROP TABLE IF EXISTS stg_raw_historias_medicas CASCADE;

DROP TABLE IF EXISTS stg_oltp_detalle_factura CASCADE;
DROP TABLE IF EXISTS stg_oltp_factura CASCADE;
DROP TABLE IF EXISTS stg_oltp_ocupa CASCADE;
DROP TABLE IF EXISTS stg_oltp_realiza CASCADE;
DROP TABLE IF EXISTS stg_oltp_practica_personal CASCADE;
DROP TABLE IF EXISTS stg_oltp_practica_medicos CASCADE;
DROP TABLE IF EXISTS stg_oltp_practica CASCADE;
DROP TABLE IF EXISTS stg_oltp_prescribe_efecto CASCADE;
DROP TABLE IF EXISTS stg_oltp_prescribe CASCADE;
DROP TABLE IF EXISTS stg_oltp_ingreso CASCADE;
DROP TABLE IF EXISTS stg_oltp_paciente_poliza CASCADE;
DROP TABLE IF EXISTS stg_oltp_poliza CASCADE;
DROP TABLE IF EXISTS stg_oltp_aseguradora CASCADE;
DROP TABLE IF EXISTS stg_oltp_historia_medica CASCADE;
DROP TABLE IF EXISTS stg_oltp_pac CASCADE;
DROP TABLE IF EXISTS stg_oltp_efecto_secundario CASCADE;
DROP TABLE IF EXISTS stg_oltp_intervencion CASCADE;
DROP TABLE IF EXISTS stg_oltp_aplica CASCADE;
DROP TABLE IF EXISTS stg_oltp_tratamiento CASCADE;
DROP TABLE IF EXISTS stg_oltp_diagn CASCADE;
DROP TABLE IF EXISTS stg_oltp_enfermedad CASCADE;
DROP TABLE IF EXISTS stg_oltp_medicina CASCADE;
DROP TABLE IF EXISTS stg_oltp_cama CASCADE;
DROP TABLE IF EXISTS stg_oltp_personal_sanitario CASCADE;
DROP TABLE IF EXISTS stg_oltp_trabaja CASCADE;
DROP TABLE IF EXISTS stg_oltp_area CASCADE;
DROP TABLE IF EXISTS stg_oltp_tiene CASCADE;
DROP TABLE IF EXISTS stg_oltp_medico CASCADE;
DROP TABLE IF EXISTS stg_oltp_estado_civil CASCADE;
DROP TABLE IF EXISTS stg_oltp_sx CASCADE;
DROP TABLE IF EXISTS stg_oltp_especialidad CASCADE;
DROP TABLE IF EXISTS stg_oltp_provee CASCADE;
DROP TABLE IF EXISTS stg_oltp_tipo_provee CASCADE;
DROP TABLE IF EXISTS stg_oltp_ciudad CASCADE;
DROP TABLE IF EXISTS stg_oltp_estado CASCADE;

-- ============================================================================
-- 2. CONTROL DE CARGAS ETL (INICIAL / INCREMENTAL) Y REPORTE DE CALIDAD
-- ============================================================================

-- 2.1 Control de ejecuciones y marca de agua (watermark) para carga incremental
CREATE TABLE etl_control_cargas (
    id_lote SERIAL,
    tipo_carga VARCHAR(20) NOT NULL CHECK (tipo_carga IN ('INICIAL', 'INCREMENTAL')),
    proceso VARCHAR(100) NOT NULL,
    fecha_inicio TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    fecha_fin TIMESTAMP,
    watermark_fecha DATE,
    estado VARCHAR(20) NOT NULL DEFAULT 'EN_PROCESO' CHECK (estado IN ('EN_PROCESO', 'EXITOSO', 'FALLIDO')),
    observaciones TEXT,
    CONSTRAINT etl_control_cargas_pk PRIMARY KEY (id_lote)
);

-- 2.2 Reporte resumen de calidad por fuente y corrida (exigido en Actividad 3)
CREATE TABLE stg_reporte_calidad (
    id_reporte SERIAL,
    id_lote INTEGER,
    fecha_ejecucion TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    fuente_datos VARCHAR(100) NOT NULL,
    tabla_destino VARCHAR(100) NOT NULL,
    registros_leidos INTEGER NOT NULL DEFAULT 0,
    registros_cargados INTEGER NOT NULL DEFAULT 0,
    registros_rechazados INTEGER NOT NULL DEFAULT 0,
    registros_corregidos INTEGER NOT NULL DEFAULT 0,
    registros_actualizados INTEGER NOT NULL DEFAULT 0,
    registros_eliminados INTEGER NOT NULL DEFAULT 0,
    observaciones TEXT,
    CONSTRAINT stg_reporte_calidad_pk PRIMARY KEY (id_reporte)
);

-- 2.3 Bitácora detallada de anomalías, correcciones y rechazos
CREATE TABLE stg_errores_calidad (
    id_error SERIAL,
    id_lote INTEGER,
    fecha_error TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    fuente_datos VARCHAR(100) NOT NULL,
    clave_natural VARCHAR(100),
    campo_afectado VARCHAR(100),
    valor_original TEXT,
    regla_violada VARCHAR(250) NOT NULL,
    accion_tomada VARCHAR(50) NOT NULL CHECK (accion_tomada IN ('RECHAZADO', 'CORREGIDO', 'IMPUTADO')),
    valor_corregido TEXT,
    CONSTRAINT stg_errores_calidad_pk PRIMARY KEY (id_error)
);

-- ============================================================================
-- 3. EXTRACCIÓN DE ARCHIVOS PLANOS (CAPA RAW EN TEXTO + CONSOLIDACIÓN)
-- ============================================================================

-- 3.1 HISTORIAS_MEDICAS.csv (separador ';')
CREATE TABLE stg_raw_historias_medicas (
    cedula VARCHAR(100),
    edad VARCHAR(50),
    peso_actual VARCHAR(50),
    peso_ideal VARCHAR(50),
    tension VARCHAR(50),
    tipo_sangre VARCHAR(50),
    fumador VARCHAR(50),
    hipertenso VARCHAR(50),
    artritis VARCHAR(50),
    osteoporosis VARCHAR(50),
    diabetes VARCHAR(50),
    prob_respiratorios VARCHAR(50),
    fecha VARCHAR(50),
    id_lote INTEGER,
    fecha_extraccion TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- 3.2 POLIZAS_DE_SEGUROS.csv (separador ';')
CREATE TABLE stg_raw_polizas_seguros (
    cedula VARCHAR(100),
    empresa VARCHAR(200),
    titular VARCHAR(50),
    tipo_poliza VARCHAR(50),
    hospitalizacion VARCHAR(50),
    cirugia VARCHAR(50),
    maternidad VARCHAR(50),
    radiografias VARCHAR(50),
    examenes VARCHAR(50),
    ambulancia VARCHAR(50),
    cobertura VARCHAR(100),
    aprobada VARCHAR(50),
    id_lote INTEGER,
    fecha_extraccion TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- 3.3 EPIDEMIOLOGIA.txt (incluye fecha_registro según Modificación 11)
CREATE TABLE stg_raw_epidemiologia (
    estado VARCHAR(200),
    cant_hab VARCHAR(100),
    enfermedad VARCHAR(200),
    cant_casos VARCHAR(100),
    sit_actual VARCHAR(100),
    fecha_registro VARCHAR(50),
    id_lote INTEGER,
    fecha_extraccion TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- 3.4 Tabla intermedia de consolidación de pólizas (CSV limpio + OLTP deduplicado)
CREATE TABLE stg_polizas_consolidadas (
    ci_pac NUMERIC,
    numero_poliza VARCHAR(100),
    nombre_aseguradora VARCHAR(200),
    tipo_poliza VARCHAR(50),
    indicador_titular SMALLINT,
    indicador_hospitalizacion SMALLINT,
    indicador_cirugia SMALLINT,
    indicador_maternidad SMALLINT,
    indicador_radiografias SMALLINT,
    indicador_examenes SMALLINT,
    indicador_ambulancia SMALLINT,
    cobertura NUMERIC(12,2),
    indicador_aprobada SMALLINT,
    origen_dato VARCHAR(30), -- 'CSV_Y_OLTP', 'SOLO_OLTP', 'SOLO_CSV'
    id_lote INTEGER,
    fecha_consolidacion TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- ============================================================================
-- 4. EXTRACCIÓN OLTP - GEOGRAFÍA, CATÁLOGOS, PERSONAL E INFRAESTRUCTURA
-- ============================================================================

-- 4.1 Geografía y Proveedores
CREATE TABLE stg_oltp_estado (
    id_estado NUMERIC,
    nombre VARCHAR(500),
    id_lote INTEGER,
    fecha_extraccion TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE stg_oltp_ciudad (
    id_ciudad NUMERIC,
    nombre VARCHAR(500),
    id_estado NUMERIC,
    id_lote INTEGER,
    fecha_extraccion TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE stg_oltp_tipo_provee (
    id_tipo NUMERIC,
    descripcion VARCHAR(500),
    id_lote INTEGER,
    fecha_extraccion TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE stg_oltp_provee (
    id_provee NUMERIC,
    nombre VARCHAR(500),
    rif VARCHAR(500),
    telefono VARCHAR(500),
    fax VARCHAR(500),
    id_tipo NUMERIC,
    id_ciudad NUMERIC,
    direccion VARCHAR(500),
    id_lote INTEGER,
    fecha_extraccion TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- 4.2 Catálogos Demográficos y Especialidades
CREATE TABLE stg_oltp_especialidad (
    id_especialidad NUMERIC,
    descripcion VARCHAR(500),
    id_lote INTEGER,
    fecha_extraccion TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE stg_oltp_sx (
    id_sx NUMERIC,
    descripcion VARCHAR(500),
    id_lote INTEGER,
    fecha_extraccion TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE stg_oltp_estado_civil (
    id_estado_civil NUMERIC,
    descripcion VARCHAR(500),
    id_lote INTEGER,
    fecha_extraccion TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- 4.3 Personal Médico, Sanitario, Áreas y Camas
CREATE TABLE stg_oltp_medico (
    ci_medico NUMERIC,
    cod_colegio_medico NUMERIC,
    nombre VARCHAR(500),
    apellido VARCHAR(500),
    f_nacimiento DATE,
    f_contratacion DATE,
    id_sx NUMERIC,
    id_estado_civil NUMERIC,
    id_especialidad NUMERIC,
    id_ciudad NUMERIC,
    id_lote INTEGER,
    fecha_extraccion TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE stg_oltp_tiene (
    ci_medico NUMERIC,
    id_especialidad NUMERIC,
    anos_experiencia NUMERIC,
    id_lote INTEGER,
    fecha_extraccion TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE stg_oltp_area (
    id_area NUMERIC,
    id_especialidad NUMERIC,
    ci_medico_encargado NUMERIC,
    piso NUMERIC,
    id_lote INTEGER,
    fecha_extraccion TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE stg_oltp_trabaja (
    id_medico NUMERIC,
    id_area NUMERIC,
    f DATE,
    id_lote INTEGER,
    fecha_extraccion TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE stg_oltp_personal_sanitario (
    ci_personal NUMERIC,
    nombre VARCHAR(500),
    apellido VARCHAR(500),
    funcion VARCHAR(500),
    id_area NUMERIC,
    id_lote INTEGER,
    fecha_extraccion TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE stg_oltp_cama (
    id_number_cama NUMERIC,
    id_area_hospital NUMERIC,
    pasillo NUMERIC,
    id_lote INTEGER,
    fecha_extraccion TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- 4.4 Catálogos Clínicos
CREATE TABLE stg_oltp_medicina (
    id_medicina NUMERIC,
    nombre VARCHAR(500),
    presentacion VARCHAR(500),
    unidad_medida VARCHAR(100),
    posologia VARCHAR(500),
    efectos_secundarios VARCHAR(500),
    id_provee NUMERIC,
    id_lote INTEGER,
    fecha_extraccion TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE stg_oltp_enfermedad (
    id_enfermedad NUMERIC,
    nombre VARCHAR(200),
    id_lote INTEGER,
    fecha_extraccion TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE stg_oltp_diagn (
    id_diagn NUMERIC,
    tipo VARCHAR(500),
    nombre VARCHAR(500),
    descripcion VARCHAR(500),
    costo FLOAT,
    id_lote INTEGER,
    fecha_extraccion TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE stg_oltp_tratamiento (
    id_tratamiento NUMERIC,
    descripcion VARCHAR(500),
    costo FLOAT,
    id_lote INTEGER,
    fecha_extraccion TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE stg_oltp_aplica (
    id_medicina NUMERIC,
    id_tratamiento NUMERIC,
    cant_dias NUMERIC,
    f_inicio DATE,
    f_fin DATE,
    id_lote INTEGER,
    fecha_extraccion TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE stg_oltp_intervencion (
    id_intervencion NUMERIC,
    descripcion VARCHAR(500),
    tipo VARCHAR(500),
    id_lote INTEGER,
    fecha_extraccion TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE stg_oltp_efecto_secundario (
    id_efecto NUMERIC,
    descripcion VARCHAR(500),
    id_lote INTEGER,
    fecha_extraccion TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- 4.5 Pacientes, Historias Médicas y Pólizas
CREATE TABLE stg_oltp_pac (
    ci_pac NUMERIC,
    nombre VARCHAR(500),
    apellido VARCHAR(500),
    f_nacimiento DATE,
    tipo_sangre VARCHAR(500),
    nacionalidad VARCHAR(500),
    id_estado_civil NUMERIC,
    id_sx NUMERIC,
    id_ciudad NUMERIC,
    id_lote INTEGER,
    fecha_extraccion TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE stg_oltp_historia_medica (
    id_historia NUMERIC,
    ci_pac NUMERIC,
    f_elaboracion DATE,
    id_lote INTEGER,
    fecha_extraccion TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE stg_oltp_aseguradora (
    id_aseguradora NUMERIC,
    nombre VARCHAR(500),
    id_lote INTEGER,
    fecha_extraccion TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE stg_oltp_poliza (
    id_poliza NUMERIC,
    numero_poliza VARCHAR(100),
    id_aseguradora NUMERIC,
    titular VARCHAR(500),
    tipo_poliza VARCHAR(50),
    hospitalizacion VARCHAR(10),
    cirugia VARCHAR(10),
    maternidad VARCHAR(10),
    radiografias VARCHAR(10),
    examenes VARCHAR(10),
    ambulancia VARCHAR(10),
    cobertura FLOAT,
    aprobada VARCHAR(50),
    id_lote INTEGER,
    fecha_extraccion TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE stg_oltp_paciente_poliza (
    ci_pac NUMERIC,
    id_poliza NUMERIC,
    id_lote INTEGER,
    fecha_extraccion TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- 4.6 Procesos Transaccionales (Ingresos, Tratamientos, Intervenciones, Diagnósticos y Camas)
CREATE TABLE stg_oltp_ingreso (
    id_ingreso NUMERIC,
    ci_pac NUMERIC,
    f_ingreso DATE,
    f_egreso DATE,
    id_lote INTEGER,
    fecha_extraccion TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE stg_oltp_prescribe (
    id_prescribe NUMERIC,
    ci_medico NUMERIC,
    ci_pac NUMERIC,
    id_tratamiento NUMERIC,
    id_ingreso NUMERIC,
    f_elaboracion DATE,
    dosis_unitaria NUMERIC(10,2),
    frecuencia_diaria NUMERIC,
    dias_aplicacion NUMERIC,
    id_lote INTEGER,
    fecha_extraccion TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE stg_oltp_prescribe_efecto (
    id_prescribe NUMERIC,
    id_efecto NUMERIC,
    f_aparicion DATE,
    id_lote INTEGER,
    fecha_extraccion TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE stg_oltp_practica (
    id_practica NUMERIC,
    ci_pac NUMERIC,
    id_intervencion NUMERIC,
    id_ingreso NUMERIC,
    f DATE,
    riesgo VARCHAR(500),
    duracion NUMERIC,
    gasto_equipos FLOAT,
    costo FLOAT,
    honorario_equipo FLOAT,
    id_lote INTEGER,
    fecha_extraccion TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE stg_oltp_practica_medicos (
    id_practica NUMERIC,
    ci_medico NUMERIC,
    id_lote INTEGER,
    fecha_extraccion TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE stg_oltp_practica_personal (
    id_practica NUMERIC,
    ci_personal NUMERIC,
    id_lote INTEGER,
    fecha_extraccion TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE stg_oltp_realiza (
    ci_medico NUMERIC,
    ci_pac NUMERIC,
    id_diagn NUMERIC,
    id_ingreso NUMERIC,
    id_enfermedad NUMERIC,
    f_elaboracion DATE,
    id_lote INTEGER,
    fecha_extraccion TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE stg_oltp_ocupa (
    ci_pac NUMERIC,
    id_number_cama NUMERIC,
    id_ingreso NUMERIC,
    f_inicio DATE,
    f_fin DATE,
    cantidad_dias NUMERIC,
    dias_cubiertos_seguro NUMERIC,
    costo_diario NUMERIC,
    status VARCHAR(500),
    id_lote INTEGER,
    fecha_extraccion TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- 4.7 Módulo de Facturación
CREATE TABLE stg_oltp_factura (
    id_factura NUMERIC,
    id_ingreso NUMERIC,
    ci_pac NUMERIC,
    id_aseguradora NUMERIC,
    f_emision DATE,
    f_pago DATE,
    estado_pago VARCHAR(50),
    id_lote INTEGER,
    fecha_extraccion TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE stg_oltp_detalle_factura (
    id_detalle NUMERIC,
    id_factura NUMERIC,
    tipo_servicio VARCHAR(100),
    id_servicio NUMERIC,
    monto FLOAT,
    id_lote INTEGER,
    fecha_extraccion TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- ============================================================================
-- 5. ÍNDICES DE APOYO PARA TRANSFORMACIONES Y CONSOLIDACIÓN EN PENTAHO
-- ============================================================================

-- Control y calidad
CREATE INDEX idx_stg_rep_calidad_lote     ON stg_reporte_calidad (id_lote, fuente_datos);
CREATE INDEX idx_stg_err_calidad_lote     ON stg_errores_calidad (id_lote, fuente_datos);

-- Archivos planos y consolidación de pólizas
CREATE INDEX idx_stg_raw_hist_cedula      ON stg_raw_historias_medicas (cedula);
CREATE INDEX idx_stg_raw_pol_cedula       ON stg_raw_polizas_seguros (cedula, empresa);
CREATE INDEX idx_stg_raw_epi_estado       ON stg_raw_epidemiologia (estado, enfermedad);
CREATE INDEX idx_stg_pol_cons_pac         ON stg_polizas_consolidadas (ci_pac, tipo_poliza);

-- Cruces principales del OLTP en staging
CREATE INDEX idx_stg_pac_ci               ON stg_oltp_pac (ci_pac);
CREATE INDEX idx_stg_med_ci               ON stg_oltp_medico (ci_medico);
CREATE INDEX idx_stg_pers_ci              ON stg_oltp_personal_sanitario (ci_personal);
CREATE INDEX idx_stg_ing_id               ON stg_oltp_ingreso (id_ingreso, ci_pac);
CREATE INDEX idx_stg_presc_id             ON stg_oltp_prescribe (id_prescribe, id_ingreso);
CREATE INDEX idx_stg_prac_id              ON stg_oltp_practica (id_practica, id_ingreso);
CREATE INDEX idx_stg_prac_med             ON stg_oltp_practica_medicos (id_practica, ci_medico);
CREATE INDEX idx_stg_prac_pers            ON stg_oltp_practica_personal (id_practica, ci_personal);
CREATE INDEX idx_stg_realiza_ing          ON stg_oltp_realiza (id_ingreso, ci_pac);
CREATE INDEX idx_stg_ocupa_ing            ON stg_oltp_ocupa (id_ingreso, ci_pac);
CREATE INDEX idx_stg_fact_id              ON stg_oltp_factura (id_factura, id_ingreso);
CREATE INDEX idx_stg_det_fact_id          ON stg_oltp_detalle_factura (id_factura);