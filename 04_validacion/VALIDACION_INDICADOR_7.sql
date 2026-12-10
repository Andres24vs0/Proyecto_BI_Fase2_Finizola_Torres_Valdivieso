SET search_path TO dwh;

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
