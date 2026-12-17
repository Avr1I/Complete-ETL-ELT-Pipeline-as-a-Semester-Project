
from flask import Blueprint, render_template
bp = Blueprint ("main", __name__)
from app.Model.model import number_of_ride_by_hour, number_of_ride_by_hour_with_weather, number_of_ride_by_user, ride_duration_by_user, average_ride_by_hour, nb_of_empty_station, average_time_being_empty, nb_incidents, total_distance_ridden, co2_avoided

@bp.route ('/')
def home ():
    return render_template ("Overview.html")

@bp.route ('/Analysis')
def analysis (): 
    df_html = number_of_ride_by_hour ()
    df_html2 = number_of_ride_by_hour_with_weather ()
    df_html3 = number_of_ride_by_user ()
    df_html4 = ride_duration_by_user ()
    avg_ride_by_hour = average_ride_by_hour ()
    empty_station = nb_of_empty_station ()
    avg_time_being_empty = average_time_being_empty ()
    nb_in = nb_incidents ()
    total_d_ridden = total_distance_ridden ()
    CO2_avoided = co2_avoided ()
    return render_template ("Analysis.html", 
                            df_html = df_html, 
                            df_html2 = df_html2, 
                            df_html3 = df_html3, 
                            df_html4 = df_html4, 
                            avg_ride_by_hour = avg_ride_by_hour, 
                            empty_station = empty_station, 
                            avg_time_being_empty = avg_time_being_empty,
                            nb_in = nb_in,
                            total_d_ridden = total_d_ridden,
                            CO2_avoided = CO2_avoided
                            )