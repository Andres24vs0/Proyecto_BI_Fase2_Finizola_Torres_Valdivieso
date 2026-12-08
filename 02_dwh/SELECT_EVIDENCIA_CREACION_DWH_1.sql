SELECT COUNT(*) AS total_tablas_dwh
FROM information_schema.tables
WHERE table_schema = 'dwh';

