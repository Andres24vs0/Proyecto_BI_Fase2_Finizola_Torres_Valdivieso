# Proyecto BI — Fase 2: Hospital SanaSalud

**Inteligencia de Negocio — Universidad Católica Andrés Bello (UCAB)**  
**Integrantes:** Finizola · Torres · Valdivieso

---

## 1. Descripción general y arquitectura

Este repositorio contiene la implementación completa del ecosistema de Inteligencia de Negocio (Fase 2) para el caso de estudio **Hospital SanaSalud**. El objetivo es integrar los datos transaccionales del hospital junto con fuentes externas en archivos planos, limpiarlos, cargarlos en un Data Warehouse con esquema de **constelación de hechos** y validar los **8 indicadores de gestión** definidos en la Fase 1.

### Flujo de arquitectura

```text
+-----------------------------------+
|      Fuentes de Datos (OLTP)      |
|  - PostgreSQL (esquema oltp)      |
|  - EPIDEMIOLOGIA.txt              |
|  - HISTORIAS_MEDICAS.csv          |
|  - POLIZAS_DE_SEGUROS.csv         |
+-----------------+-----------------+
                  |
                  v
+-----------------------------------+
|   Área de Staging (esquema staging)|
|  - Extracción cruda (raw)         |
|  - Limpieza, estandarización y    |
|    reportes de calidad de datos   |
|  - Fuzzy Match (Epidemiología)    |
+-----------------+-----------------+
                  |
                  v
+-----------------------------------+
|   Data Warehouse (esquema dwh)    |
|  - Dimensiones (SCD Tipo 1 y 2)   |
|  - Tablas puente y grupos         |
|  - 8 Tablas de Hechos             |
+-----------------+-----------------+
                  |
                  v
+-----------------------------------+
|     Validación y Explotación      |
|  - Reconciliación OLTP vs. DWH    |
|  - 8 Indicadores de Gestión       |
|  - Dashboard BI (05_dashboard/)   |
+-----------------------------------+
```

---

## 2. Requisitos previos

Para replicar el entorno y ejecutar el proyecto de punta a punta se requiere:

| Herramienta | Versión / Detalle recomendado | Propósito |
| :--- | :--- | :--- |
| **PostgreSQL** | 14+ (configurado originalmente en puerto `5433`) | Alojar la base de datos `SaludPublica` (`oltp`, `staging`, `dwh`). |
| **pgAdmin 4** (o `psql`) | Cualquier versión reciente | Ejecutar los scripts DDL, DML y de validación SQL. |
| **Pentaho Data Integration (PDI / Spoon)** | **9.4** (requiere Java 8 / 11 según instalación) | Ejecutar el Job maestro y las transformaciones ETL. |
| **Driver JDBC de PostgreSQL** | `postgresql-<version>.jar` | Debe copiarse en la carpeta `data-integration/lib/` de PDI antes de abrir Spoon. |
| **Herramienta de BI** | Power BI / Tableau / Looker Studio (según entrega en `05_dashboard/`) | Consumo analítico del esquema `dwh` para el dashboard final. |

---

## 3. Estructura del repositorio

> **Importante sobre rutas relativas:** El Job maestro (`job_maestro.kjb`) y las transformaciones (`.ktr`) utilizan la variable `${Internal.Entry.Current.Directory}`. **No muevas ni renombres** los archivos planos de `01_oltp/` ni los `.ktr` de `03_etl/`, o las rutas relativas dejarán de resolverse.

