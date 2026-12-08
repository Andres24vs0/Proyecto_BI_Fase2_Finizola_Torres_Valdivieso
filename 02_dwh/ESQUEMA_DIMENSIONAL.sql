-- ============================================================================
-- HOSPITAL SANASALUD - DATA WAREHOUSE (ESQUEMA DIMENSIONAL - POSTGRESQL)
-- ============================================================================

CREATE SCHEMA IF NOT EXISTS dwh;
SET search_path TO dwh;

-- ============================================================================
-- 1. LIMPIEZA DE TABLAS EXISTENTES (ORDEN INVERSO DE DEPENDENCIAS)
-- ============================================================================
DROP TABLE IF EXISTS Hecho_Epidemiologia CASCADE;
DROP TABLE IF EXISTS Hecho_Historia_Medica CASCADE;
DROP TABLE IF EXISTS Hecho_Hospitalizacion CASCADE;
DROP TABLE IF EXISTS Hecho_Efecto_Secundario_Tratamiento CASCADE;
DROP TABLE IF EXISTS Hecho_Tratamiento CASCADE;
DROP TABLE IF EXISTS Hecho_Diagnostico CASCADE;
DROP TABLE IF EXISTS Hecho_Intervencion CASCADE;
DROP TABLE IF EXISTS Hecho_Facturacion CASCADE;

DROP TABLE IF EXISTS Puente_Polizas CASCADE;
DROP TABLE IF EXISTS Puente_Personal_Sanitario CASCADE;
DROP TABLE IF EXISTS Puente_Medicos CASCADE;

DROP TABLE IF EXISTS Dim_Grupo_Polizas CASCADE;
DROP TABLE IF EXISTS Dim_Equipo_Personal_Sanitario CASCADE;
DROP TABLE IF EXISTS Dim_Equipo_Medicos CASCADE;
DROP TABLE IF EXISTS Dim_Situacion_Epidemiologica CASCADE;
DROP TABLE IF EXISTS Dim_Poliza CASCADE;
DROP TABLE IF EXISTS Dim_Aseguradora CASCADE;
DROP TABLE IF EXISTS Dim_Estado_Hospitalizacion CASCADE;
DROP TABLE IF EXISTS Dim_Estado_Factura CASCADE;
DROP TABLE IF EXISTS Dim_Tipo_Servicio CASCADE;
DROP TABLE IF EXISTS Dim_Cama CASCADE;
DROP TABLE IF EXISTS Dim_Enfermedad CASCADE;
DROP TABLE IF EXISTS Dim_Efecto_Secundario CASCADE;
DROP TABLE IF EXISTS Dim_Medicina CASCADE;
DROP TABLE IF EXISTS Dim_Tratamiento CASCADE;
DROP TABLE IF EXISTS Dim_Diagnostico CASCADE;
DROP TABLE IF EXISTS Dim_Intervencion CASCADE;
DROP TABLE IF EXISTS Dim_Personal_Sanitario CASCADE;
DROP TABLE IF EXISTS Dim_Medico CASCADE;
DROP TABLE IF EXISTS Dim_Paciente CASCADE;
DROP TABLE IF EXISTS Dim_Tiempo CASCADE;

-- ============================================================================
-- 2. DIMENSIONES DE CONTEXTO
-- ============================================================================

-- 2.1 Dim_Tiempo (SCD Tipo 1 | SK formato YYYYMMDD)
CREATE TABLE Dim_Tiempo (
    sk_tiempo INTEGER NOT NULL,
    fecha_completa DATE NOT NULL UNIQUE,
    año INTEGER NOT NULL,
    semestre SMALLINT NOT NULL,
    trimestre SMALLINT NOT NULL,
    numero_mes SMALLINT NOT NULL,
    nombre_mes VARCHAR(20) NOT NULL,
    numero_semana_año SMALLINT NOT NULL,
    numero_semana_mes SMALLINT NOT NULL,
    numero_dia_semana SMALLINT NOT NULL,
    nombre_dia_semana VARCHAR(20) NOT NULL,
    dia_mes SMALLINT NOT NULL,
    dia_año SMALLINT NOT NULL,
    indicador_fin_semana SMALLINT NOT NULL CHECK (indicador_fin_semana IN (0, 1)),
    CONSTRAINT Dim_Tiempo_PK PRIMARY KEY (sk_tiempo)
);

-- 2.2 Dim_Paciente (SCD Tipo 2)
CREATE TABLE Dim_Paciente (
    sk_paciente SERIAL,
    ci_paciente NUMERIC NOT NULL,
    nombre VARCHAR(150),
    apellido VARCHAR(150),
    fecha_nacimiento DATE,
    tipo_sangre VARCHAR(10),
    nacionalidad VARCHAR(20),
    indicador_fumador SMALLINT CHECK (indicador_fumador IN (0, 1)),
    indicador_hipertenso SMALLINT CHECK (indicador_hipertenso IN (0, 1)),
    indicador_artritis SMALLINT CHECK (indicador_artritis IN (0, 1)),
    indicador_osteoporosis SMALLINT CHECK (indicador_osteoporosis IN (0, 1)),
    indicador_diabetes SMALLINT CHECK (indicador_diabetes IN (0, 1)),
    indicador_problemas_respiratorios SMALLINT CHECK (indicador_problemas_respiratorios IN (0, 1)),
    id_sx NUMERIC,
    descripcion_sx VARCHAR(50),
    id_estado_civil NUMERIC,
    descripcion_estado_civil VARCHAR(50),
    id_estado NUMERIC,
    nombre_estado VARCHAR(150),
    id_ciudad NUMERIC,
    nombre_ciudad VARCHAR(150),
    fecha_inicio DATE NOT NULL,
    fecha_fin DATE,
    indicador_actual SMALLINT NOT NULL DEFAULT 1 CHECK (indicador_actual IN (0, 1)),
    CONSTRAINT Dim_Paciente_PK PRIMARY KEY (sk_paciente)
);

