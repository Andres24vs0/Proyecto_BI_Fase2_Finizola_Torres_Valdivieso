-- ============================================================================
-- RECONCILIACIÓN DE CONTEOS Y TOTALES: ORIGEN (OLTP / STAGING) VS DWH
-- ============================================================================

-- 1. FACTURACIÓN (Monto total facturado)
SELECT
    '1. Facturación (Suma monto)' AS prueba,
    (SELECT ROUND(SUM(monto)::numeric, 2) FROM oltp.detalle_factura) AS valor_origen,
    (SELECT ROUND(SUM(monto)::numeric, 2) FROM dwh.hecho_facturacion) AS valor_dwh,
    (SELECT ROUND(SUM(monto)::numeric, 2) FROM oltp.detalle_factura)
    - (SELECT ROUND(SUM(monto)::numeric, 2) FROM dwh.hecho_facturacion) AS diferencia

UNION ALL
-- 2. INTERVENCIONES (Conteo y suma de costos)
SELECT
    '2a. Intervenciones (Conteo)',
    (SELECT COUNT(*)::numeric FROM oltp.practica),
    (SELECT COUNT(*)::numeric FROM dwh.hecho_intervencion),
    (SELECT COUNT(*)::numeric FROM oltp.practica) - (SELECT COUNT(*)::numeric FROM dwh.hecho_intervencion)

UNION ALL
SELECT
    '2b. Intervenciones (Suma costo)',
    (SELECT ROUND(SUM(costo)::numeric, 2) FROM oltp.practica),
    (SELECT ROUND(SUM(costo)::numeric, 2) FROM dwh.hecho_intervencion),
    (SELECT ROUND(SUM(costo)::numeric, 2) FROM oltp.practica)
    - (SELECT ROUND(SUM(costo)::numeric, 2) FROM dwh.hecho_intervencion)

UNION ALL
-- 3. DIAGNÓSTICOS (Conteo y suma de costos)
SELECT
    '3a. Diagnósticos (Conteo)',
    (SELECT COUNT(*)::numeric FROM oltp.realiza),
    (SELECT COUNT(*)::numeric FROM dwh.hecho_diagnostico),
    (SELECT COUNT(*)::numeric FROM oltp.realiza) - (SELECT COUNT(*)::numeric FROM dwh.hecho_diagnostico)

UNION ALL
SELECT
    '3b. Diagnósticos (Suma costo)',
    (SELECT ROUND(SUM(d.costo)::numeric, 2) FROM oltp.realiza r JOIN oltp.diagn d ON d.id_diagn = r.id_diagn),
    (SELECT ROUND(SUM(costo)::numeric, 2) FROM dwh.hecho_diagnostico),
    (SELECT ROUND(SUM(d.costo)::numeric, 2) FROM oltp.realiza r JOIN oltp.diagn d ON d.id_diagn = r.id_diagn)
    - (SELECT ROUND(SUM(costo)::numeric, 2) FROM dwh.hecho_diagnostico)

UNION ALL
-- 4. TRATAMIENTOS (Conteo a nivel de medicina y suma de costos)
SELECT
    '4a. Tratamientos (Conteo líneas)',
    (SELECT COUNT(*)::numeric FROM oltp.prescribe p JOIN oltp.aplica a ON a.id_tratamiento = p.id_tratamiento),
    (SELECT COUNT(*)::numeric FROM dwh.hecho_tratamiento),
    (SELECT COUNT(*)::numeric FROM oltp.prescribe p JOIN oltp.aplica a ON a.id_tratamiento = p.id_tratamiento)
    - (SELECT COUNT(*)::numeric FROM dwh.hecho_tratamiento)

