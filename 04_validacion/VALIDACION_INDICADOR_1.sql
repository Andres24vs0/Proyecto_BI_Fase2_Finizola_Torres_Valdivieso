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
