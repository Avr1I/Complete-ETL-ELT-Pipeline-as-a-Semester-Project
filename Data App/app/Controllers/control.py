
from flask import Blueprint, render_template,request
bp = Blueprint ("main", __name__)
from app.Model.model import number_of_ride_by_hour, number_of_ride_by_hour_with_weather, number_of_ride_by_user, ride_duration_by_user, average_ride_by_hour, nb_of_empty_station, average_time_being_empty, nb_incidents, total_distance_ridden, co2_avoided, maintenance_by_breakdown, average_maintenance_duration

@bp.route ('/')
def home ():
    return render_template ("Overview.html")

@bp.route ('/Analysis')
def analysis (): 
    """Get Filter"""
    from_date = request.args.get ("start_date")
    to_date = request.args.get ("end_date")
    weather = request.args.getlist("weather")
    bike_type = request.args.getlist("bike_type")
    incident = request.args.getlist("incident")
    """retrieving data from database"""
    df_html = number_of_ride_by_hour (from_date,to_date,bike_type)
    df_html2 = number_of_ride_by_hour_with_weather (from_date,to_date,weather,bike_type)
    df_html3 = number_of_ride_by_user (from_date,to_date,bike_type)
    df_html4 = ride_duration_by_user (from_date,to_date,bike_type)
    avg_ride_by_hour = average_ride_by_hour (from_date,to_date,bike_type)
    empty_station = nb_of_empty_station (from_date,to_date)
    avg_time_being_empty = average_time_being_empty (from_date,to_date)
    nb_in = nb_incidents (from_date,to_date,incident)
    total_d_ridden = total_distance_ridden (from_date,to_date)
    CO2_avoided = co2_avoided (from_date,to_date)
    df_html5 = maintenance_by_breakdown(from_date, to_date)
    avg_breakdown = average_maintenance_duration (from_date, to_date)
    """Serving data to View"""
    return render_template ("Analysis.html", 
                            df_html = df_html, 
                            df_html2 = df_html2, 
                            df_html3 = df_html3, 
                            df_html4 = df_html4,
                            df_html5 = df_html5, 
                            avg_ride_by_hour = avg_ride_by_hour, 
                            empty_station = empty_station, 
                            avg_time_being_empty = avg_time_being_empty,
                            nb_in = nb_in,
                            total_d_ridden = total_d_ridden,
                            CO2_avoided = CO2_avoided,
                            from_date=from_date,
                            to_date=to_date,
                            weather=weather,
                            bike_type=bike_type,
                            incident=incident,
                            avg_breakdown = avg_breakdown
                            )