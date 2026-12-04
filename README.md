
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

Unha vez completada a implementación de `collector.py`, poderanse iniciar ambos os servizos mediante:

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

Unha vez completadas as tarefas de análise, os notebooks poderán executarse de principio a fin mediante Restart & Run All.

### 1.7. Deter os servizos

Desde o directorio raíz do proxecto, executar:

```bash
docker compose down
```

Os datos almacenados en PostgreSQL consérvanse no volume persistente `pgdata`.

Non se debe empregar `docker compose down -v` se se desexa conservar o histórico de datos recollidos.

## 2. Fonte de datos GBFS

| Field | File | Meaning | Stored in |
|---|---|---|---|
| `station_id` | both | Unique hexadecimal identifier of the station | `stations`, `station_status` |
| `name` | `station_information` | Public name of the station | `stations` |
| `lat` | `station_information` | Latitude coordinate | `stations` |
| `lon` | `station_information` | Longitude coordinate | `stations` |
| `capacity` | `station_information` | Total number of docks at the station | `stations` |
| `address` | `station_information` | Street address of the station | Not stored |
| `post_code` | `station_information` | Postal code (can be null) | Not stored |
| `rental_methods` | `station_information` | Accepted payment/unlock methods | Not stored |
| `rental_uris` | `station_information` | Deep links for mobile apps | Not stored |
| `last_reported` | `station_status` | Unix timestamp when the station status was reported | `station_status` |
| `num_bikes_available` | `station_status` | Number of functional bikes available for rent | `station_status` |
| `num_docks_available` | `station_status` | Number of free functional docks available for return | `station_status` |
| `is_renting` | `station_status` | Whether the station is currently renting bikes (`1`/`0`) | `station_status` |
| `is_returning` | `station_status` | Whether the station is currently accepting bike returns (`1`/`0`) | `station_status` |
| `is_installed` | `station_status` | Whether the station is physically installed on the street | Not stored |
| `vehicle_types_available` | `station_status` | Breakdown of available bikes by vehicle type | Not stored |

- **Number of stations:** 79
- **`ttl`:** `0` seconds in all feed files (the feed updates every 60 seconds, and the collector uses `max(EVERY_SECONDS, ttl)` = 300s).
- **Anything surprising:**
  - All files return `ttl: 0`, yet `station_status` updates every 60 seconds simultaneously across all 79 stations (every station shares the exact same `last_reported` timestamp).
  - In 25 out of 79 stations, `num_bikes_available + num_docks_available` is less than `capacity`, indicating disabled bikes or blocked docks not exposed in the summary counts.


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

A clave primaria composta permite manter o histórico e evitar capturas duplicadas. O recolector poderá empregar `ON CONFLICT DO NOTHING` para ignorar os rexistros repetidos.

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

(Pendente: funcionamento do recolector en Docker, recuperación ante erros ou reinicios, persistencia dos datos e localización do log.)

## 5. Comprobación de 24 horas

(Pendente: consulta que contabiliza as capturas por hora, táboa de resultados e explicación das posibles interrupcións na recollida de datos.)

As últimas 50 liñas do log gardaranse en `logs/collector_sample.log`.

## 6. Análise dos datos

(Pendente: interpretación dos resultados de cada consulta analítica.)

As consultas estarán dispoñibles no directorio `sql/` e os seus resultados no notebook `notebooks/E5_analysis.ipynb`.

## 7. Uso de IA

(Pendente: ferramentas de intelixencia artificial empregadas, finalidade do seu uso e comprobación dos resultados.)

## 8. Evidencias

| Criterio | Onde se pode comprobar |
|---|---|
| Exploración da fonte de datos | Apartado 2 · [E5_explore_feed.ipynb](notebooks/E5_explore_feed.ipynb) |
| Deseño das táboas e claves primarias | [schema.sql](schema.sql) · Apartado 3 |
| Funcionamento do recolector | [collector.py](collector.py) · [collector_sample.log](logs/collector_sample.log) |
| Docker | Apartado 4 |
| Recollida de datos durante 24 horas | Apartado 5 |
| Carga idempotente dos datos | [E5_analysis.ipynb](notebooks/E5_analysis.ipynb) · Apartado 1 |
| Consultas SQL: preguntas 1–8 | [sql/](sql/) · [E5_analysis.ipynb](notebooks/E5_analysis.ipynb) · Apartado 2 |
| Colaboración | [Taboleiro do proxecto](https://github.com/users/mma-wirtz/projects/1/views/1) · [Pull requests integradas](https://github.com/mma-wirtz/e5-bike-collector/pulls?q=is%3Apr+is%3Amerged) |
