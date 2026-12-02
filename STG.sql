CREATE DATABASE projetsgbdSTG;
GO
USE projetsgbdSTG;
GO

CREATE TABLE TRAJET (
    id_trajet NVARCHAR (40) NOT NULL PRIMARY KEY,
    station_depart NVARCHAR (40) NOT NULL,
    station_arrivee NVARCHAR (40) NOT NULL,
    date_trajet NVARCHAR (40) NOT NULL,
    heure_depart NVARCHAR (40) NOT NULL,
    heure_arrivee NVARCHAR (40) NOT NULL,
    type_velo NVARCHAR (40) NOT NULL,
    type_utilisateur NVARCHAR (40) NOT NULL
);
GO
CREATE TABLE METEO_HEURE (
    id_meteo NVARCHAR (40) PRIMARY KEY,
    date_meteo NVARCHAR (40) NOT NULL,
    heure NVARCHAR (40) NOT NULL,
    temperature NVARCHAR (40) NOT NULL,
    visibilite NVARCHAR (40) NOT NULL,
    vitesse_vent NVARCHAR (40) NOT NULL,
    pluie NVARCHAR (40) NOT NULL,
    prob_precipitation NVARCHAR (40) NOT NULL
);
GO
CREATE TABLE RENOMMAGE_STATION (
    id_renommage NVARCHAR (40) PRIMARY KEY,
    ancien_nom NVARCHAR (40) NOT NULL,
    nouveau_nom NVARCHAR (40) NOT NULL,
    date_effet NVARCHAR (40) NOT NULL
);
GO
CREATE TABLE INCIDENT (
    id_incident NVARCHAR (40) PRIMARY KEY,
    station_concernee NVARCHAR (40) NOT NULL,
    message_incident NVARCHAR (40) NOT NULL,
    date_incident NVARCHAR (40) NOT NULL,
    heure_incident NVARCHAR (40) NOT NULL
);