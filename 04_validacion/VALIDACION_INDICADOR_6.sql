SET search_path TO dwh;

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