-- 2.3 Dim_Medico (SCD Tipo 2)
CREATE TABLE Dim_Medico (
    sk_medico SERIAL,
    ci_medico NUMERIC NOT NULL,
    codigo_colegio_medico NUMERIC,
    nombre VARCHAR(150),
    apellido VARCHAR(150),
    fecha_nacimiento DATE,
    fecha_contratacion DATE,
    id_especialidad_principal NUMERIC,
    descripcion_especialidad_principal VARCHAR(200),
    años_experiencia_especialidad_principal NUMERIC,
    piso_area NUMERIC,
    id_especialidad_area NUMERIC,
    descripcion_especialidad_area VARCHAR(200),
    ci_medico_jefe_area NUMERIC,
    nombre_medico_jefe_area VARCHAR(300),
    id_sx NUMERIC,
    descripcion_sx VARCHAR(50),
    id_estado_civil NUMERIC,
    descripcion_estado_civil VARCHAR(50),
    id_estado NUMERIC,
    nombre_estado VARCHAR(150),
    id_ciudad NUMERIC,
    nombre_ciudad VARCHAR(150),
    fecha_inicio DATE NOT NULL,
    fecha_fin DATE,
    indicador_actual SMALLINT NOT NULL DEFAULT 1 CHECK (indicador_actual IN (0, 1)),
    CONSTRAINT Dim_Medico_PK PRIMARY KEY (sk_medico)
);

-- 2.4 Dim_Personal_Sanitario (SCD Tipo 2)
CREATE TABLE Dim_Personal_Sanitario (
    sk_personal SERIAL,
    ci_personal NUMERIC NOT NULL,
    nombre VARCHAR(150),
    apellido VARCHAR(150),
    funcion VARCHAR(200),
    piso_area NUMERIC,
    id_especialidad_area NUMERIC,
    descripcion_especialidad_area VARCHAR(200),
    ci_medico_jefe_area NUMERIC,
    nombre_medico_jefe_area VARCHAR(300),
    fecha_inicio DATE NOT NULL,
    fecha_fin DATE,
    indicador_actual SMALLINT NOT NULL DEFAULT 1 CHECK (indicador_actual IN (0, 1)),
    CONSTRAINT Dim_Personal_Sanitario_PK PRIMARY KEY (sk_personal)
);

-- 2.5 Dim_Intervencion (SCD Tipo 1)
CREATE TABLE Dim_Intervencion (
    sk_intervencion SERIAL,
    id_intervencion NUMERIC NOT NULL,
    tipo VARCHAR(150),
    descripcion VARCHAR(500),
    nivel_riesgo VARCHAR(20),
    CONSTRAINT Dim_Intervencion_PK PRIMARY KEY (sk_intervencion)
);

-- 2.6 Dim_Diagnostico (SCD Tipo 1)
CREATE TABLE Dim_Diagnostico (
    sk_diagnostico SERIAL,
    id_diagnostico NUMERIC NOT NULL,
    nombre VARCHAR(300),
    tipo VARCHAR(100),
    CONSTRAINT Dim_Diagnostico_PK PRIMARY KEY (sk_diagnostico)
);

-- 2.7 Dim_Tratamiento (SCD Tipo 1)
CREATE TABLE Dim_Tratamiento (
    sk_tratamiento SERIAL,
    id_tratamiento NUMERIC NOT NULL,
    descripcion VARCHAR(500),
    CONSTRAINT Dim_Tratamiento_PK PRIMARY KEY (sk_tratamiento)
);

-- 2.8 Dim_Medicina (SCD Tipo 2)
CREATE TABLE Dim_Medicina (
    sk_medicina SERIAL,
    id_medicina NUMERIC NOT NULL,
    nombre VARCHAR(250),
    presentacion VARCHAR(250),
    posologia VARCHAR(500),
    unidad_medida VARCHAR(50),
    efectos_secundarios_escritos VARCHAR(500),
    id_estado_proveedor NUMERIC,
    nombre_estado_proveedor VARCHAR(150),
    id_ciudad_proveedor NUMERIC,
    nombre_ciudad_proveedor VARCHAR(150),
    id_tipo_proveedor NUMERIC,
    desc_tipo_proveedor VARCHAR(250),
    id_proveedor NUMERIC,
    nombre_proveedor VARCHAR(250),
    fecha_inicio DATE NOT NULL,
    fecha_fin DATE,
    indicador_actual SMALLINT NOT NULL DEFAULT 1 CHECK (indicador_actual IN (0, 1)),
    CONSTRAINT Dim_Medicina_PK PRIMARY KEY (sk_medicina)
);

