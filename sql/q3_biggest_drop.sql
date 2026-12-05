-- Q3. Biggest drop
-- Question: The five largest decreases in the number of bikes between two consecutive snapshots of the same station.
-- Use: LAG. Only compare snapshots that are five minutes apart. Table: sample_status.
-- Comment: Os maiores descensos observados corresponden ás estacións de Elviña e Paseo das Pontes, cunha redución de catro bicicletas en cinco minutos. Só se comparan capturas separadas por cinco minutos para evitar resultados distorsionados polas interrupcións na recollida.

WITH previous AS (
    SELECT
        station_id,
        last_reported,
        num_bikes_available,
        LAG(last_reported) OVER (
            PARTITION BY station_id
            ORDER BY last_reported
        ) AS previous_time,
        LAG(num_bikes_available) OVER (
            PARTITION BY station_id
            ORDER BY last_reported
        ) AS previous_bikes
    FROM sample_status
)
SELECT
    station_id,
    previous_time,
    last_reported,
    previous_bikes,
    num_bikes_available,
    previous_bikes - num_bikes_available AS bikes_drop
FROM previous
WHERE last_reported - previous_time = INTERVAL '5 minutes'
    AND previous_bikes > num_bikes_available
ORDER BY bikes_drop DESC, station_id, last_reported
LIMIT 5;