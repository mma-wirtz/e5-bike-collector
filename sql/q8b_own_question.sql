-- Q8b. Own question of member B (individual)
-- Question: Which five stations had the highest total bike turnover (sum of absolute changes in available bikes between consecutive valid snapshots)?
-- Use: LAG (to compare consecutive snapshots per station and ignore gaps longer than 10 minutes) and RANK (to rank stations by total turnover including ties). Table: station_status.
-- Comment: Puerta Real presenta a maior variación absoluta acumulada de bicicletas dispoñibles (265), seguida de Plaza De Pontevedra (239) e Obelisco (236). Esta medida aproxima a actividade observada, pero non representa necesariamente o número real de viaxes, xa que entre dúas capturas poden producirse retiradas e devolucións que se compensen.
WITH diffs AS (
    SELECT
        station_id,
        ABS(
            num_bikes_available
            - LAG(num_bikes_available) OVER (
                PARTITION BY station_id
                ORDER BY last_reported
            )
        ) AS bike_change,
        EXTRACT(EPOCH FROM (
            last_reported
            - LAG(last_reported) OVER (
                PARTITION BY station_id
                ORDER BY last_reported
            )
        )) / 60.0 AS minutes_diff
    FROM station_status
),
station_turnover AS (
    SELECT
        station_id,
        SUM(bike_change) AS total_turnover,
        COUNT(*) AS valid_transitions
    FROM diffs
    WHERE bike_change IS NOT NULL
      AND minutes_diff <= 10
    GROUP BY station_id
),
ranked AS (
    SELECT
        s.name,
        t.total_turnover,
        t.valid_transitions,
        RANK() OVER (ORDER BY t.total_turnover DESC) AS rnk
    FROM station_turnover t
    JOIN stations s ON s.station_id = t.station_id
)
SELECT
    rnk,
    name,
    total_turnover,
    valid_transitions
FROM ranked
WHERE rnk <= 5
ORDER BY rnk, name;