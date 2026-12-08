# E5 · Bike collector

Proxecto colaborativo de Sistemas de Big Data (UD2) para a recollida, almacenamento e análise de datos do sistema de bicicletas públicas BiciCoruña.

O obxectivo é construír un recolector automático de datos mediante Python, PostgreSQL e Docker, así como realizar consultas analíticas empregando SQL, CTE e funcións de xanela.

## Integrantes

- **Persoa A:** Marta Mariño ([mma-wirtz](https://github.com/mma-wirtz)).
- **Persoa B:** Aroa Torres ([aroat-iabd](https://github.com/aroat-iabd)).

## Seguimento do proxecto

- [Taboleiro do proxecto](https://github.com/users/mma-wirtz/projects/1/views/1)
- [Issues](https://github.com/mma-wirtz/e5-bike-collector/issues)
- [Pull requests integradas](https://github.com/mma-wirtz/e5-bike-collector/pulls?q=is%3Apr+is%3Amerged)


## 1. Instrucións de execución

### 1.1. Requisitos previos

Para executar o proxecto é necesario dispoñer das seguintes ferramentas:

- Git.
- Python 3.
- Docker e Docker Compose.
- Jupyter Notebook.

### 1.2. Preparación do contorno

Clonar o repositorio:

```bash
git clone https://github.com/mma-wirtz/e5-bike-collector.git
cd e5-bike-collector
```

Crear e activar un contorno virtual de Python:

```bash
python3 -m venv .venv
source .venv/bin/activate
```

Instalar as dependencias do proxecto:

```bash
pip install -r requirements.txt
```

### 1.3. Preparación dos datos de mostra

Os ficheiros CSV proporcionados polo profesor non están incluídos no repositorio, xa que o directorio `data/` está excluído mediante `.gitignore`.

É necesario crear este directorio e incorporar os seguintes ficheiros de `E5_starter.zip`:

- `data/stations_sample.csv`
- `data/station_status_sample.csv`

### 1.4. Inicio de PostgreSQL

Iniciar o servizo da base de datos:

```bash
docker compose up -d db
```

Comprobar que PostgreSQL acepta conexións:

```bash
docker compose exec db pg_isready -U bikes -d bikes
```

Crear as táboas definidas en `schema.sql`:

```bash
docker compose exec -T db psql -U bikes -d bikes -v ON_ERROR_STOP=1 < schema.sql
```

A configuración da base de datos é a seguinte:

| Parámetro | Valor |
|---|---|
| Sistema xestor | PostgreSQL 16 |
| Servidor local | localhost |
| Porto | 5432 |
| Base de datos | bikes |
| Usuario | bikes |
| Contrasinal de desenvolvemento | bikes |

### 1.5. Execución do recolector

Para iniciar ambos os servizos, executar:

```bash
docker compose up -d --build
```

Comprobar o estado dos servizos:

```bash
docker compose ps
```

Consultar os rexistros do recolector:

```bash
docker compose logs -f collector
```

O recolector consultará a fonte GBFS cada 300 segundos por defecto, respectando o TTL da API.

### 1.6. Execución dos notebooks

Co contorno virtual activado, iniciar Jupyter desde o directorio dos notebooks:

```bash
cd notebooks
jupyter notebook
```

O proxecto dispón de dous notebooks:

- `E5_explore_feed.ipynb`: exploración da fonte de datos GBFS.
- `E5_analysis.ipynb`: carga dos datos de mostra e execución das consultas SQL.

Para executar o notebook de análise é necesario que PostgreSQL estea en funcionamento e que os ficheiros CSV estean dispoñibles no directorio `data/`.

O notebook de análise pode executarse de principio a fin mediante Restart & Run All. As preguntas Q8a e Q8b precisan, ademais, datos reais nas táboas `stations` e `station_status`, obtidos mediante o recolector. Os resultados da recollida do proxecto quedan gardados nas saídas do notebook; os datos brutos non se publican no repositorio.

### 1.7. Deter os servizos

Desde o directorio raíz do proxecto, executar:

```bash
docker compose down
```

Os datos almacenados en PostgreSQL consérvanse no volume persistente `pgdata`.

Non se debe empregar `docker compose down -v` se se desexa conservar o histórico de datos recollidos.

## 2. Fonte de datos GBFS

A exploración da fonte de datos está documentada no notebook [E5_explore_feed.ipynb](notebooks/E5_explore_feed.ipynb). As URL de `station_information` e `station_status` descóbrense a partir do índice `gbfs.json`, sen fixar manualmente as URL de cada ficheiro.

| Campo | Ficheiro | Significado | Almacenado en |
|---|---|---|---|
| `station_id` | Ambos | Identificador hexadecimal único da estación | `stations`, `station_status` |
| `name` | `station_information` | Nome público da estación | `stations` |
| `lat` | `station_information` | Coordenada de latitude | `stations` |
| `lon` | `station_information` | Coordenada de lonxitude | `stations` |
| `capacity` | `station_information` | Número total de ancoraxes da estación | `stations` |
| `address` | `station_information` | Enderezo da estación | Non almacenado |
| `post_code` | `station_information` | Código postal (pode ser nulo) | Non almacenado |
| `rental_methods` | `station_information` | Métodos de pagamento ou desbloqueo aceptados | Non almacenado |
| `rental_uris` | `station_information` | Ligazóns directas ás aplicacións móbiles | Non almacenado |
| `last_reported` | `station_status` | Marca temporal Unix do estado comunicado pola estación | `station_status` |
| `num_bikes_available` | `station_status` | Número de bicicletas operativas dispoñibles para alugar | `station_status` |
| `num_docks_available` | `station_status` | Número de ancoraxes operativas libres para devolucións | `station_status` |
| `is_renting` | `station_status` | Indica se a estación permite o alugueiro (`1`/`0`) | `station_status` |
| `is_returning` | `station_status` | Indica se a estación admite devolucións (`1`/`0`) | `station_status` |
| `is_installed` | `station_status` | Indica se a estación está instalada fisicamente | Non almacenado |
| `vehicle_types_available` | `station_status` | Desagregación das bicicletas dispoñibles por tipo de vehículo | Non almacenado |

- **Número de estacións:** 79.
- **`ttl`:** 0 segundos nos ficheiros explorados. Observouse unha actualización aproximadamente cada 60 segundos. O recolector emprega `max(EVERY_SECONDS, ttl)`, que coa configuración actual equivale a 300 segundos.
- **Observacións:** durante a exploración, as 79 estacións compartían a mesma marca temporal `last_reported`. Na recollida prolongada observáronse tamén marcas temporais non coincidentes (apartado 5).
- En 25 das 79 estacións observouse que `num_bikes_available + num_docks_available` era inferior a `capacity`. Isto podería deberse a bicicletas ou ancoraxes non operativas, aínda que non se pode determinar a causa exacta só con estes campos.

## 3. Deseño das táboas

A estrutura da base de datos está definida no ficheiro [schema.sql](schema.sql), empregando PostgreSQL 16.

### 3.1. Táboa stations

Almacena a información de cada estación do sistema BiciCoruña.

| Campo | Tipo de dato | Restricións |
|---|---|---|
| `station_id` | TEXT | Clave primaria |
| `name` | TEXT | NOT NULL |
| `lat` | DOUBLE PRECISION | NOT NULL |
| `lon` | DOUBLE PRECISION | NOT NULL |
| `capacity` | INTEGER | NOT NULL, CHECK (capacity >= 0) |

Utilízase TEXT para o identificador da estación porque, durante a exploración da fonte GBFS, comprobouse que os identificadores reais son cadeas hexadecimais.

### 3.2. Táboa station_status

Almacena o histórico do estado de cada estación ao longo do tempo.

| Campo | Tipo de dato | Restricións |
|---|---|---|
| `station_id` | TEXT | Clave primaria composta e clave foránea |
| `last_reported` | TIMESTAMPTZ | Clave primaria composta |
| `num_bikes_available` | INTEGER | NOT NULL, CHECK (valor >= 0) |
| `num_docks_available` | INTEGER | NOT NULL, CHECK (valor >= 0) |
| `is_renting` | BOOLEAN | NOT NULL |
| `is_returning` | BOOLEAN | NOT NULL |

O campo `last_reported` almacénase como TIMESTAMPTZ para representar correctamente os instantes temporais independentemente da zona horaria.

### 3.3. Xustificación da clave primaria

A táboa `station_status` emprega unha clave primaria composta:

```sql
PRIMARY KEY (station_id, last_reported)
```

Esta combinación permite identificar de maneira única cada captura do estado dunha estación.

Se empregásemos unicamente `station_id`, non poderiamos almacenar diferentes estados dunha mesma estación ao longo do tempo. Se empregásemos unicamente `last_reported`, non poderiamos almacenar os estados de varias estacións no mesmo instante.

A clave primaria composta permite manter o histórico e evitar capturas duplicadas. O recolector emprega `ON CONFLICT DO NOTHING` para ignorar os rexistros repetidos.

Ademais, establécese unha relación un a moitos (1:N) entre `stations` e `station_status` mediante unha clave foránea, garantindo que cada estado pertence a unha estación existente.

### 3.4. Integridade dos datos

Engadíronse restricións `NOT NULL` nos campos obrigatorios e restricións `CHECK` para impedir valores negativos nas capacidades e nas cantidades de bicicletas e ancoraxes dispoñibles.

Non se esixe que a suma de bicicletas dispoñibles e ancoraxes libres coincida coa capacidade total, xa que durante a exploración da fonte GBFS observáronse estacións nas que esta condición non se cumpre.

### 3.5. Probas de funcionamento

Iniciouse unicamente o servizo de PostgreSQL:

```bash
docker compose up -d db
```

Executouse o esquema dúas veces mediante:

```bash
docker compose exec -T db psql -U bikes -d bikes -v ON_ERROR_STOP=1 < schema.sql
```

A primeira execución creou as dúas táboas. Na segunda execución, PostgreSQL indicou que as táboas xa existían e omitiu a súa creación, confirmando a idempotencia do esquema.

Posteriormente realizáronse as seguintes probas con datos ficticios:

| Proba | Resultado obtido |
|---|---|
| Primeira execución do esquema | Creación correcta das dúas táboas |
| Segunda execución do esquema | Sen erros, táboas existentes conservadas |
| Inserción de dous estados dunha estación | 2 rexistros almacenados |
| Inserción dunha captura duplicada | INSERT 0 0, mantéñense os 2 rexistros |
| Inserción do estado dunha estación inexistente | Rexeitada pola clave foránea |
| Inserción dunha cantidade negativa de bicicletas | Rexeitada pola restrición CHECK |
| Comprobación da zona horaria | Conversión correcta do instante a UTC |
| Limpeza dos datos de proba | 0 rexistros en ambas as táboas |

Todas as probas realizáronse dentro dunha transacción, empregando `SAVEPOINT` para recuperar a transacción tras os erros provocados intencionadamente e `ROLLBACK` para eliminar os datos ficticios.

Deste xeito, as táboas quedan preparadas para a recollida de datos reais de BiciCoruña.

## 4. Docker

### 4.1. Configuración dos servizos

O proxecto emprega Docker Compose para executar dous servizos independentes:

| Servizo | Imaxe | Función |
|---|---|---|
| `db` | `postgres:16` | Almacenamento dos datos das estacións e do seu histórico |
| `collector` | Python 3.12-slim | Recollida periódica dos datos da fonte GBFS |

O recolector comunícase con PostgreSQL mediante a rede interna de Docker Compose, utilizando o nome do servizo `db` como servidor da base de datos.

A configuración do recolector realízase mediante as variables de contorno `GBFS_URL`, `DATABASE_URL` e `EVERY_SECONDS`, establecendo un intervalo de recollida de 300 segundos.

### 4.2. Execución e supervisión

Para construír a imaxe do recolector e iniciar ambos os servizos:

```bash
docker compose up -d --build
```

Para comprobar o estado dos contedores:

```bash
docker compose ps
```

Para consultar a actividade do recolector:

```bash
docker compose logs -f collector
```

### 4.3. Tolerancia a erros e recuperación

Ambos os servizos dispoñen da política de reinicio `unless-stopped`, que permite reinicialos automaticamente ante unha parada inesperada, sempre que non fosen detidos manualmente.

O recolector agarda a que PostgreSQL estea dispoñible antes de comezar a recollida. Ante erros de conexión coa API ou coa base de datos, rexistra a incidencia no log e continúa realizando novos intentos.

Durante as probas co servidor GBFS simulado comprobouse a recuperación do recolector tras unha interrupción do servizo.

Durante a recollida de datos reais tamén se produciron dous erros de conexión coa API, tras os cales o recolector continuou funcionando sen intervención manual.

### 4.4. Persistencia dos datos

PostgreSQL utiliza o volume persistente `pgdata`, que permite conservar os datos independentemente do ciclo de vida dos contedores.

Tras finalizar a recollida, detivéronse ambos os servizos mediante:

```bash
docker compose stop
```

Posteriormente apagouse completamente o ordenador e volveuse iniciar unicamente PostgreSQL:

```bash
docker compose up -d db
```

Comprobouse que os 22.831 rexistros das 79 estacións seguían almacenados correctamente, confirmando a persistencia dos datos.

Non se debe executar `docker compose down -v`, xa que eliminaría o volume e os datos almacenados.

### 4.5. Rexistro de actividade

O recolector almacena a súa actividade no ficheiro `logs/collector.log` mediante un volume vinculado ao sistema de ficheiros local.

Cada rolda rexistra o número de estados recibidos, os rexistros inseridos e os erros producidos.

Como evidencia do funcionamento, inclúense as últimas 50 liñas do log no ficheiro [collector_sample.log](logs/collector_sample.log).

## 5. Comprobación de 24 horas

### 5.1. Período de recollida

Realizouse unha recollida continua de datos reais de BiciCoruña mediante Docker Compose durante máis de 24 horas.

| Indicador | Resultado |
|---|---|
| Inicio do recolector (UTC) | 05/12/2026 ás 23:33:57 |
| Última rolda (UTC) | 06/12/2026 ás 23:40:40 |
| Tempo de funcionamento | 24 horas, 6 minutos e 43 segundos |
| Intervalo configurado | 300 segundos |
| Estacións monitorizadas | 79 |
| Roldas executadas | 290 |
| Roldas completadas sen erros | 288 |
| Roldas con erros | 2 |
| Porcentaxe de éxito | 99,31 % |
| Rexistros da recollida continua | 22.752 |
| Rexistros da proba inicial | 79 |
| Rexistros totais almacenados | 22.831 |

Antes da recollida continua realizouse unha proba inicial na tarde do 5 de decembro, na que se almacenaron 79 rexistros adicionais.

### 5.2. Consulta de capturas por hora

Para comprobar a distribución temporal dos datos almacenados empregouse a seguinte consulta SQL:

```sql
SELECT
    DATE_TRUNC('hour', last_reported AT TIME ZONE 'UTC') AS hora_utc,
    COUNT(*) AS rexistros,
    COUNT(DISTINCT last_reported) AS capturas
FROM station_status
GROUP BY 1
ORDER BY 1;
```

A consulta agrupa os rexistros por hora segundo a marca temporal proporcionada pola fonte GBFS.

Nunha hora completa espéranse aproximadamente 12 roldas de recollida, equivalentes a 948 rexistros para as 79 estacións monitorizadas.

### 5.3. Resultados da recollida

Todas as horas da seguinte táboa están expresadas en UTC.

| Data | Hora | Rexistros | Marcas temporais distintas |
|---|---:|---:|---:|
| 05/12/2026 | 14:00 | 79 | 1 |
| 05/12/2026 | 23:00 | 474 | 6 |
| 06/12/2026 | 00:00 | 948 | 12 |
| 06/12/2026 | 01:00 | 948 | 12 |
| 06/12/2026 | 02:00 | 948 | 12 |
| 06/12/2026 | 03:00 | 948 | 12 |
| 06/12/2026 | 04:00 | 948 | 12 |
| 06/12/2026 | 05:00 | 948 | 12 |
| 06/12/2026 | 06:00 | 948 | 12 |
| 06/12/2026 | 07:00 | 948 | 12 |
| 06/12/2026 | 08:00 | 948 | 13 |
| 06/12/2026 | 09:00 | 869 | 11 |
| 06/12/2026 | 10:00 | 869 | 11 |
| 06/12/2026 | 11:00 | 948 | 12 |
| 06/12/2026 | 12:00 | 948 | 12 |
| 06/12/2026 | 13:00 | 948 | 12 |
| 06/12/2026 | 14:00 | 948 | 12 |
| 06/12/2026 | 15:00 | 948 | 12 |
| 06/12/2026 | 16:00 | 948 | 12 |
| 06/12/2026 | 17:00 | 948 | 12 |
| 06/12/2026 | 18:00 | 948 | 12 |
| 06/12/2026 | 19:00 | 948 | 12 |
| 06/12/2026 | 20:00 | 948 | 12 |
| 06/12/2026 | 21:00 | 869 | 11 |
| 06/12/2026 | 22:00 | 948 | 12 |
| 06/12/2026 | 23:00 | 711 | 9 |
| **Total** | | **22.831** | **290** |

O número de marcas temporais distintas non equivale necesariamente ao número de roldas executadas, xa que `last_reported` representa o instante comunicado pola fonte GBFS e non o instante no que o recolector realiza a petición.

### 5.4. Análise das interrupcións

Durante a recollida continua detectáronse dúas incidencias de conexión coa API:

| Data e hora (UTC) | Incidencia |
|---|---|
| 06/12/2026 ás 09:34:43 | Timeout na petición a `station_information.json`. |
| 06/12/2026 ás 10:35:00 | Timeout na petición a `station_status.json`. |

En ambos os casos, o recolector rexistrou o erro e continuou funcionando automaticamente nas seguintes roldas, sen necesidade de intervención manual.

As diferenzas observadas na distribución dos rexistros por hora explícanse do seguinte xeito:

- A captura das 14:00 do 5 de decembro corresponde á proba inicial.
- As horas inicial e final da recollida continua presentan menos rexistros por tratarse de horas incompletas.
- Ás 08:00 aparecen 13 marcas temporais distintas, aínda que o recolector realizou 12 roldas e almacenou os 948 rexistros esperados.
- Durante as horas das 09:00 e das 10:00 producíronse os dous erros de conexión indicados anteriormente.
- Ás 10:00 executáronse 11 roldas en lugar das 12 habituais. A duración das peticións e dos intentos de conexión pode desprazar progresivamente os instantes de execución.
- Ás 21:00, o log confirma que se realizaron 12 roldas correctas, con 79 insercións en cada unha. Polo tanto, os 869 rexistros agrupados nesa hora non corresponden a unha rolda fallida, senón a unha diferenza na distribución temporal dos datos segundo `last_reported`. O log non permite identificar a correspondencia exacta entre cada rolda e cada marca temporal da API.

### 5.5. Conclusións

A proba confirma que o recolector é capaz de funcionar durante máis de 24 horas, almacenar datos periodicamente e recuperarse ante erros de conexión sen deter o servizo.

Das 290 roldas executadas durante a recollida continua, 288 finalizaron correctamente, cunha taxa de éxito do 99,31 %.

Finalmente, comprobouse que os 22.831 rexistros almacenados permanecían dispoñibles tras deter os contedores, apagar o ordenador e iniciar novamente PostgreSQL.

As últimas 50 liñas do log están dispoñibles en [logs/collector_sample.log](logs/collector_sample.log).

## 6. Análise dos datos

Os resultados completos e as consultas están dispoñibles no directorio [sql/](sql/) e no notebook [E5_analysis.ipynb](notebooks/E5_analysis.ipynb).

### 6.1. Carga idempotente dos datos de mostra

Para preparar os datos da semana de proba (do 6 ao 12 de abril de 2026) empregouse unha táboa intermedia sen restricións (`staging_status`) e volcáronse os rexistros á táboa final `sample_status` mediante `INSERT ... ON CONFLICT (station_id, last_reported) DO NOTHING`. Deste xeito, filtráronse os 40 rexistros duplicados do CSV (almacenando 49.740 filas únicas de 25 estacións) e garantiuse que unha segunda execución insira 0 filas.

### 6.2. Resultados das consultas analíticas

- **Q1. Último estado (`q1_latest_status.sql`):** Mediante `ROW_NUMBER()` seleccionouse a captura máis recente de cada estación. As 25 estacións teñen a súa última captura o 12 de abril ás 23:55 UTC. Obelisco, Ciudad Vieja, Oza e Os Mallos presentan unha ocupación do 100 %, mentres que cinco estacións están completamente baleiras.
- **Q2. Estacións baleiras con maior frecuencia (`q2_often_empty.sql`):** A Falperra presenta a maior porcentaxe de capturas sen bicicletas (331 de 1.992; 16,62 %), seguida de Palexco (16,57 %), Cuatro Camiños (16,52 %), Agra do Orzán (15,86 %) e Eirís (15,76 %). `RANK()` asigna a mesma posición aos empates e salta as seguintes posicións; por iso poden aparecer máis de cinco estacións se hai un empate na quinta posición.
- **Q3. Maior descenso en 5 minutos (`q3_biggest_drop.sql`):** Con `LAG()` comparáronse capturas da mesma estación separadas exactamente por cinco minutos. Os maiores descensos foron de catro bicicletas, en Elviña e Paseo das Pontes. Os outros tres descensos do resultado foron de tres bicicletas. O filtro temporal evita comparar capturas separadas por interrupcións.
- **Q4. Perfil horario diario (`q4_daily_profile.sql`):** A dispoñibilidade media nos días laborables alcanza o mínimo ás 09:00 UTC (36,39 %) e o máximo ás 19:00 UTC (63,62 %). Nas fins de semana, o mínimo aparece ás 06:00 UTC (38,21 %) e o máximo ás 18:00 UTC (60,13 %). A consulta utiliza `EXTRACT` para distinguir as horas e os días da semana.
- **Q5. Media móbil por filas e por tempo (`q5_moving_average.sql`):** Comparando `ROWS BETWEEN 11 PRECEDING` fronte a `RANGE BETWEEN INTERVAL '1 hour' PRECEDING` na estación 1 arredor das 14:00 do 9 de abril, obsérvase o efecto dun oco na recollida: `ROWS` fai sempre a media das últimas 12 filas físicas (arrastrando datos de máis dunha hora atrás), mentres que `RANGE` calcula estritamente a media das capturas dentro da ventá real de 60 minutos.
- **Q6. Interrupcións na recollida (`q6_gaps.sql`):** Mediante `LAG` detectouse unha única interrupción superior a 10 minutos na semana de mostra, ocorrida o 9 de abril entre as 12:55:00 UTC e as 15:00:00 UTC (2 horas e 5 minutos).
- **Q7. Veces que cada estación quedou baleira (`q7_emptied.sql`):** Contando con `LAG` unicamente as transicións de `> 0` a `0` bicicletas e ordenando con `RANK`, Agra do Orzán lidera con 72 baleirados, seguida de Riazor (66) e Elviña (64).
- **Q8a. Pregunta propia da Persoa A (`q8a_own_question.sql`):** Mediante `LAG()`, `SUM() OVER`, `ROW_NUMBER()` e `RANK()` identificáronse e clasificáronse os períodos consecutivos observados sen bicicletas. Agrela I ocupa o primeiro posto con 569,83 minutos e 115 capturas consecutivas, seguida de Agrela II (514,82 minutos) e Sardiñeira-Intermodal (419,83 minutos). Os intervalos superiores a sete minutos separan os períodos. A duración calculada é a observada entre a primeira e a última captura baleira, non a duración real exacta da indispoñibilidade.
- **Q8b. Pregunta propia da Persoa B (`q8b_own_question.sql`):** Analizando os datos reais recollidos en `station_status` mediante `LAG` (ignorando ocos > 10 minutos) e `RANK`, as estacións con maior variación absoluta acumulada de bicicletas dispoñibles son Puerta Real (265), Plaza De Pontevedra (239) e Obelisco (236). Esta medida aproxima a actividade observada, pero non representa necesariamente o número de viaxes ou movementos reais: entre dúas capturas poden producirse retiradas e devolucións que se compensen.

### 6.3. Alcance dos datos e limitacións

As preguntas Q1–Q7 empregan os datos de mostra proporcionados polo profesor. As preguntas Q8a e Q8b empregan a mesma recollida real de BiciCoruña realizada pola Persoa A entre o 5 e o 6 de decembro de 2026, incluída a captura da proba inicial. Para a consulta Q8b compartiuse unha copia dos datos de maneira privada coa Persoa B. Cada integrante elaborou e interpretou a súa propia consulta; non se trata de dúas recollidas independentes. Os datos brutos e os volcados SQL non se inclúen na entrega.

Os resultados describen o período observado e non permiten xeneralizar o comportamento das estacións a outras semanas. As capturas periódicas tampouco permiten reconstruír todos os movementos individuais das bicicletas.

## 7. Uso de IA

- **Persoa B (Aroa Torres):** Empregouse **Gemini** como apoio durante o desenvolvemento para:
  - Revisar e depurar consultas SQL con funcións de xanela (`LAG`, `RANK`, `AVG ... OVER` con `ROWS` e `RANGE`) e CTEs, así como a carga idempotente mediante táboa `staging` e `ON CONFLICT DO NOTHING`.
  - Resolver incidencias co contorno de Docker Compose, PostgreSQL e a importación de volcados SQL desde PowerShell.

- **Persoa A (Marta Mariño):** Empregouse **ChatGPT** como ferramenta de apoio para:
  - Comprender os requisitos, organizar as issues e revisar as pull requests.
  - Deseñar e revisar o esquema de PostgreSQL, a inicialización do recolector en Python e as consultas SQL con CTE e funcións de xanela.
  - Resolver incidencias con Docker Compose, Git e PostgreSQL, analizar os logs e preparar a documentación en galego.

As ferramentas de IA empregáronse como apoio á comprensión, ao desenvolvemento, á depuración e á documentación. As integrantes executaron as consultas e as probas, comprobaron os resultados en PostgreSQL e nos notebooks e revisaron o código antes da súa integración. Non se consideraron válidas as propostas da IA sen comprobación. As limitacións das consultas e as interrupcións da recollida documentáronse nos apartados 5 e 6.

## 8. Evidencias

| Criterio | Onde se pode comprobar |
|---|---|
| Exploración da fonte de datos | Apartado 2 · [E5_explore_feed.ipynb](notebooks/E5_explore_feed.ipynb) |
| Deseño das táboas e claves primarias | [schema.sql](schema.sql) · Apartado 3 |
| Funcionamento do recolector | [collector.py](collector.py) · [collector_sample.log](logs/collector_sample.log) |
| Docker | Apartado 4 · [docker-compose.yml](docker-compose.yml) · [Dockerfile](Dockerfile) |
| Recollida de datos durante 24 horas | Apartado 5 · [collector_sample.log](logs/collector_sample.log) · [PR #21](https://github.com/mma-wirtz/e5-bike-collector/pull/21) |
| Carga idempotente dos datos | [E5_analysis.ipynb](notebooks/E5_analysis.ipynb) · Sección 1 do notebook |
| Consultas SQL: preguntas 1–7 | [sql/](sql/) · [E5_analysis.ipynb](notebooks/E5_analysis.ipynb), sección 2 · Apartado 6.2 |
| Preguntas individuais | [Q8a](sql/q8a_own_question.sql) · [Q8b](sql/q8b_own_question.sql) · Apartados 6.2 e 6.3 |
| Colaboración | [Taboleiro do proxecto](https://github.com/users/mma-wirtz/projects/1/views/1) · [Pull requests integradas](https://github.com/mma-wirtz/e5-bike-collector/pulls?q=is%3Apr+is%3Amerged) |