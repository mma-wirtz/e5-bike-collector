-- Q1. Latest status
-- Question: For each station, its latest snapshot with the name and the percentage of the station that is full.
-- Use: ROW_NUMBER. Tables: sample_status, sample_stations.
-- Comment: A última captura das 25 estacións corresponde ao 12 de abril ás 23:55 UTC. Obelisco, Ciudad Vieja, Oza e Os Mallos presentan unha ocupación do 100 %, mentres que cinco estacións están completamente baleiras.

WITH latest AS (
    SELECT
        *,
        ROW_NUMBER() OVER (
            PARTITION BY station_id
            ORDER BY last_reported DESC
        ) AS rn
    FROM sample_status
)
SELECT
    l.station_id,
    s.name,
    l.last_reported,
    l.num_bikes_available,
    s.capacity,
    ROUND(
        100.0 * l.num_bikes_available / NULLIF(s.capacity, 0),
        2
    ) AS pct_full
FROM latest l
JOIN sample_stations s
    ON l.station_id = s.station_id
WHERE l.rn = 1
ORDER BY pct_full DESC NULLS LAST, l.station_id;