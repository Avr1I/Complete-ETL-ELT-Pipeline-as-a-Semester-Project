from flask import Flask
from app.Controllers.control import bp

app = Flask (__name__)
app.register_blueprint (bp)
def create_app ():
    return app