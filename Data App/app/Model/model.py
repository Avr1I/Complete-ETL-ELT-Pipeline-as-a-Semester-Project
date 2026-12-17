from sqlalchemy import create_engine, text
import urllib.parse
import pandas as pd

SERVER = r"localhost"     
DATABASE = "dw"
DRIVER = "ODBC Driver 17 for SQL Server" 

params = urllib.parse.quote_plus(
    f"DRIVER={{{DRIVER}}};SERVER={SERVER};DATABASE={DATABASE};"
    "Trusted_Connection=yes;TrustServerCertificate=yes;"
)

engine = create_engine(f"mssql+pyodbc:///?odbc_connect={params}")

def number_of_ride_by_hour ():
    query = text("SELECT start_hour, COUNT (*) AS [Number of Ride] FROM FactRide GROUP BY start_hour ORDER BY COUNT (*)")
    df = pd.read_sql(query, engine)
    df_html = df.to_html ()
    return df_html

def number_of_ride_by_hour_with_weather ():
    query = text("SELECT r.start_hour, COUNT (r.ride_id) FROM FactRide r join DimWeather w ON r.weather_key = w.weather_key WHERE precipitation_probability < 20 GROUP BY r.start_hour ORDER BY COUNT (r.ride_id)")
    df = pd.read_sql(query, engine)
    df_html2 = df.to_html ()
    return df_html2

def number_of_ride_by_user ():
    query = text("SELECT member_casual AS [User], COUNT (*) AS [Number of Ride] FROM FactRide GROUP BY member_casual")
    df = pd.read_sql(query, engine)
    df_html3 = df.to_html ()
    return df_html3

def ride_duration_by_user ():
    query = text("SELECT member_casual AS [User], SUM (duration_sec / 3600) AS [Ride duration] FROM FactRide GROUP BY member_casual")
    df = pd.read_sql(query, engine)
    df_html4 = df.to_html ()
    return df_html4

def average_ride_by_hour ():
    query = text("SELECT ROUND (CAST(COUNT(*) AS FLOAT) / COUNT(DISTINCT DATEADD(hour, DATEDIFF(hour, 0, start_hour), 0)),2) AS avg_rides_per_hour FROM FactRide")
    with engine.connect() as conn:
        avg_ride_by_hour = conn.execute(query).scalar()
    return avg_ride_by_hour

def nb_of_empty_station ():
    query = text("SELECT COUNT (*) AS avg_s_empty FROM FactStationState WHERE is_empty = 1")
    with engine.connect() as conn:
        empty_station = conn.execute(query).scalar()
    return empty_station

def average_time_being_empty ():
    query = text("SELECT AVG(empty_minutes) AS avg_empty_minutes FROM (SELECT station_state_id, SUM(CASE WHEN bikes_available = 0 THEN 15 ELSE 0 END) AS empty_minutes FROM FactStationState GROUP BY station_state_id) t")
    with engine.connect() as conn:
        avg_time_being_empty = conn.execute(query).scalar()
    return avg_time_being_empty

def nb_incidents ():
    query = text("SELECT COUNT (*) FROM FactIncident")
    with engine.connect() as conn:
        nb_in = conn.execute(query).scalar()
    return nb_in

def total_distance_ridden():
    query = text("SELECT SUM(distance_km) FROM FactRide")
    with engine.connect() as conn:
        total_km = conn.execute(query).scalar()
    return total_km

def co2_avoided():
    query = text("SELECT SUM(distance_km) * 0.12 FROM FactRide")
    with engine.connect() as conn:
        co2_kg = conn.execute(query).scalar()
    return co2_kg