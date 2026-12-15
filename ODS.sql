USE master
DROP DATABASE ods
CREATE DATABASE ods
GO
USE ods
GO

EXEC creation_insertion2
GO
EXEC update_odsStation_state
GO
ALTER TABLE odsRIDE ADD started_hour TIME(3), ended_hour TIME(3);
ALTER TABLE odsWEATHER ADD weather_hour TIME(3);
ALTER TABLE odsTECHNICAL_INCIDENT ADD log_hour TIME(3);
GO
EXEC date_hour_separation
GO
EXEC clean_ods_table
GO
EXEC cleaning_odsStation_state
GO
EXEC TEST2
GO

-------------------------------------------date et heure separation---------------------
CREATE OR ALTER PROCEDURE date_hour_separation
AS
BEGIN

    UPDATE odsRIDE
    SET started_hour = CAST(started_at AS TIME(3)),
        ended_hour   = CAST(ended_at   AS TIME(3)),
        started_at   = CAST(started_at AS DATE),
        ended_at     = CAST(ended_at   AS DATE);

    UPDATE odsWEATHER
    SET weather_hour = CAST(weather_at AS TIME(3)),
        weather_at   = CAST(weather_at AS DATE);

    UPDATE odsTECHNICAL_INCIDENT
    SET log_hour = CAST(log_time AS TIME(3)),
        log_time = CAST(log_time AS DATE);
END;
GO
-------------------------------------------------------------------------cleaning tables-----------------------------
CREATE OR ALTER PROCEDURE clean_ods_table
AS
BEGIN
    ---------- odsRIDE ----------
    UPDATE odsRIDE
    SET rideable_type      = LOWER(LTRIM(RTRIM(rideable_type))),
        member_casual      = LOWER(LTRIM(RTRIM(REPLACE(REPLACE(member_casual, CHAR(13), ''), CHAR(10), '')))),
        start_station_name = NULLIF(LTRIM(RTRIM(start_station_name)), ''),
        end_station_name   = NULLIF(LTRIM(RTRIM(end_station_name)), '');

    DELETE FROM odsRIDE
    WHERE started_at IS NULL OR ended_at IS NULL
       OR started_hour IS NULL OR ended_hour IS NULL
       OR start_station_id IS NULL OR end_station_id IS NULL
       OR end_station_name IS NULL
       OR start_lat IS NULL OR start_lng IS NULL
       OR end_lat   IS NULL OR end_lng   IS NULL
       OR (DATEDIFF(DAY, started_at, ended_at) * 86400
           + DATEDIFF(SECOND, started_hour, ended_hour)) NOT BETWEEN 60 AND 86400
       OR start_lat NOT BETWEEN -90 AND 90   OR end_lat NOT BETWEEN -90 AND 90
       OR start_lng NOT BETWEEN -180 AND 180 OR end_lng NOT BETWEEN -180 AND 180;

    ---------- odsWEATHER ----------
    DELETE FROM odsWEATHER
    WHERE weather_at IS NULL OR weather_hour IS NULL OR temperature_2m IS NULL
       OR rain < 0 OR snowfall < 0 OR snow_depth < 0 OR wind_speed_10m < 0
       OR precipitation_probability NOT BETWEEN 0 AND 100;

    WITH d AS (
        SELECT ROW_NUMBER() OVER (PARTITION BY weather_at, weather_hour ORDER BY weather_id) rn
        FROM odsWEATHER
    )
    DELETE FROM d WHERE rn > 1;

    ---------- odsTECHNICAL_INCIDENT ----------
    UPDATE odsTECHNICAL_INCIDENT
    SET log_level = UPPER(LTRIM(RTRIM(log_level))),
        msg       = LTRIM(RTRIM(REPLACE(REPLACE(msg, CHAR(13), ''), CHAR(10), '')));

    DELETE FROM odsTECHNICAL_INCIDENT
    WHERE log_time IS NULL OR log_hour IS NULL OR msg IS NULL OR msg = ''
       OR log_level IS NULL OR station IS NULL;

    WITH d AS (
        SELECT ROW_NUMBER() OVER (PARTITION BY log_time, log_hour, log_level, station, msg ORDER BY incident_id) rn
        FROM odsTECHNICAL_INCIDENT
    )
    DELETE FROM d WHERE rn > 1;

    ---------- odsMAINTENANCE ----------
    UPDATE odsMAINTENANCE
    SET panne  = LOWER(LTRIM(RTRIM(panne))),
        equipe = LTRIM(RTRIM(equipe));

    DELETE FROM odsMAINTENANCE
    WHERE date_maintenance IS NULL OR panne IS NULL OR panne = ''
       OR station_ou_velo IS NULL OR duree_h IS NULL OR duree_h <= 0;

    ---------- odsSTATION_RENAME ----------
    UPDATE odsSTATION_RENAME
    SET ancien_nom  = LTRIM(RTRIM(ancien_nom)),
        nouveau_nom = LTRIM(RTRIM(nouveau_nom));

    DELETE FROM odsSTATION_RENAME
    WHERE ancien_nom IS NULL OR nouveau_nom IS NULL OR date_effet IS NULL
       OR ancien_nom = nouveau_nom;
