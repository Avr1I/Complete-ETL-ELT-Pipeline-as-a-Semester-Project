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

def to_key(d):
    return int(d.replace("-", ""))   # "2024-01-31" -> 20240131


# ---------- petites fonctions pour construire les filtres ----------

WEATHER = {
    "rain_high": "w.precipitation_probability > 75",
    "rain_mid":  "w.precipitation_probability BETWEEN 20 AND 75",
    "rain_low":  "w.precipitation_probability < 20",
    "temp_low":  "w.temperature_2m < 20",
    "temp_high": "w.temperature_2m > 20",
    "wind_low":  "w.wind_speed_10m < 20",
    "wind_high": "w.wind_speed_10m > 20",
}

def date_filter(column, from_date, to_date, params):
    if from_date and to_date:
        params["d1"] = to_key(from_date)
        params["d2"] = to_key(to_date)
        return " AND " + column + " BETWEEN :d1 AND :d2"
    return ""

def list_filter(column, values, name, params):
    if not values:
        return ""
    names = []
    for i, v in enumerate(values):
        params[name + str(i)] = v
        names.append(":" + name + str(i))
    return " AND REPLACE(" + column + ", '\"', '') IN (" + ",".join(names) + ")"

def weather_filter(weather):
    conds = [WEATHER[w] for w in weather if w in WEATHER]
    if conds:
        return " AND (" + " OR ".join(conds) + ")"
    return ""

def get_table(sql, params):
    df = pd.read_sql(text(sql), engine, params=params)
    return df.to_html()

def get_value(sql, params):
    with engine.connect() as conn:
        return conn.execute(text(sql), params).scalar()


# ---------- trajets ----------

def number_of_ride_by_hour(from_date, to_date, bike_type):
    params = {}
    sql = "SELECT start_hour, COUNT (*) AS [Number of Ride] FROM FactRide WHERE 1=1"
    sql += date_filter("start_date_key", from_date, to_date, params)
    sql += list_filter("rideable_type", bike_type, "b", params)
    sql += " GROUP BY start_hour ORDER BY COUNT (*)"
    return get_table(sql, params)

def number_of_ride_by_hour_with_weather(from_date, to_date, weather, bike_type):
    params = {}
    sql = "SELECT r.start_hour, COUNT (r.ride_id) AS [Number of Ride] FROM FactRide r JOIN DimWeather w ON r.weather_key = w.weather_key WHERE 1=1"
    sql += date_filter("r.start_date_key", from_date, to_date, params)
    sql += list_filter("r.rideable_type", bike_type, "b", params)
    sql += weather_filter(weather)
    sql += " GROUP BY r.start_hour ORDER BY COUNT (r.ride_id)"
    return get_table(sql, params)

def number_of_ride_by_user(from_date, to_date, bike_type):
    params = {}
    sql = "SELECT member_casual AS [User], COUNT (*) AS [Number of Ride] FROM FactRide WHERE 1=1"
    sql += date_filter("start_date_key", from_date, to_date, params)
    sql += list_filter("rideable_type", bike_type, "b", params)
    sql += " GROUP BY member_casual"
    return get_table(sql, params)

def ride_duration_by_user(from_date, to_date, bike_type):
    params = {}
    sql = "SELECT member_casual AS [User], SUM (duration_sec / 3600.0) AS [Ride duration] FROM FactRide WHERE 1=1"
    sql += date_filter("start_date_key", from_date, to_date, params)
    sql += list_filter("rideable_type", bike_type, "b", params)
    sql += " GROUP BY member_casual"
    return get_table(sql, params)

def average_ride_by_hour(from_date, to_date, bike_type):
    params = {}
    sql = "SELECT ROUND (CAST(COUNT(*) AS FLOAT) / NULLIF(COUNT(DISTINCT start_date_key * 100 + start_hour), 0), 2) FROM FactRide WHERE 1=1"
    sql += date_filter("start_date_key", from_date, to_date, params)
    sql += list_filter("rideable_type", bike_type, "b", params)
    return get_value(sql, params)

def total_distance_ridden(from_date, to_date):
    params = {}
    sql = "SELECT SUM(distance_km) FROM FactRide WHERE 1=1"
    sql += date_filter("start_date_key", from_date, to_date, params)
    return get_value(sql, params)

def co2_avoided(from_date, to_date):
    params = {}
    sql = "SELECT SUM(distance_km) * 0.12 FROM FactRide WHERE 1=1"
    sql += date_filter("start_date_key", from_date, to_date, params)
    return get_value(sql, params)


# ---------- stations ----------

def nb_of_empty_station(from_date, to_date):
    params = {}
    sql = "SELECT COUNT (*) FROM FactStationState WHERE is_empty = 1"
    sql += date_filter("date_key", from_date, to_date, params)
    return get_value(sql, params)

def average_time_being_empty(from_date, to_date):
    params = {}
    sql = "SELECT AVG(empty_minutes) FROM (SELECT station_id, SUM(CASE WHEN bikes_available = 0 THEN 15 ELSE 0 END) AS empty_minutes FROM FactStationState WHERE 1=1"
    sql += date_filter("date_key", from_date, to_date, params)
    sql += " GROUP BY station_id) t"
    return get_value(sql, params)


# ---------- incidents ----------

def nb_incidents(from_date, to_date, incident):
    params = {}
    sql = "SELECT COUNT (*) FROM FactIncident WHERE 1=1"
    sql += date_filter("date_key", from_date, to_date, params)
    sql += list_filter("msg", incident, "i", params)
    return get_value(sql, params)

def maintenance_by_breakdown(from_date, to_date):
    params = {}
    sql = "SELECT panne AS [Breakdown], COUNT (*) AS [Number], ROUND(AVG(duree_h), 2) AS [Average duration (h)], ROUND(SUM(duree_h), 2) AS [Total duration (h)] FROM FactMaintenance WHERE 1=1"
    sql += date_filter("date_key", from_date, to_date, params)
    sql += " GROUP BY panne ORDER BY COUNT (*) DESC"
    return get_table(sql, params)

def average_maintenance_duration(from_date, to_date):
    params = {}
    sql = "SELECT ROUND(AVG(duree_h), 2) FROM FactMaintenance WHERE 1=1"
    sql += date_filter("date_key", from_date, to_date, params)
    return get_value(sql, params)
query = text("SELECT rideable_type, COUNT(*) AS nb FROM FactRide GROUP BY rideable_type")
print(pd.read_sql(query, engine))