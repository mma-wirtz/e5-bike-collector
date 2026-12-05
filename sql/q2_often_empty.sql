-- Q2. Often empty
-- Question: The five stations with the highest percentage of snapshots with no bikes.
-- Use: RANK. Explain in the comment what happens with ties. Tables: sample_status, sample_stations.
-- Comment: A Falperra é a estación que permanece baleira na maior porcentaxe de capturas (16,62 %), seguida de Palexco (16,57 %) e Cuatro Camiños (16,52 %). RANK asigna a mesma posición ás estacións empatadas e salta as seguintes posicións, polo que poderían aparecer máis de cinco estacións se houbese un empate na quinta posición.

WITH empty_stats AS (
    SELECT
        station_id,
        COUNT(*) AS total_snapshots,
        COUNT(*) FILTER (
            WHERE num_bikes_available = 0
        ) AS empty_snapshots,
        100.0 * COUNT(*) FILTER (
            WHERE num_bikes_available = 0
        ) / COUNT(*) AS pct_empty
    FROM sample_status
    GROUP BY station_id
),
ranked AS (
    SELECT
        *,
        RANK() OVER (
            ORDER BY pct_empty DESC
        ) AS position
    FROM empty_stats
)
SELECT
    r.position,
    r.station_id,
    s.name,
    r.total_snapshots,
    r.empty_snapshots,
    ROUND(r.pct_empty, 2) AS pct_empty
FROM ranked r
JOIN sample_stations s
    ON r.station_id = s.station_id
WHERE r.position <= 5
ORDER BY r.position, r.station_id;