-- 2.9 Dim_Efecto_Secundario (SCD Tipo 1)
CREATE TABLE Dim_Efecto_Secundario (
    sk_efecto_secundario SERIAL,
    id_efecto_secundario NUMERIC NOT NULL,
    descripcion VARCHAR(300),
    severidad VARCHAR(20),
    CONSTRAINT Dim_Efecto_Secundario_PK PRIMARY KEY (sk_efecto_secundario)
);

-- 2.10 Dim_Enfermedad (SCD Tipo 1)
CREATE TABLE Dim_Enfermedad (
    sk_enfermedad SERIAL,
    id_enfermedad NUMERIC NOT NULL,
    nombre VARCHAR(200),
    CONSTRAINT Dim_Enfermedad_PK PRIMARY KEY (sk_enfermedad)
);

-- 2.11 Dim_Cama (SCD Tipo 2)
CREATE TABLE Dim_Cama (
    sk_cama SERIAL,
    id_cama NUMERIC NOT NULL,
    piso_area NUMERIC,
    id_especialidad_area NUMERIC,
    descripcion_especialidad_area VARCHAR(200),
    ci_medico_jefe_area NUMERIC,
    nombre_medico_jefe_area VARCHAR(300),
    pasillo NUMERIC,
    fecha_inicio DATE NOT NULL,
    fecha_fin DATE,
    indicador_actual SMALLINT NOT NULL DEFAULT 1 CHECK (indicador_actual IN (0, 1)),
    CONSTRAINT Dim_Cama_PK PRIMARY KEY (sk_cama)
);

-- 2.12 Dim_Tipo_Servicio (SCD Tipo 1)
CREATE TABLE Dim_Tipo_Servicio (
    sk_tipo_servicio SERIAL,
    descripcion VARCHAR(100) NOT NULL,
    CONSTRAINT Dim_Tipo_Servicio_PK PRIMARY KEY (sk_tipo_servicio)
);

-- 2.13 Dim_Estado_Factura (SCD Tipo 1)
CREATE TABLE Dim_Estado_Factura (
    sk_estado_factura SERIAL,
    descripcion VARCHAR(50) NOT NULL,
    CONSTRAINT Dim_Estado_Factura_PK PRIMARY KEY (sk_estado_factura)
);

-- 2.14 Dim_Estado_Hospitalizacion (SCD Tipo 1)
CREATE TABLE Dim_Estado_Hospitalizacion (
    sk_estado_hospitalizacion SERIAL,
    descripcion VARCHAR(100) NOT NULL,
    CONSTRAINT Dim_Estado_Hospitalizacion_PK PRIMARY KEY (sk_estado_hospitalizacion)
);

-- 2.15 Dim_Aseguradora (SCD Tipo 1)
CREATE TABLE Dim_Aseguradora (
    sk_aseguradora SERIAL,
    id_aseguradora NUMERIC NOT NULL,
    nombre VARCHAR(200) NOT NULL,
    rif VARCHAR(50),
    correo VARCHAR(150),
    CONSTRAINT Dim_Aseguradora_PK PRIMARY KEY (sk_aseguradora)
);

-- 2.16 Dim_Poliza (SCD Tipo 1 | Outrigger hacia Dim_Aseguradora)
CREATE TABLE Dim_Poliza (
    sk_poliza SERIAL,
    numero_poliza VARCHAR(100) NOT NULL,
    fk_aseguradora INTEGER NOT NULL,
    indicador_titular SMALLINT CHECK (indicador_titular IN (0, 1)),
    indicador_hospitalizacion SMALLINT CHECK (indicador_hospitalizacion IN (0, 1)),
    indicador_cirugia SMALLINT CHECK (indicador_cirugia IN (0, 1)),
    indicador_maternidad SMALLINT CHECK (indicador_maternidad IN (0, 1)),
    indicador_radiografias SMALLINT CHECK (indicador_radiografias IN (0, 1)),
    indicador_examenes SMALLINT CHECK (indicador_examenes IN (0, 1)),
    indicador_ambulancia SMALLINT CHECK (indicador_ambulancia IN (0, 1)),
    indicador_aprobada SMALLINT CHECK (indicador_aprobada IN (0, 1)),
    CONSTRAINT Dim_Poliza_PK PRIMARY KEY (sk_poliza),
    CONSTRAINT Dim_Poliza_Aseguradora_FK FOREIGN KEY (fk_aseguradora) REFERENCES Dim_Aseguradora(sk_aseguradora)
);

-- 2.17 Dim_Situacion_Epidemiologica (SCD Tipo 1)
CREATE TABLE Dim_Situacion_Epidemiologica (
    sk_situacion_epidemiologica SERIAL,
    descripcion VARCHAR(50) NOT NULL,
    id_estado NUMERIC NOT NULL,
    nombre_estado VARCHAR(150) NOT NULL,
    CONSTRAINT Dim_Situacion_Epidemiologica_PK PRIMARY KEY (sk_situacion_epidemiologica)
);

-- ============================================================================
-- 3. DIMENSIONES DE GRUPO Y TABLAS PUENTE (M:N)
-- ============================================================================

