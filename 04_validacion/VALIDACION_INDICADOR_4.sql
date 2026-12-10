SET search_path TO dwh;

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
