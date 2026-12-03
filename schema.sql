
-- Táboa coa información das estacións de BiciCoruña.
CREATE TABLE IF NOT EXISTS stations (
    station_id TEXT PRIMARY KEY,
    name TEXT NOT NULL,
    lat DOUBLE PRECISION NOT NULL,
    lon DOUBLE PRECISION NOT NULL,
    capacity INTEGER NOT NULL CHECK (capacity >= 0)
);

-- Táboa co histórico do estado de cada estación.
CREATE TABLE IF NOT EXISTS station_status (
    station_id TEXT NOT NULL,
    last_reported TIMESTAMPTZ NOT NULL,
    num_bikes_available INTEGER NOT NULL CHECK (num_bikes_available >= 0),
    num_docks_available INTEGER NOT NULL CHECK (num_docks_available >= 0),
    is_renting BOOLEAN NOT NULL,
    is_returning BOOLEAN NOT NULL,

    -- Clave primaria composta para evitar capturas duplicadas.
    PRIMARY KEY (station_id, last_reported),

    -- Relación coa táboa de estacións.
    FOREIGN KEY (station_id) REFERENCES stations(station_id)
);