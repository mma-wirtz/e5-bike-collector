-- Q5. Moving average
-- Question: For station 1, the average number of bikes in the last hour at each moment, by rows (ROWS) and by time (RANGE), around 9 April at 14:00.
-- Use: AVG ... OVER with ROWS and with RANGE. Explain the difference in the comment. Table: sample_status.
-- Comment: Arredor das 14:00 do 9 de abril hai un oco nos datos no que faltan capturas. ROWS BETWEEN 11 PRECEDING AND CURRENT ROW fai sempre a media das últimas 12 filas físicas (collendo datos antigos de hai máis dunha hora), mentres que RANGE BETWEEN INTERVAL '1 hour' PRECEDING AND CURRENT ROW fai estritamente a media só das capturas cuxa marca de tempo cae dentro da ventá real de 60 minutos.

WITH moving AS (
    SELECT
        last_reported,
        num_bikes_available,
        ROUND(AVG(num_bikes_available) OVER (
            ORDER BY last_reported
            ROWS BETWEEN 11 PRECEDING AND CURRENT ROW
        ), 2) AS avg_rows,
        ROUND(AVG(num_bikes_available) OVER (
            ORDER BY last_reported
            RANGE BETWEEN INTERVAL '1 hour' PRECEDING AND CURRENT ROW
        ), 2) AS avg_range
    FROM sample_status
    WHERE station_id = '1'
)
SELECT *
FROM moving
WHERE last_reported BETWEEN '2026-04-09 12:30:00+00' AND '2026-04-09 15:30:00+00'
ORDER BY last_reported;