END;
GO

-------------------- nettoyage odsSTATION_STATE --------------------
CREATE OR ALTER PROCEDURE cleaning_odsStation_state
AS
BEGIN
    UPDATE odsSTATION_STATE
    SET station_id   = NULLIF(LTRIM(RTRIM(station_id)), ''),
        station_name = NULLIF(LTRIM(RTRIM(station_name)), '');

    -- On ne teste que les colonnes vraiment indispensables
    DELETE FROM odsSTATION_STATE
    WHERE station_id IS NULL OR collected_at_utc IS NULL
       OR num_bikes_available IS NULL OR num_docks_available IS NULL
       OR lat IS NULL OR lon IS NULL
       OR num_bikes_available < 0 OR num_docks_available < 0
       OR num_bikes_disabled  < 0 OR num_docks_disabled  < 0
       OR lat NOT BETWEEN -90 AND 90 OR lon NOT BETWEEN -180 AND 180;

    WITH d AS (
        SELECT ROW_NUMBER() OVER (PARTITION BY station_id, collected_at_utc ORDER BY station_state_id) rn
        FROM odsSTATION_STATE
    )
    DELETE FROM d WHERE rn > 1;
END;
GO



---------------------------------------------------------------------creation et insertion dans les tables-------------------------
CREATE OR ALTER PROCEDURE creation_insertion2
AS
BEGIN

    DROP TABLE IF EXISTS odsRIDE;

    CREATE TABLE odsRIDE (
        ride_id             NVARCHAR(50) NOT NULL,
        rideable_type       NVARCHAR(50),
        started_at        DATETIME2(3),
        ended_at          DATETIME2(3),
        start_station_name  NVARCHAR(255),
        start_station_id    NVARCHAR(50),
        end_station_name    NVARCHAR(255),
        end_station_id      NVARCHAR(50),
        start_lat           DECIMAL(9,6),
        start_lng           DECIMAL(9,6),
        end_lat             DECIMAL(9,6),
        end_lng             DECIMAL(9,6),
        member_casual       NVARCHAR(50),
        CONSTRAINT PK_RIDE PRIMARY KEY (ride_id)
    );


    DROP TABLE IF EXISTS odsWEATHER;

    CREATE TABLE odsWEATHER (
        weather_id                 INT NOT NULL,
        weather_at               DATETIME2(3),
        temperature_2m             DECIMAL(5,2),
        visibility                 DECIMAL(10,2),
        wind_speed_10m             DECIMAL(5,2),
        rain                       DECIMAL(6,2),
        snowfall                   DECIMAL(6,2),
        snow_depth                 DECIMAL(6,3),
        precipitation_probability  DECIMAL(6,2),
        CONSTRAINT PK_WEATHER PRIMARY KEY (weather_id)
    );


    DROP TABLE IF EXISTS odsSTATION_RENAME;

    CREATE TABLE odsSTATION_RENAME (
        rename_id    INT IDENTITY(1,1) PRIMARY KEY,
        ancien_nom   NVARCHAR(255),
        nouveau_nom  NVARCHAR(255),
        date_effet   DATE
    );


    DROP TABLE IF EXISTS odsTECHNICAL_INCIDENT;

    CREATE TABLE odsTECHNICAL_INCIDENT (
        incident_id  INT IDENTITY(1,1) PRIMARY KEY,
        log_time     DATETIME2(3),
        log_level    NVARCHAR(20),
        station      DECIMAL(6,2),
        msg          NVARCHAR(255)
    );


    DROP TABLE IF EXISTS odsSTATION_STATE;

    CREATE TABLE odsSTATION_STATE (
        station_state_id          INT IDENTITY(1,1) PRIMARY KEY,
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
        last_reported             NVARCHAR(40),
        legacy_id                 NVARCHAR(50),
        num_ebikes_available      INT,
        num_scooters_available    INT,
        num_scooters_unavailable  INT,
        eightd_has_available_keys BIT,
        lat               DECIMAL (9,6),
        lon               DECIMAL (9,6)
    );


    DROP TABLE IF EXISTS odsMAINTENANCE;

    CREATE TABLE odsMAINTENANCE (
        ordre_travail     NVARCHAR(50) PRIMARY KEY NOT NULL,
        station_ou_velo   INT,
        date_maintenance  DATETIME2(3),
        panne             NVARCHAR(100),
        equipe            NVARCHAR(100),
        duree_h           DECIMAL(6,2)
    );


    -- FILLING
    ------------------------------------------------------------------------------

    TRUNCATE TABLE odsRIDE;

    INSERT INTO odsRIDE
    SELECT
        ride_id,
        rideable_type,
        TRY_CONVERT(DATETIME2(3), REPLACE(started_at, '"', '')),
        TRY_CONVERT(DATETIME2(3), REPLACE(ended_at, '"', '')),
        start_station_name,
        start_station_id,
        end_station_name,
        end_station_id,
        TRY_CONVERT(DECIMAL(9,6), start_lat),
        TRY_CONVERT(DECIMAL(9,6), start_lng),
        TRY_CONVERT(DECIMAL(9,6), end_lat),
        TRY_CONVERT(DECIMAL(9,6), end_lng),
        member_casual
    FROM stg.dbo.sRIDE;


    TRUNCATE TABLE odsWEATHER;

    INSERT INTO odsWEATHER
    SELECT
        TRY_CONVERT(INT, weather_id),
        TRY_CONVERT(DATETIME2(3), weather_date, 121),
        TRY_CONVERT(DECIMAL(5,2), temperature_2m),
        TRY_CONVERT(DECIMAL(10,2), visibility),
        TRY_CONVERT(DECIMAL(5,2), wind_speed_10m),
        TRY_CONVERT(DECIMAL(6,2), rain),
        TRY_CONVERT(DECIMAL(6,2), snowfall),
        TRY_CONVERT(DECIMAL(6,3), snow_depth),
        TRY_CONVERT(DECIMAL(6,2), REPLACE(precipitation_probability, CHAR(13), ''))
    FROM stg.dbo.sWEATHER;


    TRUNCATE TABLE odsSTATION_RENAME;

    INSERT INTO odsSTATION_RENAME
    SELECT
        ancien_nom,
        nouveau_nom,
        TRY_CONVERT(DATE, REPLACE(date_effet, CHAR(13), ''), 121)
    FROM stg.dbo.sSTATION_RENAME;


    TRUNCATE TABLE odsTECHNICAL_INCIDENT;

    INSERT INTO odsTECHNICAL_INCIDENT (log_time, log_level, station, msg)
    SELECT
        TRY_CONVERT(DATETIME2(3), REPLACE(log_time, '"', '')),
        log_level,
        TRY_CONVERT(DECIMAL(6,2), REPLACE(station, '"', '')),
        msg
    FROM stg.dbo.sTECHNICAL_INCIDENT;


    TRUNCATE TABLE odsMAINTENANCE;

    INSERT INTO odsMAINTENANCE
    SELECT
        ordre_travail,
        TRY_CONVERT(INT, REPLACE(station_ou_velo, '"', '')),

        COALESCE(
            TRY_CONVERT(DATE, REPLACE(date_maintenance, '"', ''), 23),
            TRY_CONVERT(DATE, REPLACE(date_maintenance, '"', ''), 105),
            TRY_CONVERT(DATE, REPLACE(date_maintenance, '"', ''), 111),
            TRY_CONVERT(DATE, REPLACE(date_maintenance, '"', ''), 103),

            -- Année sur 2 chiffres
            TRY_CONVERT(DATE, REPLACE(date_maintenance, '"', ''), 5),
            TRY_CONVERT(DATE, REPLACE(date_maintenance, '"', ''), 3),

            -- yy-mm-dd et yy/mm/dd
            TRY_CONVERT(
                DATE,
                '20' + REPLACE(REPLACE(date_maintenance, '"', ''), '/', '-'),
                23
            )
        ),

        panne,
        equipe,
        TRY_CONVERT(DECIMAL (6,2), REPLACE(REPLACE(REPLACE(duree_h, '"', ''), CHAR(13), ''), CHAR(10), ''))

    FROM stg.dbo.sMAINTENANCE;