-- 3.1 Equipo Médicos + Puente_Medicos
CREATE TABLE Dim_Equipo_Medicos (
    sk_equipo_medicos SERIAL,
    cantidad INTEGER NOT NULL,
    CONSTRAINT Dim_Equipo_Medicos_PK PRIMARY KEY (sk_equipo_medicos)
);

CREATE TABLE Puente_Medicos (
    fk_equipo_medicos INTEGER NOT NULL,
    fk_medico INTEGER NOT NULL,
    CONSTRAINT Puente_Medicos_PK PRIMARY KEY (fk_equipo_medicos, fk_medico),
    CONSTRAINT PM_Equipo_FK FOREIGN KEY (fk_equipo_medicos) REFERENCES Dim_Equipo_Medicos(sk_equipo_medicos),
    CONSTRAINT PM_Medico_FK FOREIGN KEY (fk_medico) REFERENCES Dim_Medico(sk_medico)
);

-- 3.2 Equipo Personal Sanitario + Puente_Personal_Sanitario
CREATE TABLE Dim_Equipo_Personal_Sanitario (
    sk_equipo_personal SERIAL,
    cantidad INTEGER NOT NULL,
    CONSTRAINT Dim_Equipo_Personal_Sanitario_PK PRIMARY KEY (sk_equipo_personal)
);

CREATE TABLE Puente_Personal_Sanitario (
    fk_equipo_personal INTEGER NOT NULL,
    fk_personal_sanitario INTEGER NOT NULL,
    CONSTRAINT Puente_Personal_Sanitario_PK PRIMARY KEY (fk_equipo_personal, fk_personal_sanitario),
    CONSTRAINT PPS_Equipo_FK FOREIGN KEY (fk_equipo_personal) REFERENCES Dim_Equipo_Personal_Sanitario(sk_equipo_personal),
    CONSTRAINT PPS_Personal_FK FOREIGN KEY (fk_personal_sanitario) REFERENCES Dim_Personal_Sanitario(sk_personal)
);

-- 3.3 Grupo Pólizas + Puente_Polizas
CREATE TABLE Dim_Grupo_Polizas (
    sk_grupo_polizas SERIAL,
    cantidad INTEGER NOT NULL,
    CONSTRAINT Dim_Grupo_Polizas_PK PRIMARY KEY (sk_grupo_polizas)
);

CREATE TABLE Puente_Polizas (
    fk_grupo_polizas INTEGER NOT NULL,
    fk_poliza INTEGER NOT NULL,
    indicador_principal SMALLINT NOT NULL CHECK (indicador_principal IN (0, 1)),
    CONSTRAINT Puente_Polizas_PK PRIMARY KEY (fk_grupo_polizas, fk_poliza),
    CONSTRAINT PP_Grupo_FK FOREIGN KEY (fk_grupo_polizas) REFERENCES Dim_Grupo_Polizas(sk_grupo_polizas),
    CONSTRAINT PP_Poliza_FK FOREIGN KEY (fk_poliza) REFERENCES Dim_Poliza(sk_poliza)
);

-- ============================================================================
-- 4. TABLAS DE HECHOS (CONSTELACIÓN DE HECHOS - 8 PROCESOS)
-- ============================================================================

-- 4.1 Hecho_Facturacion (Snapshot Acumulativo - RN-11, RN-12, RN-13)
CREATE TABLE Hecho_Facturacion (
    sk_facturacion SERIAL,
    tipo_servicio INTEGER NOT NULL,
    fecha_emision INTEGER NOT NULL,
    fecha_cobro INTEGER, -- NULL o registro comodín mientras esté pendiente
    paciente INTEGER NOT NULL,
    aseguradora INTEGER NOT NULL,
    estado_factura INTEGER NOT NULL,
    numero_factura NUMERIC NOT NULL, -- Dimensión Degenerada (DD)
    numero_ingreso NUMERIC NOT NULL, -- Dimensión Degenerada (DD)
    monto NUMERIC(12,2) NOT NULL,
    dias_demora_pago INTEGER,
    CONSTRAINT Hecho_Facturacion_PK PRIMARY KEY (sk_facturacion),
    CONSTRAINT HF_Tipo_Servicio_FK FOREIGN KEY (tipo_servicio) REFERENCES Dim_Tipo_Servicio(sk_tipo_servicio),
    CONSTRAINT HF_Fecha_Emision_FK FOREIGN KEY (fecha_emision) REFERENCES Dim_Tiempo(sk_tiempo),
    CONSTRAINT HF_Fecha_Cobro_FK FOREIGN KEY (fecha_cobro) REFERENCES Dim_Tiempo(sk_tiempo),
    CONSTRAINT HF_Paciente_FK FOREIGN KEY (paciente) REFERENCES Dim_Paciente(sk_paciente),
    CONSTRAINT HF_Aseguradora_FK FOREIGN KEY (aseguradora) REFERENCES Dim_Aseguradora(sk_aseguradora),
    CONSTRAINT HF_Estado_Factura_FK FOREIGN KEY (estado_factura) REFERENCES Dim_Estado_Factura(sk_estado_factura)
);

