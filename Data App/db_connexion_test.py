from app.Model.model import engine
with engine.connect() as conn:
    print("Connexion OK")