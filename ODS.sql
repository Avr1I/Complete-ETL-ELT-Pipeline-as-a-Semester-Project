CREATE DATABASE ods
GO;
USE ods
GO

DROP TABLE IF EXISTS odsRIDE;
GO
CREATE TABLE odsRIDE (
    ride_id            NVARCHAR(50) NOT NULL,
    rideable_type      NVARCHAR(50),
    started_at         DATETIME2(3),
    ended_at           DATETIME2(3),
    start_station_name NVARCHAR(255),
    start_station_id   NVARCHAR(50),  
    end_station_name   NVARCHAR(255),
    end_station_id     NVARCHAR(50),
    start_lat          DECIMAL(9,6),
    start_lng          DECIMAL(9,6),
    end_lat            DECIMAL(9,6),
    end_lng            DECIMAL(9,6),
    member_casual      NVARCHAR(50),
    CONSTRAINT PK_RIDE PRIMARY KEY (ride_id)
);
GO
DROP TABLE IF EXISTS odsWEATHER;
GO
CREATE TABLE odsWEATHER (
    weather_id                 INT NOT NULL,
    weather_date               DATETIME2 (3),
    temperature_2m             DECIMAL(5,2),
    visibility                 DECIMAL(10,2),
    wind_speed_10m             DECIMAL(5,2),
    rain                       DECIMAL(6,2),
    snowfall                   DECIMAL(6,2),
    snow_depth                 DECIMAL(6,3),
    precipitation_probability  DECIMAL (6,2),
    CONSTRAINT PK_WEATHER PRIMARY KEY (weather_id)
);
GO
DROP TABLE IF EXISTS odsSTATION_RENAME;
GO
CREATE TABLE odsSTATION_RENAME (
    rename_id   INT IDENTITY(1,1) PRIMARY KEY,
    ancien_nom   NVARCHAR(255),
    nouveau_nom  NVARCHAR(255),
    date_effet   DATE,
);
GO
DROP TABLE IF EXISTS odsTECHNICAL_INCIDENT;
GO
CREATE TABLE odsTECHNICAL_INCIDENT (
    incident_id INT IDENTITY(1,1) PRIMARY KEY,
    log_time   DATETIME2 (3),
    log_level  NVARCHAR(20),
    station    DECIMAL (6,2),
    msg        NVARCHAR(255)
);
GO
DROP TABLE IF EXISTS odsSTATION_STATE;
GO
CREATE TABLE odsSTATION_STATE (
    collected_at_utc          DATETIME2(3),
    station_name              NVARCHAR(255),
    station_id                NVARCHAR(50),
    num_bikes_available       INT,
    num_bikes_disabled        INT,
    num_docks_available       INT,
    num_docks_disabled        INT,
    is_installed              BIT,
    is_renting                BIT,
    is_returning              BIT,
    last_reported             NVARCHAR (40),
    legacy_id                 NVARCHAR(50),
    num_ebikes_available      INT,
    num_scooters_available    INT,
    num_scooters_unavailable  INT,
    eightd_has_available_keys BIT,
    CONSTRAINT PK_STATION_STATE PRIMARY KEY (station_id, collected_at_utc)
);
GO
DROP TABLE IF EXISTS odsMAINTENANCE;
GO
CREATE TABLE odsMAINTENANCE (
    ordre_travail    NVARCHAR(50) NOT NULL,
    station_ou_velo  INT,
    date_maintenance DATETIME2 (3),
    panne            NVARCHAR(100),
    equipe           NVARCHAR(100),
    duree_h          DECIMAL (6,2),
    CONSTRAINT PK_MAINTENANCE PRIMARY KEY (ordre_travail)
);

---Filling------------------------------------------------------------------------------
TRUNCATE TABLE odsRIDE
INSERT INTO odsRIDE
SELECT
    ride_id,
    rideable_type,
    TRY_CONVERT(datetime2 (3), REPLACE(started_at, '"', '')),
    TRY_CONVERT(datetime2 (3), REPLACE(ended_at, '"', '')),
    start_station_name,
    start_station_id,
    end_station_name,
    end_station_id,
    TRY_CONVERT(DECIMAL(9,6), start_lat),
    TRY_CONVERT(DECIMAL(9,6), start_lng),
    TRY_CONVERT(DECIMAL(9,6), end_lat),
    TRY_CONVERT(DECIMAL(9,6), end_lng),
    member_casual