-- 4.2 Hecho_Intervencion (Transaccional - RN-09, RN-10, RN-14)
CREATE TABLE Hecho_Intervencion (
    sk_hecho_intervencion SERIAL,
    paciente INTEGER NOT NULL,
    intervencion INTEGER NOT NULL,
    equipo_medicos INTEGER NOT NULL,
    equipo_personal INTEGER NOT NULL,
    grupo_polizas INTEGER NOT NULL,
    fecha INTEGER NOT NULL,
    numero_ingreso NUMERIC NOT NULL, -- Dimensión Degenerada (DD)
    duracion NUMERIC(10,2),
    gasto_equipos NUMERIC(12,2),
    honorario_equipo NUMERIC(12,2),
    costo NUMERIC(12,2),
    CONSTRAINT Hecho_Intervencion_PK PRIMARY KEY (sk_hecho_intervencion),
    CONSTRAINT HI_Paciente_FK FOREIGN KEY (paciente) REFERENCES Dim_Paciente(sk_paciente),
    CONSTRAINT HI_Intervencion_FK FOREIGN KEY (intervencion) REFERENCES Dim_Intervencion(sk_intervencion),
    CONSTRAINT HI_Equipo_Medicos_FK FOREIGN KEY (equipo_medicos) REFERENCES Dim_Equipo_Medicos(sk_equipo_medicos),
    CONSTRAINT HI_Equipo_Personal_FK FOREIGN KEY (equipo_personal) REFERENCES Dim_Equipo_Personal_Sanitario(sk_equipo_personal),
    CONSTRAINT HI_Grupo_Polizas_FK FOREIGN KEY (grupo_polizas) REFERENCES Dim_Grupo_Polizas(sk_grupo_polizas),
    CONSTRAINT HI_Fecha_FK FOREIGN KEY (fecha) REFERENCES Dim_Tiempo(sk_tiempo)
);

-- 4.3 Hecho_Diagnostico (Transaccional - RN-06, RN-10)
CREATE TABLE Hecho_Diagnostico (
    sk_hecho_diagnostico SERIAL,
    medico INTEGER NOT NULL,
    paciente INTEGER NOT NULL,
    diagnostico INTEGER NOT NULL,
    enfermedad INTEGER NOT NULL,
    fecha_elaboracion INTEGER NOT NULL,
    numero_ingreso NUMERIC NOT NULL, -- Dimensión Degenerada (DD)
    costo NUMERIC(12,2),
    CONSTRAINT Hecho_Diagnostico_PK PRIMARY KEY (sk_hecho_diagnostico),
    CONSTRAINT HD_Medico_FK FOREIGN KEY (medico) REFERENCES Dim_Medico(sk_medico),
    CONSTRAINT HD_Paciente_FK FOREIGN KEY (paciente) REFERENCES Dim_Paciente(sk_paciente),
    CONSTRAINT HD_Diagnostico_FK FOREIGN KEY (diagnostico) REFERENCES Dim_Diagnostico(sk_diagnostico),
    CONSTRAINT HD_Enfermedad_FK FOREIGN KEY (enfermedad) REFERENCES Dim_Enfermedad(sk_enfermedad),
    CONSTRAINT HD_Fecha_Elab_FK FOREIGN KEY (fecha_elaboracion) REFERENCES Dim_Tiempo(sk_tiempo)
);

-- 4.4 Hecho_Tratamiento (Transaccional a nivel de medicina aplicada - RN-07, RN-10)
CREATE TABLE Hecho_Tratamiento (
    sk_hecho_tratamiento SERIAL,
    medico INTEGER NOT NULL,
    paciente INTEGER NOT NULL,
    tratamiento INTEGER NOT NULL,
    medicina INTEGER NOT NULL,
    fecha_elaboracion INTEGER NOT NULL,
    fecha_inicio INTEGER NOT NULL,
    fecha_fin INTEGER NOT NULL,
    numero_ingreso NUMERIC NOT NULL, -- Dimensión Degenerada (DD)
    cantidad_dias_aplicacion INTEGER,
    dosis_unitaria NUMERIC(10,2),
    dosis_diarias NUMERIC(10,2),
    costo_total NUMERIC(12,2),
    CONSTRAINT Hecho_Tratamiento_PK PRIMARY KEY (sk_hecho_tratamiento),
    CONSTRAINT HT_Medico_FK FOREIGN KEY (medico) REFERENCES Dim_Medico(sk_medico),
    CONSTRAINT HT_Paciente_FK FOREIGN KEY (paciente) REFERENCES Dim_Paciente(sk_paciente),
    CONSTRAINT HT_Tratamiento_FK FOREIGN KEY (tratamiento) REFERENCES Dim_Tratamiento(sk_tratamiento),
    CONSTRAINT HT_Medicina_FK FOREIGN KEY (medicina) REFERENCES Dim_Medicina(sk_medicina),
    CONSTRAINT HT_Fecha_Elab_FK FOREIGN KEY (fecha_elaboracion) REFERENCES Dim_Tiempo(sk_tiempo),
    CONSTRAINT HT_Fecha_Inicio_FK FOREIGN KEY (fecha_inicio) REFERENCES Dim_Tiempo(sk_tiempo),
    CONSTRAINT HT_Fecha_Fin_FK FOREIGN KEY (fecha_fin) REFERENCES Dim_Tiempo(sk_tiempo)
);

