import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:thurn_weather/models/weather.dart';
import 'package:thurn_weather/models/forcast.dart';

class WeatherService {
  final String apiKey = '0b5f5694ba0c3a85f3330d9038e745a9'; //
  final String baseUrl = 'https://api.openweathermap.org/data/2.5';

  Future<Weather> getCurrentWeather(String city) async {
    final url = Uri.parse(
      '$baseUrl/weather?q=$city&appid=$apiKey&units=metric',
    );
    final response = await http.get(url);

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      return Weather.fromJson(data);
    } else {
      throw Exception('Failed to fetch weather data');
    }
  }

  Future<List<Forecast>> get5DayForecast(String city) async {
    final url = Uri.parse(
      '$baseUrl/forecast?q=$city&appid=$apiKey&units=metric',
    );
    final response = await http.get(url);

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      final List list = data['list'];
      return list.map((item) => Forecast.fromJson(item)).toList();
    } else {
      throw Exception('Failed to fetch forecast data');
    }
  }
}