FROM staging.dbo.sRIDE;
GO


TRUNCATE TABLE odsWEATHER
INSERT INTO odsWEATHER
SELECT
    TRY_CONVERT(INT, weather_id),
    TRY_CONVERT(datetime2 (3), weather_date, 121),
    TRY_CONVERT(DECIMAL(5,2), temperature_2m),
    TRY_CONVERT(DECIMAL(10,2), visibility),
    TRY_CONVERT(DECIMAL(5,2), wind_speed_10m),
    TRY_CONVERT(DECIMAL(6,2), rain),
    TRY_CONVERT(DECIMAL(6,2), snowfall),
    TRY_CONVERT(DECIMAL(6,3), snow_depth),
    TRY_CONVERT(DECIMAL(6,2), REPLACE(precipitation_probability, CHAR(13), ''))
FROM staging.dbo.sWEATHER;
GO


TRUNCATE TABLE odsSTATION_RENAME
INSERT INTO odsSTATION_RENAME
SELECT
    ancien_nom,
    nouveau_nom,
    TRY_CONVERT(DATE, REPLACE(date_effet, CHAR(13), ''), 121)
FROM staging.dbo.sSTATION_RENAME
GO


TRUNCATE TABLE odsTECHNICAL_INCIDENT
INSERT INTO odsTECHNICAL_INCIDENT (log_time, log_level, station, msg)
SELECT
    TRY_CONVERT(datetime2 (3), REPLACE(log_time, '"', '')),
    log_level,
    TRY_CONVERT(DECIMAL(6,2), REPLACE(station, '"', '')),
    msg
FROM staging.dbo.sTECHNICAL_INCIDENT;
GO


TRUNCATE TABLE odsSTATION_STATE
INSERT INTO odsSTATION_STATE
SELECT
    TRY_CONVERT(DATETIME2(3), REPLACE(collected_at_utc, '"', '')),
    station_name,
    station_id,
    TRY_CONVERT(INT, num_bikes_available),
    TRY_CONVERT(INT, num_bikes_disabled),
    TRY_CONVERT(INT, num_docks_available),
    TRY_CONVERT(INT, num_docks_disabled),
    TRY_CONVERT(BIT, is_installed),
    TRY_CONVERT(BIT, is_renting),
    TRY_CONVERT(BIT, is_returning),
    last_reported,
    legacy_id,
    TRY_CONVERT(INT, num_ebikes_available),
    TRY_CONVERT(INT, num_scooters_available),
    TRY_CONVERT(INT, num_scooters_unavailable),
    TRY_CONVERT(BIT, eightd_has_available_keys)
FROM staging.dbo.sSTATION_STATE;
GO


TRUNCATE TABLE odsMAINTENANCE;
GO
INSERT INTO odsMAINTENANCE
SELECT
    ordre_travail,
    TRY_CONVERT(INT, REPLACE(station_ou_velo, '"', '')),
    COALESCE(
        TRY_CONVERT(DATE, REPLACE(date_maintenance, '"', ''), 23),
        TRY_CONVERT(DATE, REPLACE(date_maintenance, '"', ''), 105)
),
    panne,
    equipe,
    TRY_CONVERT(DECIMAL(6,2), REPLACE(duree_h, '"', ''))
FROM staging.dbo.sMAINTENANCE;
GO

--TEST raw per TABLE
SELECT COUNT (*) as ride FROM odsRIDE
SELECT COUNT (*) as weather FROM odsWEATHER
SELECT COUNT (*) as station_rename FROM odsSTATION_RENAME
SELECT COUNT (*) as technical_incident FROM odsTECHNICAL_INCIDENT
SELECT COUNT (*) as station_state FROM odsSTATION_STATE
SELECT COUNT (*) as maintenance FROM odsMAINTENANCE

SELECT TOP 3 * FROM odsRIDE
SELECT TOP 3 * FROM odsWEATHER
SELECT TOP 3 * FROM odsSTATION_RENAME
SELECT TOP 3 * FROM odsTECHNICAL_INCIDENT
SELECT TOP 3 * FROM odsSTATION_STATE
SELECT TOP 3 * FROM odsMAINTENANCE



