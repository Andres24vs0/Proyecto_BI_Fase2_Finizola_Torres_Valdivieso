SET search_path TO dwh;

-- ============================================================================
-- INDICADOR 3: Carga y productividad quirúrgica por médico
-- ============================================================================
SELECT
    m.descripcion_especialidad_principal AS especialidad,
    m.nombre || ' ' || m.apellido AS medico,
    COUNT(*) AS num_intervenciones,
    ROUND(SUM(i.duracion) / 60.0, 1) AS horas_quirurgicas,
    ROUND(100.0 * SUM(CASE WHEN UPPER(di.nivel_riesgo) = 'ALTO' THEN 1 ELSE 0 END) / COUNT(*), 2) AS pct_alto_riesgo,
    ROUND(SUM(i.honorario_equipo / NULLIF(em.cantidad, 0)), 2) AS honorarios_asignados
FROM dwh.hecho_intervencion i
JOIN dwh.dim_equipo_medicos em ON em.sk_equipo_medicos = i.equipo_medicos
JOIN dwh.puente_medicos pm ON pm.fk_equipo_medicos = em.sk_equipo_medicos
JOIN dwh.dim_medico m ON m.sk_medico = pm.fk_medico
JOIN dwh.dim_intervencion di ON di.sk_intervencion = i.intervencion
JOIN dwh.dim_tiempo t ON t.sk_tiempo = i.fecha
-- WHERE t.año = 2026  -- Descomenta si deseas filtrar un año específico
GROUP BY m.descripcion_especialidad_principal, m.ci_medico, m.nombre, m.apellido
ORDER BY horas_quirurgicas DESC;
