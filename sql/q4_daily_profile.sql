-- Q4. Daily profile
-- Question: The average percentage of bikes available for each hour of the day, on weekdays and at weekends, in two columns.
-- Use: EXTRACT(hour ...), EXTRACT(isodow ...). Tables: sample_status, sample_stations.
-- Comment: Nos días laborables, a dispoñibilidade media alcanza o mínimo ás 09:00 UTC (36,39 %) e o máximo ás 19:00 UTC (63,62 %). Nas fins de semana, o mínimo prodúcese ás 06:00 UTC (38,21 %) e o máximo ás 18:00 UTC (60,13 %), mostrando diferentes patróns horarios de dispoñibilidade.

WITH availability AS (
    SELECT
        EXTRACT(
            HOUR FROM st.last_reported AT TIME ZONE 'UTC'
        )::INTEGER AS hour,
        EXTRACT(
            ISODOW FROM st.last_reported AT TIME ZONE 'UTC'
        )::INTEGER AS day_of_week,
        100.0 * st.num_bikes_available
            / NULLIF(s.capacity, 0) AS pct_available
    FROM sample_status st
    JOIN sample_stations s
        ON st.station_id = s.station_id
)
SELECT
    hour,
    ROUND(
        AVG(pct_available) FILTER (
            WHERE day_of_week BETWEEN 1 AND 5
        ), 2
    ) AS weekdays,
    ROUND(
        AVG(pct_available) FILTER (
            WHERE day_of_week IN (6, 7)
        ), 2
    ) AS weekends
FROM availability
GROUP BY hour
ORDER BY hour;