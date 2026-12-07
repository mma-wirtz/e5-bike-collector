-- Q6. Gaps
-- Question: The periods when the collector stored nothing for more than ten minutes, with start, end and duration.
-- Use: LAG. Table: sample_status.
-- Comment: Hai unha única interrupción na recollida de máis de 10 minutos durante a semana de mostra, que ocorre o 9 de abril desde as 12:55:00 UTC ata as 15:00:00 UTC e dura 2 horas e 5 minutos.

WITH capture_times AS (
    SELECT DISTINCT last_reported
    FROM sample_status
),
diffs AS (
    SELECT
        LAG(last_reported) OVER (ORDER BY last_reported) AS gap_start,
        last_reported AS gap_end,
        last_reported - LAG(last_reported) OVER (ORDER BY last_reported) AS duration
    FROM capture_times
)
SELECT
    gap_start,
    gap_end,
    duration
FROM diffs
WHERE duration > INTERVAL '10 minutes'
ORDER BY gap_start;