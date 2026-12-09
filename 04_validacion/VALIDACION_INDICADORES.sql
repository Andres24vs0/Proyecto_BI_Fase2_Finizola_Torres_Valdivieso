SET search_path TO dwh;

-- ============================================================================
-- INDICADOR 1: Relación mensual ingresos–egresos del hospital
-- ============================================================================
WITH ingresos AS (
    SELECT t.año, t.numero_mes, SUM(f.monto) AS ingresos
    FROM dwh.hecho_facturacion f
    JOIN dwh.dim_tiempo t ON t.sk_tiempo = f.fecha_cobro
    JOIN dwh.dim_estado_factura e ON e.sk_estado_factura = f.estado_factura
    WHERE UPPER(e.descripcion) = 'PAGADA'
    GROUP BY t.año, t.numero_mes
),
egresos AS (
    SELECT t.año, t.numero_mes, SUM(i.gasto_equipos + i.honorario_equipo) AS egresos
    FROM dwh.hecho_intervencion i
    JOIN dwh.dim_tiempo t ON t.sk_tiempo = i.fecha
    GROUP BY t.año, t.numero_mes
)
SELECT
    COALESCE(ing.año, eg.año) AS año,
    COALESCE(ing.numero_mes, eg.numero_mes) AS mes,
    COALESCE(ing.ingresos, 0) AS ingresos,
    COALESCE(eg.egresos, 0) AS egresos,
    COALESCE(ing.ingresos, 0) - COALESCE(eg.egresos, 0) AS resultado_neto,
    ROUND(COALESCE(ing.ingresos, 0) / NULLIF(eg.egresos, 0), 2) AS relacion_ing_egr
FROM ingresos ing
FULL OUTER JOIN egresos eg
  ON eg.año = ing.año AND eg.numero_mes = ing.numero_mes
ORDER BY año, mes;

-- ============================================================================
-- INDICADOR 2: Antigüedad de la cartera pendiente por cliente
-- ============================================================================
WITH pendientes AS (
    SELECT
        CASE WHEN a.id_aseguradora = 0 THEN 'Pago Particular' ELSE a.nombre END AS cliente,
        f.numero_factura,
        f.monto,
        CURRENT_DATE - t.fecha_completa AS dias
    FROM dwh.hecho_facturacion f
    JOIN dwh.dim_tiempo t ON t.sk_tiempo = f.fecha_emision
    JOIN dwh.dim_estado_factura e ON e.sk_estado_factura = f.estado_factura
    JOIN dwh.dim_aseguradora a ON a.sk_aseguradora = f.aseguradora
    WHERE UPPER(e.descripcion) <> 'PAGADA'
)
SELECT
    cliente,
    COUNT(DISTINCT numero_factura) AS facturas,
    SUM(CASE WHEN dias <= 30 THEN monto ELSE 0 END) AS tramo_0_30,
    SUM(CASE WHEN dias BETWEEN 31 AND 60 THEN monto ELSE 0 END) AS tramo_31_60,
    SUM(CASE WHEN dias BETWEEN 61 AND 90 THEN monto ELSE 0 END) AS tramo_61_90,
    SUM(CASE WHEN dias > 90 THEN monto ELSE 0 END) AS tramo_mas_90,
    SUM(monto) AS saldo_total,
    ROUND(100.0 * SUM(CASE WHEN dias > 90 THEN monto ELSE 0 END) / NULLIF(SUM(monto), 0), 2) AS pct_mora_critica
FROM pendientes
GROUP BY cliente
ORDER BY saldo_total DESC;

-- ============================================================================
-- INDICADOR 3: Carga y productividad quirúrgica por médico
-- ============================================================================
SELECT
    m.descripcion_especialidad_principal AS especialidad,
    m.nombre || ' ' || m.apellido AS medico,
    COUNT(*) AS num_intervenciones,
    ROUND(SUM(i.duracion) / 60.0, 1) AS horas_quirurgicas,
    ROUND(100.0 * SUM(CASE WHEN UPPER(di.nivel_riesgo) = 'ALTO' THEN 1 ELSE 0 END) / COUNT(*), 2) AS pct_alto_riesgo,
    ROUND(SUM(i.honorario_equipo / NULLIF(em.cantidad, 0)), 2) AS honorarios_asignados
