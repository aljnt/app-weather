import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:geolocator/geolocator.dart';
import '../models/weather_data.dart';

class WeatherService {
  // Fetch weather forecast from Open-Meteo
  Future<WeatherData> fetchWeather(double lat, double lon, String cityName) async {
    final url = Uri.parse(
      'https://api.open-meteo.com/v1/forecast'
      '?latitude=$lat'
      '&longitude=$lon'
      '&current=temperature_2m,relative_humidity_2m,apparent_temperature,is_day,precipitation,rain,showers,snowfall,weather_code,wind_speed_10m'
      '&hourly=temperature_2m,relative_humidity_2m,weather_code,wind_speed_10m'
      '&daily=weather_code,temperature_2m_max,temperature_2m_min,sunrise,sunset,uv_index_max'
      '&timezone=auto'
    );

    final response = await http.get(url);

    if (response.statusCode == 200) {
      final json = jsonDecode(response.body);
      return WeatherData.fromJson(json, cityName);
    } else {
      throw Exception('Failed to load weather data');
    }
  }

  // Fetch city suggestions for autocomplete from Open-Meteo Geocoding
  Future<List<Map<String, dynamic>>> searchCities(String query) async {
    if (query.trim().isEmpty) return [];

    final url = Uri.parse(
      'https://geocoding-api.open-meteo.com/v1/search'
      '?name=${Uri.encodeComponent(query)}'
      '&count=5'
      '&language=en'
      '&format=json'
    );

    final response = await http.get(url);

    if (response.statusCode == 200) {
      final json = jsonDecode(response.body);
      if (json['results'] != null) {
        return List<Map<String, dynamic>>.from(json['results']);
      }
      return [];
    } else {
      throw Exception('Failed to search cities');
    }
  }

  // Fetch current GPS location coordinates
  Future<Position> getCurrentLocation() async {
    bool serviceEnabled;
    LocationPermission permission;

    serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      throw Exception('Location services are disabled.');
    }

    permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        throw Exception('Location permissions are denied');
      }
    }

    if (permission == LocationPermission.deniedForever) {
      throw Exception(
          'Location permissions are permanently denied, we cannot request permissions.');
    }

    return await Geolocator.getCurrentPosition(
      desiredAccuracy: LocationAccuracy.low,
    );
  }

  // Reverse geocodes coordinates to a human-readable city name
  Future<String> getCityNameFromCoords(double lat, double lon) async {
    final url = Uri.parse(
      'https://nominatim.openstreetmap.org/reverse'
      '?lat=$lat'
      '&lon=$lon'
      '&format=json'
      '&accept-language=en'
    );

    try {
      final response = await http.get(
        url,
        headers: {'User-Agent': 'AuraWeatherFlutterApp/1.0'},
      );
      if (response.statusCode == 200) {
        final json = jsonDecode(response.body);
        if (json['address'] != null) {
          final address = json['address'];
          return address['city'] ??
              address['town'] ??
              address['village'] ??
              address['suburb'] ??
              address['county'] ??
              address['country'] ??
              'Location ($lat, $lon)';
        }
      }
    } catch (e) {
      // Fallback if network or parser fail
      print('Reverse geocoding failed: $e');
    }
    return 'Location (${lat.toStringAsFixed(2)}, ${lon.toStringAsFixed(2)})';
  }
}
