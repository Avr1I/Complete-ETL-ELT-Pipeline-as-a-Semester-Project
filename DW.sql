USE master
DROP DATABASE dw
CREATE DATABASE dw
GO
USE dw
GO

EXEC create_dw_tables
EXEC load_dimensions
EXEC load_facts
GO

-------------------- tables --------------------
CREATE OR ALTER PROCEDURE create_dw_tables
AS
BEGIN
    DROP TABLE IF EXISTS FactRide;
    DROP TABLE IF EXISTS FactStationState;
    DROP TABLE IF EXISTS FactMaintenance;
    DROP TABLE IF EXISTS FactIncident;
    DROP TABLE IF EXISTS DimDate;
    DROP TABLE IF EXISTS DimStation;
    DROP TABLE IF EXISTS DimWeather;

    CREATE TABLE DimDate (
        date_key  INT PRIMARY KEY,           -- ex : 20261109
        full_date DATE,
        year      INT,
        month     INT,
        day       INT,
        weekday   INT
    );

    CREATE TABLE DimStation (
        station_key  INT IDENTITY(1,1) PRIMARY KEY,
        station_id   NVARCHAR(50),
        station_name NVARCHAR(255),
        lat          DECIMAL(9,6),
        lng          DECIMAL(9,6)
    );

    CREATE TABLE DimWeather (
        weather_key               INT PRIMARY KEY,
        weather_date              DATE,
        weather_hour              INT,
        temperature_2m            DECIMAL(5,2),
        wind_speed_10m            DECIMAL(5,2),
        rain                      DECIMAL(6,2),
        snowfall                  DECIMAL(6,2),
        precipitation_probability DECIMAL(6,2)
    );

    CREATE TABLE FactRide (
        ride_id           NVARCHAR(50) PRIMARY KEY,
        start_date_key    INT REFERENCES DimDate(date_key),
        start_hour        INT,
        start_station_key INT REFERENCES DimStation(station_key),
        end_station_key   INT REFERENCES DimStation(station_key),
        weather_key       INT REFERENCES DimWeather(weather_key),
        rideable_type     NVARCHAR(50),
        member_casual     NVARCHAR(50),
        duration_sec      INT,
        distance_km       DECIMAL(8,3)
    );

    CREATE TABLE FactStationState (
        station_state_id INT PRIMARY KEY,
        date_key         INT REFERENCES DimDate(date_key),
        hour             INT,
        station_key      INT REFERENCES DimStation(station_key),
        bikes_available  INT,
        docks_available  INT,
        is_empty         BIT,
        is_full          BIT
    );

    CREATE TABLE FactMaintenance (
        ordre_travail   NVARCHAR(50) PRIMARY KEY,
        date_key        INT REFERENCES DimDate(date_key),
        station_ou_velo INT,
        panne           NVARCHAR(100),
        equipe          NVARCHAR(100),
        duree_h         DECIMAL(6,2)
    );

    CREATE TABLE FactIncident (
        incident_id INT PRIMARY KEY,
        date_key    INT REFERENCES DimDate(date_key),
        hour        INT,
        log_level   NVARCHAR(20),
        station     DECIMAL(6,2),
        msg         NVARCHAR(255)
    );
END;
GO