-- 4.5 Hecho_Efecto_Secundario_Tratamiento (Factless - RN-08)
CREATE TABLE Hecho_Efecto_Secundario_Tratamiento (
    sk_hecho_efecto SERIAL,
    medico INTEGER NOT NULL,
    paciente INTEGER NOT NULL,
    tratamiento INTEGER NOT NULL,
    medicina INTEGER NOT NULL,
    efecto_secundario INTEGER NOT NULL,
    fecha_aparicion INTEGER NOT NULL,
    numero_ingreso NUMERIC NOT NULL, -- Dimensión Degenerada (DD)
    CONSTRAINT Hecho_Efecto_Secundario_PK PRIMARY KEY (sk_hecho_efecto),
    CONSTRAINT HES_Medico_FK FOREIGN KEY (medico) REFERENCES Dim_Medico(sk_medico),
    CONSTRAINT HES_Paciente_FK FOREIGN KEY (paciente) REFERENCES Dim_Paciente(sk_paciente),
    CONSTRAINT HES_Tratamiento_FK FOREIGN KEY (tratamiento) REFERENCES Dim_Tratamiento(sk_tratamiento),
    CONSTRAINT HES_Medicina_FK FOREIGN KEY (medicina) REFERENCES Dim_Medicina(sk_medicina),
    CONSTRAINT HES_Efecto_FK FOREIGN KEY (efecto_secundario) REFERENCES Dim_Efecto_Secundario(sk_efecto_secundario),
    CONSTRAINT HES_Fecha_Aparicion_FK FOREIGN KEY (fecha_aparicion) REFERENCES Dim_Tiempo(sk_tiempo)
);

-- 4.6 Hecho_Hospitalizacion (Transaccional / Acumulativo - RN-04, RN-10, RN-14)
CREATE TABLE Hecho_Hospitalizacion (
    sk_hecho_hospitalizacion SERIAL,
    paciente INTEGER NOT NULL,
    cama INTEGER NOT NULL,
    grupo_polizas INTEGER NOT NULL,
    estado_hospitalizacion INTEGER NOT NULL,
    fecha_inicio INTEGER NOT NULL,
    fecha_fin INTEGER, -- NULL mientras el paciente siga hospitalizado
    numero_ingreso NUMERIC NOT NULL, -- Dimensión Degenerada (DD)
    dias_estadia INTEGER,
    dias_cubiertos_seguro INTEGER,
    costo_diario NUMERIC(12,2),
    costo_total NUMERIC(12,2),
    CONSTRAINT Hecho_Hospitalizacion_PK PRIMARY KEY (sk_hecho_hospitalizacion),
    CONSTRAINT HH_Paciente_FK FOREIGN KEY (paciente) REFERENCES Dim_Paciente(sk_paciente),
    CONSTRAINT HH_Cama_FK FOREIGN KEY (cama) REFERENCES Dim_Cama(sk_cama),
    CONSTRAINT HH_Grupo_Polizas_FK FOREIGN KEY (grupo_polizas) REFERENCES Dim_Grupo_Polizas(sk_grupo_polizas),
    CONSTRAINT HH_Estado_Hosp_FK FOREIGN KEY (estado_hospitalizacion) REFERENCES Dim_Estado_Hospitalizacion(sk_estado_hospitalizacion),
    CONSTRAINT HH_Fecha_Inicio_FK FOREIGN KEY (fecha_inicio) REFERENCES Dim_Tiempo(sk_tiempo),
    CONSTRAINT HH_Fecha_Fin_FK FOREIGN KEY (fecha_fin) REFERENCES Dim_Tiempo(sk_tiempo)
);

-- 4.7 Hecho_Historia_Medica (Transaccional auxiliar - HISTORIAS_MEDICAS.csv)
CREATE TABLE Hecho_Historia_Medica (
    sk_hecho_historia SERIAL,
    paciente INTEGER NOT NULL,
    fecha_registro INTEGER NOT NULL,
    numero_historia NUMERIC NOT NULL, -- Dimensión Degenerada (DD)
    edad INTEGER,
    peso_actual NUMERIC(6,2),
    peso_ideal NUMERIC(6,2),
    tension_sistolica INTEGER,
    tension_diastolica INTEGER,
    CONSTRAINT Hecho_Historia_Medica_PK PRIMARY KEY (sk_hecho_historia),
    CONSTRAINT HHM_Paciente_FK FOREIGN KEY (paciente) REFERENCES Dim_Paciente(sk_paciente),
    CONSTRAINT HHM_Fecha_Registro_FK FOREIGN KEY (fecha_registro) REFERENCES Dim_Tiempo(sk_tiempo)
);

