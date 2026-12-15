
from flask import Blueprint, render_template
bp = Blueprint ("main", __name__)
from app.Model.model import number_of_ride_by_hour, number_of_ride_by_hour_with_weather, number_of_ride_by_user, ride_duration_by_user

@bp.route ('/')
def home ():
    return render_template ("Overview.html")

@bp.route ('/Analysis')
def analysis (): 
    df_html = number_of_ride_by_hour ()
    df_html2 = number_of_ride_by_hour_with_weather ()
    df_html3 = number_of_ride_by_user ()
    df_html4 = ride_duration_by_user ()
    return render_template ("Analysis.html", df_html = df_html, df_html2 = df_html2, df_html3 = df_html3, df_html4 = df_html4)