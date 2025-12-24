-- Buang tabel lama kalau ada sisa proses sebelumnya
DROP TABLE IF EXISTS opensky_raw;

-- Tabel awal untuk nampung raw data dari CSV
CREATE TABLE opensky_raw (
    icao24 TEXT,
    callsign TEXT,
    origin_country TEXT,
    time_position DOUBLE PRECISION,
    last_contact DOUBLE PRECISION,
    longitude DOUBLE PRECISION,
    latitude DOUBLE PRECISION,
    baro_altitude DOUBLE PRECISION,
    on_ground BOOLEAN,
    velocity DOUBLE PRECISION,
    true_track DOUBLE PRECISION,
    vertical_rate DOUBLE PRECISION,
    sensors TEXT,
    geo_altitude DOUBLE PRECISION,
    squawk TEXT,
    spi BOOLEAN,
    position_source INT
);

-- Cek data masuk
SELECT * FROM opensky_raw;

-- Bersihin data mentah → buang koordinat kosong & format ulang beberapa kolom
DROP TABLE IF EXISTS opensky_cleaned;

CREATE TABLE opensky_cleaned AS
SELECT
    icao24,
    NULLIF(TRIM(callsign), '') AS callsign,   -- callsign kosong di-set NULL
    origin_country,
    time_position,
    last_contact,
    longitude,
    latitude,
    baro_altitude,
    on_ground,
    velocity,
    true_track,
    vertical_rate,
    sensors,
    geo_altitude,
    squawk,
    spi,
    position_source
FROM opensky_raw
WHERE longitude IS NOT NULL
  AND latitude IS NOT NULL
  AND last_contact IS NOT NULL;   -- minimal data dasar harus lengkap

-- Tambahin kolom timestamp biar gampang analisis waktu
ALTER TABLE opensky_cleaned
ADD COLUMN contact_time TIMESTAMP;

UPDATE opensky_cleaned
SET contact_time = to_timestamp(last_contact);

-- Simpen versi tanggalnya juga
ALTER TABLE opensky_cleaned
ADD COLUMN contact_date DATE;

UPDATE opensky_cleaned
SET contact_date = CAST(contact_time AS DATE);

-- Nilai 0 di beberapa kolom dianggap noise → ubah ke NULL
UPDATE opensky_cleaned
SET 
    velocity = NULLIF(velocity, 0),
    baro_altitude = NULLIF(baro_altitude, 0),
    geo_altitude = NULLIF(geo_altitude, 0),
    vertical_rate = NULLIF(vertical_rate, 0);

-- Buang entry yang masih nggak valid
DELETE FROM opensky_cleaned
WHERE contact_time IS NULL
   OR longitude IS NULL
   OR latitude IS NULL;

-- Tabel final untuk dianalisis / dashboard
DROP TABLE IF EXISTS opensky_final;

CREATE TABLE opensky_final AS
SELECT
    icao24,
    callsign,
    origin_country,
    contact_time,
    contact_date,
    longitude,
    latitude,
    baro_altitude,
    geo_altitude,
    velocity,
    true_track,
    vertical_rate,
    on_ground,
    squawk,
    position_source
FROM opensky_cleaned;


select * from opensky_final