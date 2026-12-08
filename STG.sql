--Database Ceation--
CREATE DATABASE stg;
GO
USE stg
GO

USE master;
GO

DROP DATABASE staging;
GO

EXEC creation_insertion1;
EXEC update_stgStation_state
EXEC TEST1
GO

DROP PROCEDURE  creation_insertion1
DROP PROCEDURE  update_stgStation_state



CREATE PROCEDURE creation_insertion1
AS
BEGIN
DROP TABLE IF EXISTS sRIDE;

CREATE TABLE sRIDE (
    ride_id            NVARCHAR(50),
    rideable_type      NVARCHAR(50),
    started_at         NVARCHAR(50),
    ended_at           NVARCHAR(50),
    start_station_name NVARCHAR(255),
    start_station_id   NVARCHAR(50),
    end_station_name   NVARCHAR(255),
    end_station_id     NVARCHAR(50),
    start_lat          NVARCHAR(50),
    start_lng          NVARCHAR(50),
    end_lat            NVARCHAR(50),
    end_lng            NVARCHAR(50),
    member_casual      NVARCHAR(50)
);

DROP TABLE IF EXISTS sWEATHER;

CREATE TABLE sWEATHER (
    weather_id                 NVARCHAR(50),
    weather_date               NVARCHAR(50),
    temperature_2m             NVARCHAR(50),
    visibility                 NVARCHAR(50),
    wind_speed_10m             NVARCHAR(50),
    rain                       NVARCHAR(50),
    snowfall                   NVARCHAR(50),
    snow_depth                 NVARCHAR(50),
    precipitation_probability  NVARCHAR(50)
);

DROP TABLE IF EXISTS sSTATION_RENAME;

CREATE TABLE sSTATION_RENAME (
    ancien_nom   NVARCHAR(255),
    nouveau_nom  NVARCHAR(255),
    date_effet   NVARCHAR(50)
);

DROP TABLE IF EXISTS sTECHNICAL_INCIDENT;

CREATE TABLE sTECHNICAL_INCIDENT (
    log_time   NVARCHAR(50),
    log_level  NVARCHAR(20),
    station    NVARCHAR(50),
    msg        NVARCHAR(255)
);

DROP TABLE IF EXISTS sSTATION_STATE;

CREATE TABLE sSTATION_STATE (
    collected_at_utc          NVARCHAR(50),
    station_name              NVARCHAR(255),
    station_id                NVARCHAR(50),
    num_bikes_available       NVARCHAR(50),
    num_bikes_disabled        NVARCHAR(50),
    num_docks_available       NVARCHAR(50),
    num_docks_disabled        NVARCHAR(50),
    is_installed              NVARCHAR(50),
    is_renting                NVARCHAR(50),
    is_returning              NVARCHAR(50),
    last_reported             NVARCHAR(50),
    legacy_id                 NVARCHAR(50),
    num_ebikes_available      NVARCHAR(50),
    num_scooters_available    NVARCHAR(50),
    num_scooters_unavailable  NVARCHAR(50),
    eightd_has_available_keys NVARCHAR(50),
    lat                       NVARCHAR(50),
    lon                       NVARCHAR(50)
);

DROP TABLE IF EXISTS sMAINTENANCE;

CREATE TABLE sMAINTENANCE (
    ordre_travail    NVARCHAR(50),
    station_ou_velo  NVARCHAR(50),
    date_maintenance NVARCHAR(50),
    panne            NVARCHAR(100),
    equipe           NVARCHAR(100),
    duree_h          NVARCHAR(50)
);

--Table Filling--
--sRIDE--------------------------------------------------------------------------------------------------
TRUNCATE TABLE sRIDE
BULK INSERT sRIDE
FROM 'C:\Users\fingx\Documents\University\DB engineering\Complete-ETL-ELT-Pipeline-as-a-Semester-Project\Raw 12-2-2026\JC-202608-citibike-tripdata.csv'
WITH (
    DATAFILETYPE = 'char',
    FIELDQUOTE = '"',
    FIELDTERMINATOR = ',',
    ROWTERMINATOR = '0x0a',
    FIRSTROW = 2,
    CODEPAGE = '65001',
    MAXERRORS = 100
);

BULK INSERT sRIDE
FROM 'C:\Users\fingx\Documents\University\DB engineering\Complete-ETL-ELT-Pipeline-as-a-Semester-Project\Raw 12-2-2026\JC-202609-citibike-tripdata.csv'
WITH (
    DATAFILETYPE = 'char',
    FIELDQUOTE = '"',
    FIELDTERMINATOR = ',',
    ROWTERMINATOR = '0x0a',
    FIRSTROW = 2,
    CODEPAGE = '65001',
    MAXERRORS = 100
);

BULK INSERT sRIDE
FROM 'C:\Users\fingx\Documents\University\DB engineering\Complete-ETL-ELT-Pipeline-as-a-Semester-Project\Raw 12-2-2026\JC-202610-citibike-tripdata.csv'
WITH (
    DATAFILETYPE = 'char',
    FIELDQUOTE = '"',
    FIELDTERMINATOR = ',',
    ROWTERMINATOR = '0x0a',
    FIRSTROW = 2,
    CODEPAGE = '65001',
    MAXERRORS = 100
);

---sWEATHER------------------------------------------------------------------------------------------------------

TRUNCATE TABLE sWEATHER
BULK INSERT sWEATHER
FROM 'C:\Users\fingx\Documents\University\DB engineering\Complete-ETL-ELT-Pipeline-as-a-Semester-Project\Raw 12-2-2026\OMHW-hourly-data.csv'
WITH (
    DATAFILETYPE = 'char',
    FIELDQUOTE = '"',
    FIELDTERMINATOR = ',',
    ROWTERMINATOR = '0x0a',
    FIRSTROW = 2,
    CODEPAGE = '65001',
    MAXERRORS = 100
);

