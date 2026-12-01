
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

(Pendente: pasos para iniciar PostgreSQL e o recolector mediante Docker e executar os notebooks.)

## 2. Fonte de datos GBFS

(Pendente: exploración da fonte de datos, táboa de campos, número de estacións e significado do `ttl`, a partir de `notebooks/E5_explore_feed.ipynb`.)

## 3. Deseño das táboas

(Pendente: descrición das táboas definidas en `schema.sql` e xustificación da clave primaria de `station_status`.)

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
