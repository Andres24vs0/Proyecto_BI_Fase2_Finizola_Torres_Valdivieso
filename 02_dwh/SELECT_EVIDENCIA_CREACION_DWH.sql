SELECT table_schema, COUNT(*) AS total_tablas
FROM information_schema.tables
WHERE table_schema IN ('oltp', 'staging', 'dwh')
GROUP BY table_schema
ORDER BY table_schema;
