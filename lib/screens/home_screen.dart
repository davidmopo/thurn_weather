import 'package:flutter/material.dart';
import 'package:thurn_weather/models/weather.dart';
import 'package:thurn_weather/models/forecast.dart';
import 'package:thurn_weather/services/weather_service.dart';
import 'package:geolocator/geolocator.dart';
import 'package:weather_icons/weather_icons.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final WeatherService _service = WeatherService();
  late Future<Weather> _weather;
  late Future<List<Forecast>> _forecast;
  String _city = "Lagos";
  bool _loading = false;
  String _error = "";

  @override void initState() { super.initState(); _load(); }

  void _load() async {
    setState(() => _loading = true);
    try {
      _weather = _service.getCurrentWeather(_city);
      _forecast = _service.get5DayForecast(_city);
    } catch (e) { _error = e.toString(); }
    setState(() => _loading = false);
  }

  Future<void> _locate() async {
    bool ok = await Geolocator.isLocationServiceEnabled();
    if (!ok) { setState(() => _error = "Location off"); return; }

    var p = await Geolocator.checkPermission();
    if (p == LocationPermission.denied) p = await Geolocator.requestPermission();
    if (p != LocationPermission.whileInUse && p != LocationPermission.always) {
      setState(() => _error = "Permission denied"); return;
    }

    setState(() => _loading = true);
    try {
      Position pos = await Geolocator.getCurrentPosition();
      _weather = _service.getCurrentWeatherByLocation(pos.latitude, pos.longitude);
      _forecast = _service.get5DayForecastByLocation(pos.latitude, pos.longitude);
    } catch (e) { _error = e.toString(); }
    setState(() => _loading = false);
  }

  String _day(DateTime d) {
    final now = DateTime.now(); final today = DateTime(now.year, now.month, now.day);
    final tomorrow = today.add(const Duration(days: 1));
    final dd = DateTime(d.year, d.month, d.day);
    if (dd == today) return "Today";
    if (dd == tomorrow) return "Tomorrow";
    return "${dd.day}/${dd.month}";
  }

  IconData _icon(String code) {
    final c = code.substring(0, 2);
    switch (c) {
      case '01': return WeatherIcons.clear;
      case '02': return WeatherIcons.cloud;
      case '03': case '04': return WeatherIcons.cloudy;
      case '09': case '10': return WeatherIcons.rain;
      case '11': return WeatherIcons.thunderstorm;
      case '13': return WeatherIcons.snow;
      case '50': return WeatherIcons.fog;
      default: return WeatherIcons.na;
    }
  }

  List<Forecast> _daily(List<Forecast> all) {
    Map<String, Forecast> map = {};
    for (var f in all) {
      final key = '${f.date.year}-${f.date.month}-${f.date.day}';
      if (!map.containsKey(key) || f.date.hour == 12) map[key] = f;
    }
    return map.values.toList()..sort((a, b) => a.date.compareTo(b.date));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Thurn Weather"), centerTitle: true),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error.isNotEmpty
              ? Center(child: Text(_error, style: const TextStyle(color: Colors.red)))
              : Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(children: [
                    Row(children: [
                      Expanded(
                        child: TextField(
                          decoration: const InputDecoration(hintText: "City", border: OutlineInputBorder()),
                          onSubmitted: (v) { _city = v.trim(); if (v.isNotEmpty) _load(); },
                        ),
                      ),
                      IconButton(icon: const Icon(Icons.search), onPressed: _load),
                      IconButton(icon: const Icon(Icons.my_location), onPressed: _locate),
                    ]),
                    const SizedBox(height: 20),
                    Expanded(
                      flex: 2,
                      child: FutureBuilder<Weather>(
                        future: _weather,
                        builder: (c, s) {
                          if (s.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
                          if (s.hasError) return Text("Error: ${s.error}");
                          if (!s.hasData) return const Text("No data");
                          final w = s.data!;
                          return Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                            Text(w.cityName, style: const TextStyle(fontSize: 32, fontWeight(fontWeight: FontWeight.bold)),
                            Icon(_icon(w.icon), size: 60),
                            Text("${w.temperature.round()}°C", style: const TextStyle(fontSize: 48)),
                            Text(w.description, style: const TextStyle(fontSize: 20, fontStyle: FontStyle.italic)),
                          ]);
                        },
                      ),
                    ),
                    const SizedBox(height: 20),
                    Expanded(
                      child: FutureBuilder<List<Forecast>>(
                        future: _forecast,
                        builder: (c, s) {
                          if (s.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
                          if (s.hasError) return Text("Error: ${s.error}");
                          if (!s.hasData) return const Text("No forecast");
                          final daily = _daily(s.data!);
                          return ListView.builder(
                            scrollDirection: Axis.horizontal,
                            itemCount: daily.length,
                            itemBuilder: (c, i) {
                              final f = daily[i];
                              return Card(
                                child: Padding(
                                  padding: const EdgeInsets.all(12),
                                  child: Column(children: [
                                    Text(_day(f.date), style: const TextStyle(fontWeight: FontWeight.bold)),
                                    Icon(_icon(f.icon), size: 30),
                                    Text("${f.temperature.round()}°C"),
                                    Text(f.description, style: const TextStyle(fontSize: 12)),
                                  ]),
                                ),
                              );
                            },
                          );
                        },
                      ),
                    ),
                  ])),
    );
  }
}