FROM dwh.hecho_intervencion i
JOIN dwh.dim_equipo_medicos em ON em.sk_equipo_medicos = i.equipo_medicos
JOIN dwh.puente_medicos pm ON pm.fk_equipo_medicos = em.sk_equipo_medicos
JOIN dwh.dim_medico m ON m.sk_medico = pm.fk_medico
JOIN dwh.dim_intervencion di ON di.sk_intervencion = i.intervencion
JOIN dwh.dim_tiempo t ON t.sk_tiempo = i.fecha
-- WHERE t.año = 2026  -- Descomenta si deseas filtrar un año específico
GROUP BY m.descripcion_especialidad_principal, m.ci_medico, m.nombre, m.apellido
ORDER BY horas_quirurgicas DESC;

-- ============================================================================
-- INDICADOR 4: Complejidad diagnóstica por ingreso y especialidad
-- ============================================================================
WITH por_ingreso AS (
    SELECT
        m.descripcion_especialidad_principal AS especialidad,
        d.numero_ingreso,
        COUNT(*) AS num_diagnosticos,
        SUM(d.costo) AS costo_ingreso
    FROM dwh.hecho_diagnostico d
    JOIN dwh.dim_medico m ON m.sk_medico = d.medico
    JOIN dwh.dim_tiempo t ON t.sk_tiempo = d.fecha_elaboracion
    -- WHERE t.año = 2026
    GROUP BY m.descripcion_especialidad_principal, d.numero_ingreso
)
SELECT
    especialidad,
    COUNT(*) AS ingresos_atendidos,
    ROUND(AVG(num_diagnosticos), 2) AS prom_diagnosticos_ingreso,
    ROUND(100.0 * SUM(CASE WHEN num_diagnosticos >= 3 THEN 1 ELSE 0 END) / COUNT(*), 2) AS pct_multimorbilidad,
    ROUND(AVG(costo_ingreso), 2) AS costo_prom_ingreso
FROM por_ingreso
GROUP BY especialidad
ORDER BY prom_diagnosticos_ingreso DESC;

-- ============================================================================
-- INDICADOR 5: Tasa de efectos secundarios por medicina y laboratorio
-- ============================================================================
WITH aplicaciones AS (
    SELECT DISTINCT medicina, tratamiento, paciente, numero_ingreso
    FROM dwh.hecho_tratamiento
),
con_efecto AS (
    SELECT
        h.medicina, h.tratamiento, h.paciente, h.numero_ingreso,
        MAX(CASE WHEN UPPER(es.severidad) = 'GRAVE' THEN 1 ELSE 0 END) AS tuvo_grave
    FROM dwh.hecho_efecto_secundario_tratamiento h
    JOIN dwh.dim_efecto_secundario es ON es.sk_efecto_secundario = h.efecto_secundario
    GROUP BY h.medicina, h.tratamiento, h.paciente, h.numero_ingreso
)
SELECT
    m.nombre_proveedor AS laboratorio,
    m.nombre AS medicina,
    COUNT(*) AS aplicaciones,
    COUNT(ce.medicina) AS aplicaciones_con_efecto,
    ROUND(100.0 * COUNT(ce.medicina) / COUNT(*), 2) AS tasa_efectos,
    ROUND(100.0 * COALESCE(SUM(ce.tuvo_grave), 0) / COUNT(*), 2) AS tasa_graves
FROM aplicaciones a
JOIN dwh.dim_medicina m ON m.sk_medicina = a.medicina
LEFT JOIN con_efecto ce
  ON ce.medicina = a.medicina
 AND ce.tratamiento = a.tratamiento
 AND ce.paciente = a.paciente
 AND ce.numero_ingreso = a.numero_ingreso
GROUP BY m.nombre_proveedor, m.nombre
HAVING COUNT(*) >= 1 -- En producción se recomienda >= 10
ORDER BY tasa_graves DESC, tasa_efectos DESC;

