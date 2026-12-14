-- ============================================================================
-- PRUEBA EN VIVO - DEFENSA FASE II (3 TABLAS DISTINTAS)
-- Parámetro en Pentaho: P_WATERMARK = 2026-12-01
-- ============================================================================
BEGIN;

-- ESCENARIO 1: INSERT EN DIMENSIÓN (oltp.aseguradora -> dwh.dim_aseguradora)
INSERT INTO oltp.aseguradora (id_aseguradora, nombre)
VALUES (99, 'Seguros Horizonte BI');

-- ESCENARIO 2: DELETE EN DIMENSIÓN EXISTENTE (oltp.enfermedad -> dwh.dim_enfermedad)
DELETE FROM oltp.enfermedad
WHERE id_enfermedad = 98;

-- ESCENARIO 3A: INSERT EN HECHO (Nueva factura pendiente para la aseguradora 99)
INSERT INTO oltp.factura (id_factura, id_ingreso, ci_pac, id_aseguradora, f_emision, f_pago, estado_pago)
SELECT
    999,
    i.id_ingreso,
    i.ci_pac,
    99,
    DATE '2026-12-14',
    NULL,
    (SELECT estado_pago FROM oltp.factura WHERE f_pago IS NULL LIMIT 1)
FROM oltp.ingreso i
ORDER BY i.id_ingreso DESC
LIMIT 1;

INSERT INTO oltp.detalle_factura (id_detalle, id_factura, tipo_servicio, id_servicio, monto)
VALUES (
    999,
    999,
    (SELECT tipo_servicio FROM oltp.detalle_factura LIMIT 1),
    1,
    25000.00
);

-- ESCENARIO 3B: UPDATE EN HECHO ACUMULATIVO (Cobrar las 10 facturas pendientes más antiguas)
UPDATE oltp.factura
SET estado_pago = (SELECT estado_pago FROM oltp.factura WHERE f_pago IS NOT NULL LIMIT 1),
    f_pago      = DATE '2026-12-14'
WHERE id_factura IN (
    SELECT id_factura
    FROM oltp.factura
    WHERE f_pago IS NULL
      AND id_factura <> 999
    ORDER BY id_factura ASC
    LIMIT 10
);

COMMIT;