-- 4.8 Hecho_Epidemiologia (Snapshot Periódico - EPIDEMIOLOGIA.txt)
CREATE TABLE Hecho_Epidemiologia (
    sk_hecho_epidemiologia SERIAL,
    situacion_epidemiologica INTEGER NOT NULL,
    enfermedad INTEGER NOT NULL,
    fecha_registro INTEGER NOT NULL,
    cantidad_casos INTEGER NOT NULL,
    cantidad_habitantes INTEGER NOT NULL,
    CONSTRAINT Hecho_Epidemiologia_PK PRIMARY KEY (sk_hecho_epidemiologia),
    CONSTRAINT HE_Situacion_FK FOREIGN KEY (situacion_epidemiologica) REFERENCES Dim_Situacion_Epidemiologica(sk_situacion_epidemiologica),
    CONSTRAINT HE_Enfermedad_FK FOREIGN KEY (enfermedad) REFERENCES Dim_Enfermedad(sk_enfermedad),
    CONSTRAINT HE_Fecha_Registro_FK FOREIGN KEY (fecha_registro) REFERENCES Dim_Tiempo(sk_tiempo)
);

-- ============================================================================
-- 5. ÍNDICES PARA CONSULTAS ANALÍTICAS Y LOOKUPS EN PENTAHO (SCD1 / SCD2)
-- ============================================================================

-- 5.1 Índices en Dimensiones SCD Tipo 2 (clave natural + vigencia actual)
CREATE INDEX idx_dim_paciente_nk     ON Dim_Paciente (ci_paciente, indicador_actual);
CREATE INDEX idx_dim_medico_nk       ON Dim_Medico (ci_medico, indicador_actual);
CREATE INDEX idx_dim_personal_nk     ON Dim_Personal_Sanitario (ci_personal, indicador_actual);
CREATE INDEX idx_dim_medicina_nk     ON Dim_Medicina (id_medicina, indicador_actual);
CREATE INDEX idx_dim_cama_nk         ON Dim_Cama (id_cama, indicador_actual);

-- 5.2 Índices en Dimensiones SCD Tipo 1 y Outriggers
CREATE INDEX idx_dim_tiempo_anio_mes ON Dim_Tiempo (año, numero_mes);
CREATE INDEX idx_dim_intervencion_nk ON Dim_Intervencion (id_intervencion);
CREATE INDEX idx_dim_diagnostico_nk  ON Dim_Diagnostico (id_diagnostico);
CREATE INDEX idx_dim_tratamiento_nk  ON Dim_Tratamiento (id_tratamiento);
CREATE INDEX idx_dim_efecto_nk       ON Dim_Efecto_Secundario (id_efecto_secundario);
CREATE INDEX idx_dim_enfermedad_nk   ON Dim_Enfermedad (id_enfermedad);
CREATE INDEX idx_dim_aseguradora_nk  ON Dim_Aseguradora (id_aseguradora);
CREATE INDEX idx_dim_poliza_nk       ON Dim_Poliza (numero_poliza);
CREATE INDEX idx_dim_poliza_aseg     ON Dim_Poliza (fk_aseguradora);
CREATE INDEX idx_dim_sit_epi_estado  ON Dim_Situacion_Epidemiologica (id_estado, descripcion);

-- 5.3 Índices en Claves Foráneas y Dimensiones Degeneradas de Hechos
-- (PostgreSQL no indexa FKs automáticamente; esto acelera los JOINs en Power BI)
CREATE INDEX idx_hf_fechas           ON Hecho_Facturacion (fecha_emision, fecha_cobro);
CREATE INDEX idx_hf_paciente         ON Hecho_Facturacion (paciente);
CREATE INDEX idx_hf_aseguradora      ON Hecho_Facturacion (aseguradora);
CREATE INDEX idx_hf_estado_serv      ON Hecho_Facturacion (estado_factura, tipo_servicio);
CREATE INDEX idx_hf_num_factura      ON Hecho_Facturacion (numero_factura);
CREATE INDEX idx_hf_num_ingreso      ON Hecho_Facturacion (numero_ingreso);

CREATE INDEX idx_hi_fecha            ON Hecho_Intervencion (fecha);
CREATE INDEX idx_hi_paciente         ON Hecho_Intervencion (paciente);
CREATE INDEX idx_hi_intervencion     ON Hecho_Intervencion (intervencion);
CREATE INDEX idx_hi_equipos          ON Hecho_Intervencion (equipo_medicos, equipo_personal);
CREATE INDEX idx_hi_num_ingreso      ON Hecho_Intervencion (numero_ingreso);

CREATE INDEX idx_hd_fecha            ON Hecho_Diagnostico (fecha_elaboracion);
CREATE INDEX idx_hd_medico_pac       ON Hecho_Diagnostico (medico, paciente);
CREATE INDEX idx_hd_diag_enf         ON Hecho_Diagnostico (diagnostico, enfermedad);
CREATE INDEX idx_hd_num_ingreso      ON Hecho_Diagnostico (numero_ingreso);

CREATE INDEX idx_ht_fechas           ON Hecho_Tratamiento (fecha_elaboracion, fecha_inicio, fecha_fin);
CREATE INDEX idx_ht_med_pac          ON Hecho_Tratamiento (medico, paciente);
CREATE INDEX idx_ht_trat_medicina    ON Hecho_Tratamiento (tratamiento, medicina);
CREATE INDEX idx_ht_num_ingreso      ON Hecho_Tratamiento (numero_ingreso);

CREATE INDEX idx_hes_fecha           ON Hecho_Efecto_Secundario_Tratamiento (fecha_aparicion);
CREATE INDEX idx_hes_efecto_med      ON Hecho_Efecto_Secundario_Tratamiento (efecto_secundario, medicina);
CREATE INDEX idx_hes_num_ingreso     ON Hecho_Efecto_Secundario_Tratamiento (numero_ingreso);