---sSTATION_RENAME------------------------------------------------------------------------------------------------------

TRUNCATE TABLE sSTATION_RENAME
BULK INSERT sSTATION_RENAME
FROM 'C:\Users\fingx\Documents\University\DB engineering\Complete-ETL-ELT-Pipeline-as-a-Semester-Project\Raw 12-2-2026\renommage_stations.csv'
WITH (
    DATAFILETYPE = 'char',
    FIELDQUOTE = '"',
    FIELDTERMINATOR = ',',
    ROWTERMINATOR = '0x0a',
    FIRSTROW = 2,
    CODEPAGE = '65001',
    MAXERRORS = 100
);


---sTECHNICAL_INCIDENT------------------------------------------------------------------------------------------------------
TRUNCATE TABLE sTECHNICAL_INCIDENT
BULK INSERT sTECHNICAL_INCIDENT
FROM 'C:\Users\fingx\Documents\University\DB engineering\Complete-ETL-ELT-Pipeline-as-a-Semester-Project\Raw 12-2-2026\journal_incidents.csv'
WITH (
    DATAFILETYPE = 'char',
    FIELDQUOTE = '"',
    FIELDTERMINATOR = ',',
    ROWTERMINATOR = '0x0a',
    FIRSTROW = 2,
    CODEPAGE = '65001',
    MAXERRORS = 100
);


---sMAINTENANCE------------------------------------------------------------------------------------------------------
TRUNCATE TABLE sMAINTENANCE
BULK INSERT sMAINTENANCE
FROM 'C:\Users\fingx\Documents\University\DB engineering\Complete-ETL-ELT-Pipeline-as-a-Semester-Project\Raw 12-2-2026\tickets_maintenance.csv'
WITH (
    DATAFILETYPE = 'char',
    FIELDQUOTE = '"',
    FIELDTERMINATOR = ',',
    ROWTERMINATOR = '0x0a',
    FIRSTROW = 2,
    CODEPAGE = '65001',
    MAXERRORS = 100
);

END;
GO

CREATE PROCEDURE update_stgStation_state
AS
BEGIN

    TRUNCATE TABLE sSTATION_STATE;

    DECLARE @json NVARCHAR(MAX);

    SELECT @json = BulkColumn
    FROM OPENROWSET(
        BULK 'C:\Users\fingx\Documents\University\DB engineering\Complete-ETL-ELT-Pipeline-as-a-Semester-Project\Raw 12-2-2026\citibike_snapshots.json',
        SINGLE_CLOB
    ) AS f;

    IF LEFT(LTRIM(@json), 1) = '{'
        SET @json = '[' + @json + ']';
    INSERT INTO sSTATION_STATE
    SELECT
        snap.collected_at_utc,
        s.station_name, s.station_id,
        s.num_bikes_available, s.num_bikes_disabled,
        s.num_docks_available, s.num_docks_disabled,
        s.is_installed, s.is_renting, s.is_returning,
        s.last_reported, s.legacy_id,
        s.num_ebikes_available, s.num_scooters_available,
        s.num_scooters_unavailable, s.eightd_has_available_keys,
        s.lat, s.lon
    FROM OPENJSON(@json)
    WITH (
        collected_at_utc NVARCHAR(50)  '$.collected_at_utc',
        stations         NVARCHAR(MAX) '$.station_status.data.stations' AS JSON
    ) AS snap
    CROSS APPLY OPENJSON(snap.stations)
    WITH (
        station_name              NVARCHAR(255) '$.station_name',
        station_id                NVARCHAR(50)  '$.station_id',
        num_bikes_available       NVARCHAR(50)  '$.num_bikes_available',
        num_bikes_disabled        NVARCHAR(50)  '$.num_bikes_disabled',
        num_docks_available       NVARCHAR(50)  '$.num_docks_available',
        num_docks_disabled        NVARCHAR(50)  '$.num_docks_disabled',
        is_installed              NVARCHAR(50)  '$.is_installed',
        is_renting                NVARCHAR(50)  '$.is_renting',
        is_returning              NVARCHAR(50)  '$.is_returning',
        last_reported             NVARCHAR(50)  '$.last_reported',
        legacy_id                 NVARCHAR(50)  '$.legacy_id',
        num_ebikes_available      NVARCHAR(50)  '$.num_ebikes_available',
        num_scooters_available    NVARCHAR(50)  '$.num_scooters_available',
        num_scooters_unavailable  NVARCHAR(50)  '$.num_scooters_unavailable',
        eightd_has_available_keys NVARCHAR(50)  '$.eightd_has_available_keys',
        lat                       NVARCHAR(50)  '$.lat',
        lon                       NVARCHAR(50)  '$.lon'
    ) AS s;
END;
GO


CREATE PROCEDURE TEST1
AS
BEGIN
--TEST raw per TABLE
SELECT COUNT (*) as ride FROM sRIDE
SELECT COUNT (*) as weather FROM sWEATHER
SELECT COUNT (*) as station_rename FROM sSTATION_RENAME
SELECT COUNT (*) as technical_incident FROM sTECHNICAL_INCIDENT
SELECT COUNT (*) as station_state FROM sSTATION_STATE
SELECT COUNT (*) as maintenance FROM sMAINTENANCE


SELECT TOP 5 * FROM sTECHNICAL_INCIDENT
SELECT TOP 5 * FROM sWEATHER
SELECT TOP 5 * FROM sRIDE
SELECT TOP 5 * FROM sSTATION_RENAME
SELECT TOP 5 * FROM sSTATION_STATE
SELECT TOP 5 * FROM sMAINTENANCE;
END;