-------------------- dimensions --------------------
CREATE OR ALTER PROCEDURE load_dimensions
AS
BEGIN
    ;WITH d AS (
        SELECT CAST('2020-01-01' AS DATE) dt
UNION ALL
SELECT DATEADD(DAY, 1, dt) FROM d WHERE dt < '2030-12-31'
    )
    INSERT INTO DimDate
    SELECT CONVERT(INT, CONVERT(CHAR(8), dt, 112)),
           dt, YEAR(dt), MONTH(dt), DAY(dt), DATEPART(WEEKDAY, dt)
    FROM d
    OPTION (MAXRECURSION 0);

    -- une ligne par station, avec le nom le plus récent (odsSTATION_RENAME)
    INSERT INTO DimStation (station_id, station_name, lat, lng)
    SELECT s.station_id,
           COALESCE(rn.nouveau_nom, s.station_name),
           s.lat, s.lng
    FROM (
        SELECT station_id, MAX(station_name) station_name, AVG(lat) lat, AVG(lng) lng
        FROM (
            SELECT start_station_id station_id, start_station_name station_name, start_lat lat, start_lng lng FROM ods.dbo.odsRIDE
            UNION ALL
            SELECT end_station_id, end_station_name, end_lat, end_lng FROM ods.dbo.odsRIDE
        ) x
        GROUP BY station_id
    ) s
    LEFT JOIN ods.dbo.odsSTATION_RENAME rn ON rn.ancien_nom = s.station_name;

    INSERT INTO DimWeather
    SELECT weather_id, CAST(weather_at AS DATE), DATEPART(HOUR, weather_hour),
           temperature_2m, wind_speed_10m, rain, snowfall, precipitation_probability
    FROM ods.dbo.odsWEATHER;
END;
GO

-------------------- faits --------------------
CREATE OR ALTER PROCEDURE load_facts
AS
BEGIN
    -- trajets (Q1, Q2, Q4, Q6)
    INSERT INTO FactRide
    SELECT r.ride_id,
           CONVERT(INT, CONVERT(CHAR(8), r.started_at, 112)),
           DATEPART(HOUR, r.started_hour),
           ss.station_key,
           es.station_key,
           w.weather_key,
           r.rideable_type,
           r.member_casual,
           DATEDIFF(DAY, CAST(r.started_at AS DATE), CAST(r.ended_at AS DATE)) * 86400
             + DATEDIFF(SECOND, r.started_hour, r.ended_hour),
           -- distance Haversine en km
           2 * 6371 * ASIN(SQRT(
               POWER(SIN(RADIANS(CAST(r.end_lat AS FLOAT) - r.start_lat) / 2), 2)
             + COS(RADIANS(CAST(r.start_lat AS FLOAT))) * COS(RADIANS(CAST(r.end_lat AS FLOAT)))
             * POWER(SIN(RADIANS(CAST(r.end_lng AS FLOAT) - r.start_lng) / 2), 2)))
    FROM ods.dbo.odsRIDE r
    JOIN DimStation ss ON ss.station_id = r.start_station_id
    JOIN DimStation es ON es.station_id = r.end_station_id
    LEFT JOIN DimWeather w ON w.weather_date = CAST(r.started_at AS DATE)
                          AND w.weather_hour = DATEPART(HOUR, r.started_hour);

    -- relevés de stations (Q3) : le lien se fait via legacy_id
    INSERT INTO FactStationState
    SELECT st.station_state_id,
           CONVERT(INT, CONVERT(CHAR(8), st.collected_at_utc, 112)),
           DATEPART(HOUR, st.collected_at_utc),
           ds.station_key,
           st.num_bikes_available,
           st.num_docks_available,
           CASE WHEN st.num_bikes_available = 0 THEN 1 ELSE 0 END,
           CASE WHEN st.num_docks_available = 0 THEN 1 ELSE 0 END
    FROM ods.dbo.odsSTATION_STATE st
    JOIN DimStation ds ON ds.station_id = st.legacy_id;

    -- maintenance (Q5)
    INSERT INTO FactMaintenance
    SELECT ordre_travail,
           CONVERT(INT, CONVERT(CHAR(8), date_maintenance, 112)),
           station_ou_velo, panne, equipe, duree_h
    FROM ods.dbo.odsMAINTENANCE;

    -- incidents (Q5)
    INSERT INTO FactIncident
    SELECT incident_id,
           CONVERT(INT, CONVERT(CHAR(8), log_time, 112)),
           DATEPART(HOUR, log_hour),
           log_level, station, msg
    FROM ods.dbo.odsTECHNICAL_INCIDENT;
END;
GO