CREATE INDEX idx_hh_fechas           ON Hecho_Hospitalizacion (fecha_inicio, fecha_fin);
CREATE INDEX idx_hh_paciente_cama    ON Hecho_Hospitalizacion (paciente, cama);
CREATE INDEX idx_hh_num_ingreso      ON Hecho_Hospitalizacion (numero_ingreso);

CREATE INDEX idx_hhm_pac_fecha       ON Hecho_Historia_Medica (paciente, fecha_registro);

CREATE INDEX idx_he_sit_enf_fecha    ON Hecho_Epidemiologia (situacion_epidemiologica, enfermedad, fecha_registro);

-- ============================================================================
-- 6. REGISTROS COMODÍN (-1) PARA MANEJO DE VALORES "NO APLICA" / PENDIENTES
-- ============================================================================

-- Fecha comodín para facturas aún no cobradas o pacientes aún hospitalizados
INSERT INTO Dim_Tiempo (
    sk_tiempo, fecha_completa, año, semestre, trimestre, numero_mes, nombre_mes,
    numero_semana_año, numero_semana_mes, numero_dia_semana, nombre_dia_semana,
    dia_mes, dia_año, indicador_fin_semana
) VALUES (
    -1, '1900-01-01', 1900, 1, 1, 1, 'No Aplica',
    1, 1, 1, 'No Aplica',
    1, 1, 0
);

-- Aseguradora comodín para facturas de pago particular (ID_ASEGURADORA IS NULL en OLTP)
INSERT INTO Dim_Aseguradora (sk_aseguradora, id_aseguradora, nombre, rif, correo)
VALUES (-1, -1, 'N/A - Pago Particular', 'N/A', 'N/A');

-- Grupos comodín cuando un paciente particular no tiene pólizas asociadas
INSERT INTO Dim_Grupo_Polizas (sk_grupo_polizas, cantidad) VALUES (-1, 0);
INSERT INTO Dim_Equipo_Medicos (sk_equipo_medicos, cantidad) VALUES (-1, 0);
INSERT INTO Dim_Equipo_Personal_Sanitario (sk_equipo_personal, cantidad) VALUES (-1, 0);

-- ============================================================================
-- 7. POBLADO AUTOMÁTICO DE DIM_TIEMPO (2014-01-01 AL 2027-12-31)
-- Cubre desde las fechas de HISTORIAS_MEDICAS.csv (2014) hasta 2027
-- ============================================================================

INSERT INTO Dim_Tiempo (
    sk_tiempo,
    fecha_completa,
    año,
    semestre,
    trimestre,
    numero_mes,
    nombre_mes,
    numero_semana_año,
    numero_semana_mes,
    numero_dia_semana,
    nombre_dia_semana,
    dia_mes,
    dia_año,
    indicador_fin_semana
)
SELECT
    TO_CHAR(d, 'YYYYMMDD')::INTEGER AS sk_tiempo,
    d::DATE AS fecha_completa,
    EXTRACT(YEAR FROM d)::INTEGER AS año,
    CASE WHEN EXTRACT(MONTH FROM d) <= 6 THEN 1 ELSE 2 END::SMALLINT AS semestre,
    EXTRACT(QUARTER FROM d)::SMALLINT AS trimestre,
    EXTRACT(MONTH FROM d)::SMALLINT AS numero_mes,
    CASE EXTRACT(MONTH FROM d)
        WHEN 1  THEN 'Enero'
        WHEN 2  THEN 'Febrero'
        WHEN 3  THEN 'Marzo'
        WHEN 4  THEN 'Abril'
        WHEN 5  THEN 'Mayo'
        WHEN 6  THEN 'Junio'
        WHEN 7  THEN 'Julio'
        WHEN 8  THEN 'Agosto'
        WHEN 9  THEN 'Septiembre'
        WHEN 10 THEN 'Octubre'
        WHEN 11 THEN 'Noviembre'
        WHEN 12 THEN 'Diciembre'
    END AS nombre_mes,
    EXTRACT(WEEK FROM d)::SMALLINT AS numero_semana_año,
    CEIL(EXTRACT(DAY FROM d) / 7.0)::SMALLINT AS numero_semana_mes,
    EXTRACT(ISODOW FROM d)::SMALLINT AS numero_dia_semana,
    CASE EXTRACT(ISODOW FROM d)
        WHEN 1 THEN 'Lunes'
        WHEN 2 THEN 'Martes'
        WHEN 3 THEN 'Miércoles'
        WHEN 4 THEN 'Jueves'
        WHEN 5 THEN 'Viernes'
        WHEN 6 THEN 'Sábado'
        WHEN 7 THEN 'Domingo'
    END AS nombre_dia_semana,
    EXTRACT(DAY FROM d)::SMALLINT AS dia_mes,
    EXTRACT(DOY FROM d)::SMALLINT AS dia_año,
    CASE WHEN EXTRACT(ISODOW FROM d) IN (6, 7) THEN 1 ELSE 0 END::SMALLINT AS indicador_fin_semana
FROM generate_series(DATE '2014-01-01', DATE '2027-12-31', INTERVAL '1 day') AS d;