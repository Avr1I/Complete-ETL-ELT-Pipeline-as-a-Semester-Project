from sqlalchemy import create_engine, text
import urllib.parse

SERVER = r"localhost"     
DATABASE = "dw"
DRIVER = "ODBC Driver 17 for SQL Server" 

params = urllib.parse.quote_plus(
    f"DRIVER={{{DRIVER}}};SERVER={SERVER};DATABASE={DATABASE};"
    "Trusted_Connection=yes;TrustServerCertificate=yes;"
)

engine = create_engine(f"mssql+pyodbc:///?odbc_connect={params}")
