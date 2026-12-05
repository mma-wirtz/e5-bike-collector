-- Q6. Gaps
-- Question: The periods when the collector stored nothing for more than ten minutes, with start, end and duration.
-- Use: LAG. Table: sample_status.
-- Comment: There is a single collection outage longer than 10 minutes during the sample week, occurring on 9 April from 12:55:00 UTC to 15:00:00 UTC and lasting 2 hours and 5 minutes.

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