```text
Proyecto_BI_Fase2_Finizola_Torres_Valdivieso/
├── 01_oltp/                                     # Base transaccional y archivos planos fuente
│   ├── SCHEMAS.sql                              # Creación de esquemas oltp, staging y dwh
│   ├── ESQUEMA_RELACIONAL.sql                   # Tablas, PKs y FKs del esquema oltp
│   ├── INSERTS.sql                              # Carga de datos transaccionales de prueba
│   ├── EPIDEMIOLOGIA.txt                        # Archivo plano: reportes epidemiológicos
│   ├── HISTORIAS_MEDICAS.csv                    # Archivo plano: historias médicas
│   ├── POLIZAS_DE_SEGUROS.csv                   # Archivo plano: pólizas de seguros
│   ├── SELECT_EVIDENCIA_INSERCION.sql           # Verificación de conteos en oltp
│   ├── SELECT_EVIDENCIA_PERIODO_FACTURACION.sql # Verificación de períodos de facturación
│   ├── EVIDENCIA_INSERCION.png                  # Captura de evidencia OLTP
│   └── EVIDENCIA_PERIODO_FACTURACION.png        # Captura de evidencia facturación
│
├── 02_dwh/                                      # DDL de Staging y Data Warehouse
│   ├── ESQUEMA_STAGING.sql                      # Tablas temporales y de limpieza en staging
│   ├── ESQUEMA_DIMENSIONAL.sql                  # Dimensiones, puentes, 8 hechos y carga de Dim_Tiempo
│   ├── SELECT_EVIDENCIA_CREACION_DWH.sql        # Verificación de objetos creados en dwh
│   ├── SELECT_EVIDENCIA_INSERCION_TIEMPO.sql    # Verificación del rango poblado en dwh.Dim_Tiempo
│   ├── EVIDENCIA_CREACION_DWH.png               # Captura de creación del DWH
│   └── SELECT_EVIDENCIA_INSERCION_TIEMPO.png    # Captura de verificación de Dim_Tiempo
│
├── 03_etl/                                      # Proceso ETL en Pentaho Data Integration (PDI)
│   ├── job_maestro.kjb                          # Orquestador principal (parámetro P_WATERMARK)
│   ├── 01_extraccion_archivos_planos.ktr        # Carga de los 3 archivos planos a staging
│   ├── 01_extraccion_dimensiones_oltp.ktr       # Extracción de tablas maestras desde oltp
│   ├── 01_extraccion_transacciones_oltp.ktr     # Extracción de transacciones desde oltp (watermark)
│   ├── 02_limpieza_de_datos.ktr                 # Limpieza, normalización y reportes de calidad
│   ├── 02_limpieza_fuzzy_epidemiologia.ktr      # Emparejamiento difuso (Fuzzy Match) de epidemiología
│   ├── 03_dimensiones_cambio1_independientes.ktr# Carga SCD Tipo 1 (dimensiones independientes)
│   ├── 03_dimensiones_cambio1_dependientes.ktr  # Carga SCD Tipo 1 (dimensiones dependientes)
│   ├── 04_dimensiones_cambio2.ktr               # Carga SCD Tipo 2 (histórico de cambios)
│   ├── 05_puentes_y_grupos.ktr                  # Carga de tablas puente y grupos (N:M)
│   ├── 06_hechos.ktr                            # Carga de las 8 tablas de hechos en dwh
│   ├── BITACORA_CARGA_INICIAL.log               # Log de ejecución de la carga inicial
│   ├── EVIDENCIA_CARGA_INICIAL.png              # Captura de corrida exitosa del Job maestro
│   ├── REPORTE_CALIDAD_RESUMEN.csv              # Resumen de calidad de datos generado por el ETL
│   └── REPORTE_CALIDAD_DETALLE_ERRORES.csv      # Detalle de registros con incidencias de calidad
│
├── 04_validacion/                               # Scripts y evidencias de reconciliación e indicadores
│   ├── EVIDENCIA_RECONCILIACION.sql             # Conciliación OLTP vs. DWH (diferencias esperadas: 0)
│   ├── EVIDENCIA_RECONCILIACION.csv             # Resultado exportado de la reconciliación
│   ├── EVIDENCIA_RECONCILIACION.png             # Captura de la reconciliación
│   ├── VALIDACION_INDICADORES.sql               # Consultas SQL de los 8 indicadores de gestión
│   ├── VALIDACION_INDICADORES.csv               # Resultado exportado de los indicadores
│   └── VALIDACION_INDICADORES.png               # Captura de los indicadores
│
├── 05_dashboard/                                # Carpeta reservada para el dashboard de BI
├── 06_docs/                                     # Documentación del proyecto
│   └── Proyecto_BI_Fase1_Finizola_Torres_Valdivieso.pdf
└── README.md                                    # Este archivo
```

---

## 4. Guía paso a paso de instalación y ejecución

### Paso 1 — Crear la base de datos y los esquemas

1. Abre **pgAdmin 4** (o conéctate por `psql`) a tu servidor local de PostgreSQL.
2. Crea una base de datos llamada exactamente **`SaludPublica`**.
3. Abre una ventana de *Query Tool* conectada a **`SaludPublica`** y ejecuta el script [`01_oltp/SCHEMAS.sql`](01_oltp/SCHEMAS.sql):

```sql
-- Crea los esquemas oltp, staging y dwh
-- Archivo: 01_oltp/SCHEMAS.sql
```

---

### Paso 2 — Levantar y poblar el OLTP

En la misma base de datos **`SaludPublica`**, ejecuta en orden:

1. [`01_oltp/ESQUEMA_RELACIONAL.sql`](01_oltp/ESQUEMA_RELACIONAL.sql) — crea todas las tablas del esquema `oltp`.
2. [`01_oltp/INSERTS.sql`](01_oltp/INSERTS.sql) — inserta los datos transaccionales del hospital.