UNION ALL
SELECT
    '4b. Tratamientos (Suma costo)',
    (SELECT ROUND(SUM(t.costo)::numeric, 2) FROM oltp.prescribe p JOIN oltp.tratamiento t ON t.id_tratamiento = p.id_tratamiento),
    (SELECT ROUND(SUM(costo_total)::numeric, 2) FROM dwh.hecho_tratamiento),
    (SELECT ROUND(SUM(t.costo)::numeric, 2) FROM oltp.prescribe p JOIN oltp.tratamiento t ON t.id_tratamiento = p.id_tratamiento)
    - (SELECT ROUND(SUM(costo_total)::numeric, 2) FROM dwh.hecho_tratamiento)

UNION ALL
-- 5. EFECTOS SECUNDARIOS (Conteo de eventos)
SELECT
    '5. Efectos secundarios (Conteo)',
    (SELECT COUNT(*)::numeric FROM oltp.prescribe_efecto pe JOIN oltp.prescribe p ON p.id_prescribe = pe.id_prescribe JOIN oltp.aplica a ON a.id_tratamiento = p.id_tratamiento),
    (SELECT COUNT(*)::numeric FROM dwh.hecho_efecto_secundario_tratamiento),
    (SELECT COUNT(*)::numeric FROM oltp.prescribe_efecto pe JOIN oltp.prescribe p ON p.id_prescribe = pe.id_prescribe JOIN oltp.aplica a ON a.id_tratamiento = p.id_tratamiento)
    - (SELECT COUNT(*)::numeric FROM dwh.hecho_efecto_secundario_tratamiento)

UNION ALL
-- 6. HOSPITALIZACIÓN (Conteo y suma de días)
SELECT
    '6a. Hospitalización (Conteo)',
    (SELECT COUNT(*)::numeric FROM oltp.ocupa),
    (SELECT COUNT(*)::numeric FROM dwh.hecho_hospitalizacion),
    (SELECT COUNT(*)::numeric FROM oltp.ocupa) - (SELECT COUNT(*)::numeric FROM dwh.hecho_hospitalizacion)

UNION ALL
SELECT
    '6b. Hospitalización (Suma días)',
    (SELECT SUM(COALESCE(cantidad_dias, f_fin - f_inicio))::numeric FROM oltp.ocupa),
    (SELECT SUM(dias_estadia)::numeric FROM dwh.hecho_hospitalizacion),
    (SELECT SUM(COALESCE(cantidad_dias, f_fin - f_inicio))::numeric FROM oltp.ocupa)
    - (SELECT SUM(dias_estadia)::numeric FROM dwh.hecho_hospitalizacion)

UNION ALL
-- 7. HISTORIAS MÉDICAS (Archivo CSV limpio vs DWH)
SELECT
    '7. Historias médicas (Conteo)',
    (SELECT COUNT(*)::numeric FROM staging.stg_raw_historias_medicas),
    (SELECT COUNT(*)::numeric FROM dwh.hecho_historia_medica),
    (SELECT COUNT(*)::numeric FROM staging.stg_raw_historias_medicas)
    - (SELECT COUNT(*)::numeric FROM dwh.hecho_historia_medica)

UNION ALL
-- 8. EPIDEMIOLOGÍA (Archivo TXT limpio vs DWH)
SELECT
    '8a. Epidemiología (Conteo)',
    (SELECT COUNT(*)::numeric FROM staging.stg_raw_epidemiologia),
    (SELECT COUNT(*)::numeric FROM dwh.hecho_epidemiologia),
    (SELECT COUNT(*)::numeric FROM staging.stg_raw_epidemiologia)
    - (SELECT COUNT(*)::numeric FROM dwh.hecho_epidemiologia)

UNION ALL
SELECT
    '8b. Epidemiología (Suma casos)',
    (SELECT SUM(cant_casos::integer)::numeric FROM staging.stg_raw_epidemiologia),
    (SELECT SUM(cantidad_casos)::numeric FROM dwh.hecho_epidemiologia),
    (SELECT SUM(cant_casos::integer)::numeric FROM staging.stg_raw_epidemiologia)
    - (SELECT SUM(cantidad_casos)::numeric FROM dwh.hecho_epidemiologia)

ORDER BY prueba;