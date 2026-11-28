--C1 VAloraciones,promedio, y meses con datos por anio
SELECT d.anio,
count(*) AS valoraciones,
round(avg(f.valor), 2) AS promedio,
count(DISTINCT d.mes) AS meses_con_datos
FROM estrella.fact_valoracion f
JOIN estrella.dim_fecha d USING (fecha)
GROUP BY d.anio
ORDER BY d.anio;



--C2 CAmbio de un anio alsiguiente (funcion de LAG)
WITH anual AS (
SELECT d.anio,
count(*) AS valoraciones,
round(avg(f.valor), 2) AS promedio,
count(DISTINCT d.mes) AS meses
FROM estrella.fact_valoracion f
JOIN estrella.dim_fecha d USING (fecha)
GROUP BY d.anio
)
SELECT anio,
meses,
valoraciones,
valoraciones - LAG(valoraciones) OVER (ORDER BY anio) AS cambio_valoraciones,
promedio,
promedio - LAG(promedio) OVER (ORDER BY anio) AS cambio_promedio
FROM anual
ORDER BY anio;




--C3 Comparacion de decadas, ajustadas por meses con datos
SELECT d.decada,
count(*) AS valoraciones,
round(avg(f.valor), 2) AS promedio,
count(DISTINCT d.anio) AS anios_con_datos,
count(DISTINCT d.anio * 100 + d.mes) AS meses_con_datos,
round (count(*) * 1.0 / count(DISTINCT d.anio * 100 + d.mes), 1) AS
valoraciones_por_mes
FROM estrella.fact_valoracion f
JOIN estrella.dim_fecha d USING (fecha)
GROUP BY d.decada
ORDER BY d.decada;




--C4 Meses atipicos lejos de la media 
WITH mensual AS (
SELECT d.anio, d.mes, count(*) AS valoraciones
FROM estrella.fact_valoracion f
JOIN estrella.dim_fecha d USING (fecha)
GROUP BY d.anio, d.mes
),
estadistica AS (
SELECT anio, mes, valoraciones,
avg(valoraciones) OVER () AS media,
stddev(valoraciones) OVER () AS desviacion
FROM mensual
)
SELECT anio, mes, valoraciones,
round(media, 1) AS media,
round((valoraciones - media) / desviacion, 2) AS puntaje_z
FROM estadistica
WHERE abs(valoraciones - media) > 2 * desviacion
ORDER BY puntaje_z DESC;


--C5 obras que concentran el mes mas atipico
SELECT o.titulo,
count(*) AS valoraciones,
round(avg(f.valor), 2) AS promedio,
round (100.0 * count(*) / sum(count(*)) OVER (), 1) AS porcentaje_del_mes
FROM estrella.fact_valoracion f
JOIN estrella.dim_obra o USING (obra_sk)
JOIN estrella.dim_fecha d USING (fecha)
WHERE d.anio = 2020 AND d.mes = 12
GROUP BY o.obra_sk, o.titulo
ORDER BY valoraciones DESC
LIMIT 10;