**Verificación opcional:** Puedes ejecutar [`01_oltp/SELECT_EVIDENCIA_INSERCION.sql`](01_oltp/SELECT_EVIDENCIA_INSERCION.sql) y [`01_oltp/SELECT_EVIDENCIA_PERIODO_FACTURACION.sql`](01_oltp/SELECT_EVIDENCIA_PERIODO_FACTURACION.sql) para confirmar que los conteos y períodos coinciden con las evidencias en `01_oltp/`.

---

### Paso 3 — Crear Staging y el Data Warehouse

Ejecuta en orden sobre **`SaludPublica`**:

1. [`02_dwh/ESQUEMA_STAGING.sql`](02_dwh/ESQUEMA_STAGING.sql) — crea las tablas de aterrizaje y limpieza en el esquema `staging`.
2. [`02_dwh/ESQUEMA_DIMENSIONAL.sql`](02_dwh/ESQUEMA_DIMENSIONAL.sql) — crea las dimensiones, tablas puente, las **8 tablas de hechos** (`Hecho_Facturacion`, `Hecho_Intervencion`, `Hecho_Diagnostico`, `Hecho_Tratamiento`, `Hecho_Efecto_Secundario_Tratamiento`, `Hecho_Hospitalizacion`, `Hecho_Historia_Medica`, `Hecho_Epidemiologia`) y **puebla automáticamente `dwh.Dim_Tiempo`** (registro centinela `sk_tiempo = -1` más el calendario diario del `2014-01-01` al `2027-12-31`).

**Verificación recomendada:** Ejecuta [`02_dwh/SELECT_EVIDENCIA_INSERCION_TIEMPO.sql`](02_dwh/SELECT_EVIDENCIA_INSERCION_TIEMPO.sql) (y opcionalmente [`02_dwh/SELECT_EVIDENCIA_CREACION_DWH.sql`](02_dwh/SELECT_EVIDENCIA_CREACION_DWH.sql)) para confirmar que `dwh.Dim_Tiempo` quedó correctamente poblada.

---

### Paso 4 — Configurar Pentaho Data Integration (PDI / Spoon)

1. Verifica que el driver JDBC de PostgreSQL (`postgresql-*.jar`) esté ubicado dentro de `data-integration/lib/`.
2. Inicia **Spoon 9.4** y abre el Job maestro: [`03_etl/job_maestro.kjb`](03_etl/job_maestro.kjb).
3. En el panel izquierdo (*View*), expande **Database connections** y localiza la conexión **`Proyecto_BI`**.
4. Haz doble clic sobre **`Proyecto_BI`** y ajusta los parámetros según tu instalación local de PostgreSQL:
   - **Host Name:** `localhost`
   - **Database Name:** `SaludPublica`
   - **Port Number:** `5433` *(cámbialo a `5432` si tu PostgreSQL usa el puerto por defecto)*
   - **User Name / Password:** tus credenciales locales (por defecto `postgres`).
5. Haz clic en **Test** para confirmar que la conexión es exitosa y guarda los cambios.

> **Nota:** Si al abrir una transformación individual (`.ktr`) notas que conserva el puerto `5433` o la contraseña anterior en su conexión local `Proyecto_BI`, edita la conexión y márcala como **Shared** (clic derecho -> *Share*) o actualiza el puerto/credenciales antes de correr el Job maestro.

---

### Paso 5 — Ejecutar el ETL (Carga Inicial e Incremental)

El archivo [`03_etl/job_maestro.kjb`](03_etl/job_maestro.kjb) orquesta secuencialmente las 10 transformaciones en el siguiente orden estricto:

| Orden | Transformación | Responsabilidad |
| :---: | :--- | :--- |
| 1 | `01_extraccion_archivos_planos.ktr` | Lee `EPIDEMIOLOGIA.txt`, `HISTORIAS_MEDICAS.csv` y `POLIZAS_DE_SEGUROS.csv` hacia `staging`. |
| 2 | `01_extraccion_dimensiones_oltp.ktr` | Extrae entidades maestras desde `oltp` hacia `staging`. |
| 3 | `01_extraccion_transacciones_oltp.ktr` | Extrae hechos/transacciones desde `oltp` aplicando el filtro `P_WATERMARK`. |
| 4 | `02_limpieza_de_datos.ktr` | Aplica reglas de calidad, normalización y genera los reportes CSV de calidad. |
| 5 | `02_limpieza_fuzzy_epidemiologia.ktr` | Resuelve coincidencias aproximadas (*Fuzzy Match*) en los datos de epidemiología. |
| 6 | `03_dimensiones_cambio1_independientes.ktr` | Carga dimensiones SCD Tipo 1 sin dependencias de otras dimensiones. |
| 7 | `03_dimensiones_cambio1_dependientes.ktr` | Carga dimensiones SCD Tipo 1 que referencian dimensiones previas. |
| 8 | `04_dimensiones_cambio2.ktr` | Carga dimensiones SCD Tipo 2 preservando historial de versiones. |
| 9 | `05_puentes_y_grupos.ktr` | Construye grupos y tablas puente para relaciones muchos a muchos (equipos médicos, pólizas, etc.). |
| 10 | `06_hechos.ktr` | Carga las **8 tablas de hechos** en el esquema `dwh`. |

