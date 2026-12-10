SET search_path TO dwh;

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
