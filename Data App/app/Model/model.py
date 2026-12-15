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
    query = text("SELECT start_hour, COUNT (*) FROM FactRide GROUP BY start_hour ORDER BY start_hour ")
    return pd.read_sql(query, engine)