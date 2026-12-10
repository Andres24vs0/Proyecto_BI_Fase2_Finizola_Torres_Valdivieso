SET search_path TO dwh;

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
