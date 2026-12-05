
import os
import time
import logging
from pathlib import Path

import requests
from sqlalchemy import create_engine, text
from sqlalchemy.exc import SQLAlchemyError

from datetime import datetime, timezone


BASE_DIR = Path(__file__).resolve().parent
logger = logging.getLogger("collector")

HEADERS = {
    "User-Agent": "sbd-e5-bike-collector-mma-wirtz-aroat-iabd"
}

TIMEOUT = 10
RETRY_SECONDS = 5


def configurar_logs():
    """Configura o rexistro de actividade do recolector."""
    log_dir = BASE_DIR / "logs"
    log_dir.mkdir(exist_ok=True)

    logging.basicConfig(
        level=logging.INFO,
        format="%(asctime)s | %(levelname)s | %(message)s",
        handlers=[
            logging.FileHandler(
                log_dir / "collector.log",
                encoding="utf-8"
            ),
            logging.StreamHandler()
        ]
    )


def ler_configuracion():
    """Le a configuración das variables de contorno."""
    gbfs_url = os.environ["GBFS_URL"]
    database_url = os.environ["DATABASE_URL"]
    every_seconds = int(os.getenv("EVERY_SECONDS", "300"))

    if every_seconds <= 0:
        raise ValueError("EVERY_SECONDS debe ser maior que cero")

    return gbfs_url, database_url, every_seconds


def conectar_bd(database_url):
    """Agarda ata que PostgreSQL estea dispoñible."""
    engine = create_engine(
        database_url,
        pool_pre_ping=True,
        connect_args={"connect_timeout": 5}
    )

    while True:
        try:
            with engine.connect() as conn:
                conn.execute(text("SELECT 1"))

            logger.info("Conexión con PostgreSQL establecida")
            return engine

        except SQLAlchemyError as erro:
            logger.warning(
                "PostgreSQL non dispoñible: %s. Novo intento en %s segundos",
                erro,
                RETRY_SECONDS
            )
            time.sleep(RETRY_SECONDS)


def crear_taboas(engine):
    """Executa o esquema SQL de forma idempotente."""
    schema = (BASE_DIR / "schema.sql").read_text(
        encoding="utf-8"
    )

    with engine.begin() as conn:
        conn.exec_driver_sql(schema)

    logger.info("Táboas da base de datos preparadas")


def obter_json(url):
    """Realiza unha petición HTTP e devolve o JSON."""
    resposta = requests.get(
        url,
        headers=HEADERS,
        timeout=TIMEOUT
    )

    resposta.raise_for_status()
    return resposta.json()


def descubrir_feeds(gbfs_url):
    """Descobre automaticamente as URL da fonte GBFS."""
    indice = obter_json(gbfs_url)

    lingua = next(iter(indice["data"]))
    lista_feeds = indice["data"][lingua]["feeds"]

    feeds = {
        feed["name"]: feed["url"]
        for feed in lista_feeds
    }

    for nome in ("station_information", "station_status"):
        if nome not in feeds:
            raise ValueError(f"Feed obrigatorio non atopado: {nome}")

    logger.info(
        "Feeds descubertos correctamente. TTL do índice: %s segundos",
        indice.get("ttl", 0)
    )

    return feeds


def actualizar_estacions(engine, url):
    """Insire ou actualiza a información das estacións."""
    datos = obter_json(url)
    estacions = datos["data"]["stations"]

    consulta = text("""
        INSERT INTO stations (
            station_id, name, lat, lon, capacity
        )
        VALUES (
            :station_id, :name, :lat, :lon, :capacity
        )
        ON CONFLICT (station_id)
        DO UPDATE SET
            name = EXCLUDED.name,
            lat = EXCLUDED.lat,
            lon = EXCLUDED.lon,
            capacity = EXCLUDED.capacity;
    """)

    rexistros = [
        {
            "station_id": str(estacion["station_id"]),
            "name": estacion["name"],
            "lat": estacion["lat"],
            "lon": estacion["lon"],
            "capacity": estacion["capacity"]
        }
        for estacion in estacions
    ]

    if rexistros:
        with engine.begin() as conn:
            conn.execute(consulta, rexistros)

    logger.info(
        "Estacións recibidas: %s | Procesadas: %s",
        len(estacions),
        len(rexistros)
    )

    return len(rexistros)


def inicializar():
    """Realiza a inicialización do recolector."""
    configurar_logs()

    gbfs_url, database_url, every_seconds = ler_configuracion()

    logger.info("Iniciando o recolector")
    logger.info("Intervalo configurado: %s segundos", every_seconds)

    engine = conectar_bd(database_url)

    while True:
        try:
            crear_taboas(engine)

            feeds = descubrir_feeds(gbfs_url)

            actualizar_estacions(
                engine,
                feeds["station_information"]
            )

            logger.info("Inicialización completada correctamente")

            return engine, feeds, every_seconds

        except (
            requests.RequestException,
            SQLAlchemyError,
            ValueError,
            KeyError,
            TypeError,
            StopIteration,
            OSError
        ) as erro:
            logger.error(
                "Erro na inicialización: %s. Novo intento en %s segundos",
                erro,
                RETRY_SECONDS
            )
            time.sleep(RETRY_SECONDS)


def recoller_estado(engine, url):
    """Descarga station_status, insire sen duplicados e devolve (recibidas, inseridas, ttl)."""
    datos = obter_json(url)
    ttl = datos.get("ttl", 0) or 0
    estacions = datos["data"]["stations"]

    consulta = text("""
        INSERT INTO station_status (
            station_id, last_reported, num_bikes_available,
            num_docks_available, is_renting, is_returning
        )
        VALUES (
            :station_id, to_timestamp(:last_reported), :num_bikes_available,
            :num_docks_available, :is_renting, :is_returning
        )
        ON CONFLICT (station_id, last_reported) DO NOTHING;
    """)

    rexistros = [
        {
            "station_id": str(est["station_id"]),
            "last_reported": est["last_reported"],
            "num_bikes_available": est["num_bikes_available"],
            "num_docks_available": est["num_docks_available"],
            "is_renting": bool(est["is_renting"]),
            "is_returning": bool(est["is_returning"]),
        }
        for est in estacions
    ]

    inseridas = 0
    if rexistros:
        with engine.begin() as conn:
            res = conn.execute(consulta, rexistros)
            inseridas = res.rowcount

    return len(estacions), inseridas, ttl


def main():
    engine, feeds, every_seconds = inicializar()
    ultima_actualizacion_estacions = time.monotonic()

    while True:
        recibidas = 0
        inseridas = 0
        erros = 0
        ttl = 0

        try:
            # Actualizar estacións unha vez cada hora (3600 segundos)
            if time.monotonic() - ultima_actualizacion_estacions >= 3600:
                actualizar_estacions(engine, feeds["station_information"])
                ultima_actualizacion_estacions = time.monotonic()

            recibidas, inseridas, ttl = recoller_estado(engine, feeds["station_status"])

        except Exception as erro:
            erros = 1
            logger.error("Erro na rolda: %s", erro)

        logger.info(
            "Rolda completada | recibidas: %s | inseridas: %s | erros: %s",
            recibidas,
            inseridas,
            erros
        )

        espera = max(every_seconds, ttl)
        time.sleep(espera)


if __name__ == "__main__":
    main()