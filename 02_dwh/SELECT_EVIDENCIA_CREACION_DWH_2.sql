SELECT COUNT(*) AS total_fechas, MIN(fecha_completa) AS min_fecha, MAX(fecha_completa) AS max_fecha
FROM dwh.Dim_Tiempo
WHERE sk_tiempo <> -1;