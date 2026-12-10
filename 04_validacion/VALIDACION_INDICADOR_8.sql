SET search_path TO dwh;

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