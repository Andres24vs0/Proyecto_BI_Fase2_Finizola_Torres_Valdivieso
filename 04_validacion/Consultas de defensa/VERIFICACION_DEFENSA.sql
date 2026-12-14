-- 1. Escenario 1: Confirmar INSERT en Dim_Aseguradora (debe aparecer 99 y total subir +1)
SELECT (SELECT COUNT(*) FROM dwh.dim_aseguradora) AS total_aseguradoras,
       sk_aseguradora, id_aseguradora, nombre
FROM dwh.dim_aseguradora
WHERE id_aseguradora = 99;

-- 2. Escenario 2: Confirmar DELETE en Dim_Enfermedad (98 debe devolver 0 filas y total bajar -1)
SELECT COUNT(*) AS total_enfermedades,
       COUNT(*) FILTER (WHERE id_enfermedad = 98) AS existe_98
FROM dwh.dim_enfermedad;

-- 3. Escenario 3: Confirmar factura nueva (999) + 10 cobros nuevos (total facturas sube de 200 a 201)
SELECT
    (SELECT COUNT(*) FROM dwh.hecho_facturacion) AS total_facturas_dwh,
    COUNT(*) FILTER (WHERE hf.numero_factura = 999) AS factura_nueva_999,
    COUNT(*) FILTER (WHERE dt_cob.fecha_completa = '2026-12-14') AS facturas_cobradas_hoy,
    COALESCE(SUM(hf.monto) FILTER (WHERE dt_cob.fecha_completa = '2026-12-14'), 0) AS monto_cobrado_hoy
FROM dwh.hecho_facturacion hf
LEFT JOIN dwh.dim_tiempo dt_cob ON dt_cob.sk_tiempo = hf.fecha_cobro;