-- ============================================================================
-- INDICADOR 6: Presión epidemiológica regional sobre el hospital
-- ============================================================================
WITH epi AS (
    SELECT
        se.id_estado, se.nombre_estado, h.enfermedad,
        SUM(h.cantidad_casos) AS casos,
        MAX(h.cantidad_habitantes) AS habitantes
    FROM dwh.hecho_epidemiologia h
    JOIN dwh.dim_situacion_epidemiologica se
      ON se.sk_situacion_epidemiologica = h.situacion_epidemiologica
    WHERE UPPER(se.descripcion) = 'ALARMA'
    GROUP BY se.id_estado, se.nombre_estado, h.enfermedad
),
hosp AS (
    SELECT p.id_estado, d.enfermedad, COUNT(DISTINCT p.ci_paciente) AS pacientes_atendidos
    FROM dwh.hecho_diagnostico d
    JOIN dwh.dim_paciente p ON p.sk_paciente = d.paciente
    GROUP BY p.id_estado, d.enfermedad
)
SELECT
    e.nombre_estado,
    en.nombre AS enfermedad,
    e.casos,
    ROUND(e.casos * 100000.0 / NULLIF(e.habitantes, 0), 2) AS tasa_100k_hab,
    COALESCE(h.pacientes_atendidos, 0) AS pacientes_atendidos,
    ROUND(100.0 * COALESCE(h.pacientes_atendidos, 0) / NULLIF(e.casos, 0), 2) AS pct_captacion
FROM epi e
JOIN dwh.dim_enfermedad en ON en.sk_enfermedad = e.enfermedad
LEFT JOIN hosp h ON h.id_estado = e.id_estado AND h.enfermedad = e.enfermedad
ORDER BY tasa_100k_hab DESC;

-- ============================================================================
-- INDICADOR 7: Cobertura efectiva de hospitalización por aseguradora
-- ============================================================================
SELECT
    a.nombre AS aseguradora,
    COUNT(DISTINCT h.numero_ingreso) AS hospitalizaciones,
    SUM(h.dias_estadia) AS dias_totales,
    SUM(h.dias_cubiertos_seguro) AS dias_cubiertos,
    ROUND(100.0 * SUM(h.dias_cubiertos_seguro) / NULLIF(SUM(h.dias_estadia), 0), 2) AS pct_dias_cubiertos,
    SUM((h.dias_estadia - COALESCE(h.dias_cubiertos_seguro, 0)) * h.costo_diario) AS costo_no_cubierto
FROM dwh.hecho_hospitalizacion h
JOIN dwh.puente_polizas pp
  ON pp.fk_grupo_polizas = h.grupo_polizas
 AND pp.indicador_principal = 1
JOIN dwh.dim_poliza po ON po.sk_poliza = pp.fk_poliza
JOIN dwh.dim_aseguradora a ON a.sk_aseguradora = po.fk_aseguradora
JOIN dwh.dim_tiempo t ON t.sk_tiempo = h.fecha_inicio
WHERE po.indicador_hospitalizacion = 1
-- AND t.año = 2026
GROUP BY a.nombre
ORDER BY pct_dias_cubiertos ASC;

-- ============================================================================
-- INDICADOR 8: Impacto del perfil de riesgo clínico en las intervenciones
-- ============================================================================
WITH ultima_historia AS (
    SELECT
        p.ci_paciente, hm.peso_actual, hm.peso_ideal,
        ROW_NUMBER() OVER (PARTITION BY p.ci_paciente ORDER BY t.fecha_completa DESC) AS rn
    FROM dwh.hecho_historia_medica hm
    JOIN dwh.dim_paciente p ON p.sk_paciente = hm.paciente
    JOIN dwh.dim_tiempo t ON t.sk_tiempo = hm.fecha_registro
),
perfil AS (
    SELECT
        p.sk_paciente,
        COALESCE(p.indicador_hipertenso, 0)
        + COALESCE(p.indicador_diabetes, 0)
        + COALESCE(p.indicador_artritis, 0)
        + COALESCE(p.indicador_osteoporosis, 0)
        + CASE WHEN u.peso_actual > 1.2 * u.peso_ideal THEN 1 ELSE 0 END AS num_factores
    FROM dwh.dim_paciente p
    LEFT JOIN ultima_historia u ON u.ci_paciente = p.ci_paciente AND u.rn = 1
)
SELECT
    CASE WHEN pf.num_factores >= 3 THEN '3 o más' ELSE CAST(pf.num_factores AS VARCHAR) END AS factores_riesgo,
    COUNT(*) AS intervenciones,
    ROUND(AVG(i.duracion), 1) AS duracion_prom_min,
    ROUND(AVG(i.costo), 2) AS costo_prom_paciente,
    ROUND(100.0 * SUM(CASE WHEN UPPER(di.nivel_riesgo) = 'ALTO' THEN 1 ELSE 0 END) / COUNT(*), 2) AS pct_alto_riesgo
FROM dwh.hecho_intervencion i
JOIN perfil pf ON pf.sk_paciente = i.paciente
JOIN dwh.dim_intervencion di ON di.sk_intervencion = i.intervencion
GROUP BY 1
ORDER BY 1;