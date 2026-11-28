
--Optimizacion EXPLAIN ANALYZE de dos consults propiaas mias
\echo ===01: valoraciones de diciembre de 2020
EXPLAIN ANALYZE 
SELECT count(*)
FROM estrella.fact_valoracion f
JOIN estrella.dim_fecha d USING (fecha)
WHERE  d.anio = 2020 AND d.mes = 12;

\echo ===02: obras que concentran diciembre de 2020
EXPLAIN ANALYZE
SELECT o.titulo, count(*) AS valoraciones
FROM estrella.fact_valoracion f
JOIN estrella.dim_obra o USING (obra_sk)
JOIN estrella.dim_fecha d USING (fecha)
WHERE  d.anio = 2020 AND d.mes = 12
GROUP BY  o.obra_sk,  o.titulo
ORDER BY valoraciones DESC
LIMIT 10;