#### Cómo ejecutar la Carga Inicial

1. Con `03_etl/job_maestro.kjb` abierto en Spoon, presiona **Run** (icono de ▶ o `F9`).
2. En la pestaña **Parameters**, deja el parámetro `P_WATERMARK` con su valor por defecto:
   ```text
   P_WATERMARK = 1900-01-01
   ```
3. Haz clic en **Run** y espera a que el paso final **Success** se marque en verde.

#### Cómo probar una Carga Incremental

1. Inserta o modifica registros recientes en `oltp` con fecha posterior a la última carga.
2. Ejecuta nuevamente `03_etl/job_maestro.kjb` en Spoon.
3. En la pestaña **Parameters**, cambia `P_WATERMARK` a la fecha de corte deseada en formato `YYYY-MM-DD` (por ejemplo, `2026-01-01`) y presiona **Run**.

---

### Paso 6 — Validar la carga y los indicadores

Una vez finalizado el ETL sin errores, ejecuta los scripts de validación en **pgAdmin 4** sobre **`SaludPublica`**:

1. **Reconciliación OLTP vs. DWH:** Ejecuta [`04_validacion/EVIDENCIA_RECONCILIACION.sql`](04_validacion/EVIDENCIA_RECONCILIACION.sql). Todas las diferencias entre origen y destino deben resultar en **`0`**.
2. **Validación de los 8 Indicadores de Gestión:** Ejecuta [`04_validacion/VALIDACION_INDICADORES.sql`](04_validacion/VALIDACION_INDICADORES.sql) para verificar las métricas analíticas del DWH:
   1. Relación mensual ingresos–egresos del hospital.
   2. Antigüedad de la cartera pendiente por cliente.
   3. Carga y productividad quirúrgica por médico.
   4. Complejidad diagnóstica por ingreso y especialidad.
   5. Tasa de efectos secundarios por medicina y laboratorio.
   6. Presión epidemiológica regional sobre el hospital.
   7. Cobertura efectiva de hospitalización por aseguradora.
   8. Impacto del perfil de riesgo clínico en las intervenciones.

#### Reportes de calidad y bitácora generados

- **Resumen de calidad:** [`03_etl/REPORTE_CALIDAD_RESUMEN.csv`](03_etl/REPORTE_CALIDAD_RESUMEN.csv)
- **Detalle de errores de calidad:** [`03_etl/REPORTE_CALIDAD_DETALLE_ERRORES.csv`](03_etl/REPORTE_CALIDAD_DETALLE_ERRORES.csv)
- **Bitácora de carga inicial:** [`03_etl/BITACORA_CARGA_INICIAL.log`](03_etl/BITACORA_CARGA_INICIAL.log)

---

## 5. Notas importantes y solución de problemas frecuentes

- **Puerto de PostgreSQL (`5432` vs. `5433`):**  
  La conexión `Proyecto_BI` fue configurada originalmente en el puerto **`5433`**. Si tu instalación local de PostgreSQL corre en el puerto estándar **`5432`** (u otro), debes actualizar el puerto en la conexión `Proyecto_BI` dentro de Spoon antes de ejecutar el Job maestro. Si recibes `Connection refused`, revisa primero el puerto y que el servicio de PostgreSQL esté iniciado.

- **⚠️ NUNCA truncar `dwh.Dim_Tiempo`:**  
  Si necesitas vaciar el Data Warehouse para repetir una carga inicial desde cero, **no hagas `TRUNCATE` sobre `dwh.Dim_Tiempo`**. Esta dimensión es estática y se puebla exclusivamente desde `02_dwh/ESQUEMA_DIMENSIONAL.sql` (no es recargada por el ETL). Si la truncas por accidente, vuelve a ejecutar `02_dwh/ESQUEMA_DIMENSIONAL.sql` antes de correr el ETL.

- **Carpetas `05_dashboard/` y `06_docs/`:**
  - `05_dashboard/`: Carpeta preparada para alojar el archivo del tablero de control (BI) conectado al esquema `dwh` de `SaludPublica` *(pendiente de carga en esta etapa)*.
  - `06_docs/`: Contiene el documento de diseño y requerimientos de la Fase 1 ([`Proyecto_BI_Fase1_Finizola_Torres_Valdivieso.pdf`](06_docs/Proyecto_BI_Fase1_Finizola_Torres_Valdivieso.pdf)).
