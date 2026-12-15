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