END;
GO


-----------------------------------------------------------------------------filling table odsStation_state--------------------------
CREATE OR ALTER PROCEDURE update_odsStation_state
    AS BEGIN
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
            TRY_CONVERT(BIT, eightd_has_available_keys),
            TRY_CONVERT(DECIMAL(9,6), REPLACE(lat, CHAR(13), '')),
            TRY_CONVERT(DECIMAL(9,6), REPLACE(lon, CHAR(13), ''))
        FROM stg.dbo.sSTATION_STATE;
    END
GO
 
SELECT COLUMN_NAME
FROM staging.INFORMATION_SCHEMA.COLUMNS
WHERE TABLE_NAME = 'sSTATION_STATE';

--------------------------------------------------------------test--------------------------------------------------------------
CREATE OR ALTER PROCEDURE TEST2
AS BEGIN
    --TEST raw per TABLE
    SELECT COUNT (*) as ride FROM odsRIDE
    SELECT COUNT (*) as weather FROM odsWEATHER
    SELECT COUNT (*) as station_rename FROM odsSTATION_RENAME
    SELECT COUNT (*) as technical_incident FROM odsTECHNICAL_INCIDENT
    SELECT COUNT (*) as station_state FROM odsSTATION_STATE
    SELECT COUNT (*) as maintenance FROM odsMAINTENANCE

    SELECT TOP 20 * FROM odsRIDE
    SELECT * FROM odsWEATHER
    SELECT TOP 20 * FROM odsSTATION_RENAME
    SELECT TOP 20 * FROM odsTECHNICAL_INCIDENT
    SELECT TOP 20 * FROM odsSTATION_STATE
    SELECT TOP 20 * FROM odsMAINTENANCE
END
GO



