-- Q7. Emptied
-- Question: How many times each station became empty (bikes in the previous snapshot, none in the current one), ranked.
-- Use: LAG and a ranking function. Table: sample_status.
-- Comment: Using LAG partitioned by station, we count only transitions from >0 to 0 bikes (ignoring consecutive empty snapshots). Agra do Orzán (station 6) emptied the most times (72), followed by Riazor (66) and Elviña (64), with ties handled by RANK.

WITH transitions AS (
    SELECT
        station_id,
        num_bikes_available,
        LAG(num_bikes_available) OVER (
            PARTITION BY station_id
            ORDER BY last_reported
        ) AS prev_bikes
    FROM sample_status
),
emptied_counts AS (
    SELECT
        station_id,
        COUNT(*) FILTER (WHERE prev_bikes > 0 AND num_bikes_available = 0) AS times_emptied
    FROM transitions
    GROUP BY station_id
)
SELECT
    RANK() OVER (ORDER BY e.times_emptied DESC) AS rank,
    e.station_id,
    s.name,
    e.times_emptied
FROM emptied_counts e
LEFT JOIN sample_stations s ON e.station_id = s.station_id
ORDER BY rank, e.station_id;