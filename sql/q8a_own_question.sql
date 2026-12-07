-- Q8a. Own question of member A (individual)
-- Question: Cales son as dez estacións que presentan os períodos consecutivos máis longos sen bicicletas dispoñibles?
-- Use: LAG, SUM OVER, ROW_NUMBER e RANK para identificar períodos consecutivos, calcular a súa duración e clasificar as estacións. Table: station_status.
-- Comment: Agrela I presenta o período observado máis longo sen bicicletas dispoñibles, con 569,83 minutos e 115 capturas consecutivas, seguida de Agrela II (514,82 minutos) e Sardiñeira-Intermodal (419,83 minutos). Estes resultados permiten identificar estacións con problemas prolongados de dispoñibilidade que poderían precisar unha redistribución de bicicletas. A duración calculada é a observada entre capturas, non necesariamente a duración real exacta. Os intervalos superiores a sete minutos considéranse interrupcións e separan os períodos consecutivos.

WITH anteriores AS (
    SELECT
        station_id,
        last_reported,
        num_bikes_available,
        LAG(last_reported) OVER (
            PARTITION BY station_id
            ORDER BY last_reported
        ) AS instante_anterior,
        LAG(num_bikes_available) OVER (
            PARTITION BY station_id
            ORDER BY last_reported
        ) AS bicicletas_anteriores
    FROM station_status
),
inicios AS (
    SELECT
        *,
        CASE
            WHEN num_bikes_available = 0
                AND (
                    instante_anterior IS NULL
                    OR bicicletas_anteriores > 0
                    OR last_reported - instante_anterior
                        > INTERVAL '7 minutes'
                )
            THEN 1
            ELSE 0
        END AS novo_periodo
    FROM anteriores
),
grupos AS (
    SELECT
        *,
        SUM(novo_periodo) OVER (
            PARTITION BY station_id
            ORDER BY last_reported
            ROWS BETWEEN UNBOUNDED PRECEDING
                AND CURRENT ROW
        ) AS grupo
    FROM inicios
),
periodos AS (
    SELECT
        station_id,
        MIN(last_reported) AS inicio,
        MAX(last_reported) AS fin,
        COUNT(*) AS capturas_baleiras,
        MAX(last_reported) - MIN(last_reported)
            AS duracion
    FROM grupos
    WHERE num_bikes_available = 0
    GROUP BY station_id, grupo
    HAVING COUNT(*) >= 2
),
maximos AS (
    SELECT
        *,
        ROW_NUMBER() OVER (
            PARTITION BY station_id
            ORDER BY duracion DESC, inicio
        ) AS rn
    FROM periodos
)
SELECT
    RANK() OVER (
        ORDER BY p.duracion DESC
    ) AS posicion,
    s.name AS estacion,
    p.inicio AT TIME ZONE 'UTC' AS inicio_utc,
    p.fin AT TIME ZONE 'UTC' AS fin_utc,
    p.capturas_baleiras,
    ROUND(
        EXTRACT(EPOCH FROM p.duracion) / 60,
        2
    ) AS duracion_minutos
FROM maximos p
JOIN stations s
    ON p.station_id = s.station_id
WHERE p.rn = 1
ORDER BY posicion, p.station_id
LIMIT 10;