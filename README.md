# Proyecto final: evolución temporal de las valoraciones de Open Library

Autora: Alison Mcfarlane
Caso de estudio: A (evolución temporal de las valoraciones)
Fecha del snapshot: 2026-11-27
Basado en el repositorio del curso: https://github.com/porrasgp/bigdata-openlibrary

## 1. Pregunta de negocio

¿Cómo cambian el número de valoraciones y su promedio por año y por década en la muestra de Open Library, y qué meses se alejan del patrón normal?

## 2. Fuente de datos

- CSV de `muestra/csv/` (authors, editions, works, ratings y reading-log).
- Datos públicos de Open Library, licencia CC0 1.0.
- Las valoraciones van del 2018-05-05 al 2026-10-31. El calendario `dim_fecha` va del 2017-11-01 al 2026-10-31.
- Los datos generados (`data/`) no se suben al repositorio.

## 3. Entorno probado

Ubuntu 26.04 en VirtualBox, con 7 GB de RAM. Python 3.14.4, Java 21 (OpenJDK), PostgreSQL 18 (instalado con apt), Hadoop 3.5.0 y PySpark 4.3.0 (instalados por `entorno.sh`) y psycopg 3.3.8.

## 4. Pasos para reproducir desde cero

Requisitos: un usuario con sudo, conexión a internet y varios GB libres. La primera ejecución descarga Hadoop (unos 555 MB) y las dependencias de Python.

### Paso 1. Descargar el repositorio

```
git clone https://github.com/data-by-alisonmc/Alison_bigdata_openlibrary.git
cd Alison_bigdata_openlibrary
```

### Paso 2. PostgreSQL del sistema

```
sudo apt update
sudo apt install -y postgresql postgresql-client
sudo systemctl stop postgresql
sudo systemctl disable postgresql
```

Se detiene el servicio de Ubuntu porque ocupa el puerto 5432. El script del curso crea su propio servidor en `~/pgdata`.

### Paso 3. Variables y entorno

```
export OL_FECHA=2026-11-27
export OL_PGBIN=/usr/lib/postgresql/18/bin
source entorno.sh
ol_detectar_java
ol_detectar_hadoop
```

`ol_detectar_hadoop` descarga e instala Hadoop si no existe.

### Paso 4. Configurar Hadoop

El Hadoop descargado trae `core-site.xml` y `hdfs-site.xml` vacíos, y `entorno.sh` solo los escribe si faltan. Hay que apartarlos y regenerarlos:

```
mv $HADOOP_HOME/etc/hadoop/core-site.xml $HADOOP_HOME/etc/hadoop/core-site.xml.bak
mv $HADOOP_HOME/etc/hadoop/hdfs-site.xml $HADOOP_HOME/etc/hadoop/hdfs-site.xml.bak
ol_configurar_hadoop_base "$HADOOP_HOME"
hdfs getconf -confKey fs.defaultFS
```

El último comando debe mostrar `hdfs://localhost:8020`.

### Paso 5. Python, PostgreSQL y HDFS

```
ol_detectar_venv "pyspark, psycopg"
ol_detectar_pg
ol_asegurar_postgres
ol_asegurar_roles_pg
ol_asegurar_hdfs
```

Comprobación: `pg_isready -h localhost -p 5432` debe decir `accepting connections`, y `jps` debe listar `NameNode` y `DataNode`.

### Paso 6. Medallion (bronze, silver y gold)

```
"$VENV/bin/python3" etl/01_bronze.py
"$VENV/bin/python3" etl/02_silver.py
"$VENV/bin/python3" etl/03_gold.py
```

### Paso 7. Publicar el gold en HDFS

```
bash hdfs/cargar_gold.sh 2026-11-27 --verificar-hash
bash hdfs/reportar_hdfs.sh /medallion/gold/fecha=2026-11-27
```

### Paso 8. Cargar PostgreSQL

```
"$VENV/bin/python3" postgres/cargar_gold.py --reiniciar
"$PGBIN/psql" -v ON_ERROR_STOP=1 -d "$PGDATABASE" -f sql/verificar.sql
```

### Paso 9. Consultas y optimización

```
psql -P pager=off -f sql/mis_consultas.sql
psql -P pager=off -f sql/optimizacion.sql
```

## 5. Resultados esperados

| Etapa | Resultado |
|---|---|
| Silver | authors 381, works 200, editions 1504 (3 rechazadas por `titulo_vacio`), ratings 47443 y reading_log 1160547 |
| Gold | dim_obra 200, dim_fecha 3287, fact_valoracion 47443, fact_lectura 1160547 y resumen 9 |
| HDFS | 5 archivos en `/medallion/gold/fecha=2026-11-27`, con tamaño y SHA-256 verificados, 5 bloques y replicación 1 |
| PostgreSQL | las mismas cinco tablas, y las cuatro comprobaciones de integridad en 0 |

## 6. Lo que se añadió al repositorio del curso

- Validación propia `fecha_futura` en `etl/02_silver.py`: rechaza valoraciones con fecha posterior al día de ejecución. En esta muestra rechaza 0 filas, y queda como guarda para futuros volcados.
- `sql/mis_consultas.sql`: cinco consultas del caso A, con joins, agregaciones y funciones de ventana.
- `sql/optimizacion.sql`: `EXPLAIN ANALYZE` de dos consultas, medido con y sin el índice `idx_valoracion_fecha`.
- Los pasos 2 y 4 de arriba, que no estaban en el manual del curso.

## 7. Limitaciones

- 2018 (8 meses) y 2026 (10 meses) son años incompletos, y no son comparables directamente con los demás.
- Solo hay dos décadas en la muestra, y la de 2010 tiene apenas 20 meses de datos.
- Los tiempos de `EXPLAIN ANALYZE` varían mucho en la VM, así que se comparan medianas y el costo estimado del plan.
- PostgreSQL usa autenticación `trust` y HDFS replicación 1: es una configuración de clase, no de producción.
- `muestra/csv/reading-log.csv` pesa unos 52 MB y GitHub avisa de que supera los 50 MB recomendados.
