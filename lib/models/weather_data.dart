import 'package:flutter/material.dart';

class WeatherData {
  final String cityName;
  final double latitude;
  final double longitude;
  final CurrentWeather current;
  final List<HourlyForecast> hourly;
  final List<DailyForecast> daily;

  WeatherData({
    required this.cityName,
    required this.latitude,
    required this.longitude,
    required this.current,
    required this.hourly,
    required this.daily,
  });

  factory WeatherData.fromJson(Map<String, dynamic> json, String cityName) {
    final currentJson = json['current'];
    final dailyJson = json['daily'];
    final hourlyJson = json['hourly'];

    // Parse Current Weather
    final currentWeather = CurrentWeather(
      tempC: (currentJson['temperature_2m'] as num).toDouble(),
      feelsLikeC: (currentJson['apparent_temperature'] as num).toDouble(),
      humidity: (currentJson['relative_humidity_2m'] as num).toInt(),
      windSpeedKmh: (currentJson['wind_speed_10m'] as num).toDouble(),
      precipitationMm: (currentJson['precipitation'] as num).toDouble(),
      weatherCode: (currentJson['weather_code'] as num).toInt(),
      isDay: (currentJson['is_day'] as num).toInt() == 1,
      sunrise: dailyJson['sunrise'][0] as String,
      sunset: dailyJson['sunset'][0] as String,
      uvIndex: (dailyJson['uv_index_max'][0] as num).toDouble(),
    );

    // Parse Hourly Forecast
    final List<HourlyForecast> hourlyList = [];
    final List<dynamic> hourlyTimes = hourlyJson['time'];
    final List<dynamic> hourlyTemps = hourlyJson['temperature_2m'];
    final List<dynamic> hourlyCodes = hourlyJson['weather_code'];

    // We take the next 24 hourly values
    final currentHourTime = DateTime.now();
    int startIndex = 0;
    for (int i = 0; i < hourlyTimes.length; i++) {
      final dateTime = DateTime.parse(hourlyTimes[i]);
      if (dateTime.year == currentHourTime.year &&
          dateTime.month == currentHourTime.month &&
          dateTime.day == currentHourTime.day &&
          dateTime.hour == currentHourTime.hour) {
        startIndex = i;
        break;
      }
    }

    for (int i = startIndex; i < startIndex + 24 && i < hourlyTimes.length; i++) {
      hourlyList.add(HourlyForecast(
        time: DateTime.parse(hourlyTimes[i]),
        tempC: (hourlyTemps[i] as num).toDouble(),
        weatherCode: (hourlyCodes[i] as num).toInt(),
      ));
    }

    // Parse Daily Forecast (7 Days)
    final List<DailyForecast> dailyList = [];
    final List<dynamic> dailyTimes = dailyJson['time'];
    final List<dynamic> dailyMaxTemps = dailyJson['temperature_2m_max'];
    final List<dynamic> dailyMinTemps = dailyJson['temperature_2m_min'];
    final List<dynamic> dailyCodes = dailyJson['weather_code'];

    for (int i = 0; i < dailyTimes.length; i++) {
      dailyList.add(DailyForecast(
        date: DateTime.parse(dailyTimes[i]),
        maxTempC: (dailyMaxTemps[i] as num).toDouble(),
        minTempC: (dailyMinTemps[i] as num).toDouble(),
        weatherCode: (dailyCodes[i] as num).toInt(),
      ));
    }

    return WeatherData(
      cityName: cityName,
      latitude: (json['latitude'] as num).toDouble(),
      longitude: (json['longitude'] as num).toDouble(),
      current: currentWeather,
      hourly: hourlyList,
      daily: dailyList,
    );
  }
}

class CurrentWeather {
  final double tempC;
  final double feelsLikeC;
  final int humidity;
  final double windSpeedKmh;
  final double precipitationMm;
  final int weatherCode;
  final bool isDay;
  final String sunrise;
  final String sunset;
  final double uvIndex;

  CurrentWeather({
    required this.tempC,
    required this.feelsLikeC,
    required this.humidity,
    required this.windSpeedKmh,
    required this.precipitationMm,
    required this.weatherCode,
    required this.isDay,
    required this.sunrise,
    required this.sunset,
    required this.uvIndex,
  });
}

class HourlyForecast {
  final DateTime time;
  final double tempC;
  final int weatherCode;

  HourlyForecast({
    required this.time,
    required this.tempC,
    required this.weatherCode,
  });
}

class DailyForecast {
  final DateTime date;
  final double maxTempC;
  final double minTempC;
  final int weatherCode;

  DailyForecast({
    required this.date,
    required this.maxTempC,
    required this.minTempC,
    required this.weatherCode,
  });
}

// --- Weather Code Meta Helper ---
class WeatherMeta {
  final String label;
  final IconData icon;
  final List<Color> gradient;

  WeatherMeta({
    required this.label,
    required this.icon,
    required this.gradient,
  });

  factory WeatherMeta.fromCode(int code, bool isDay) {
    switch (code) {
      case 0:
        return WeatherMeta(
          label: "Clear Sky",
          icon: isDay ? Icons.wb_sunny_rounded : Icons.nights_stay_rounded,
          gradient: isDay
              ? [const Color(0xFF0284C7), const Color(0xFF0F172A)]
              : [const Color(0xFF0F172A), const Color(0xFF020617)],
        );
      case 1:
        return WeatherMeta(
          label: "Mainly Clear",
          icon: isDay ? Icons.wb_cloudy_rounded : Icons.nights_stay_rounded,
          gradient: isDay
              ? [const Color(0xFF0369A1), const Color(0xFF0F172A)]
              : [const Color(0xFF0F172A), const Color(0xFF020617)],
        );
      case 2:
        return WeatherMeta(
          label: "Partly Cloudy",
          icon: isDay ? Icons.cloud_queue_rounded : Icons.cloud_queue_rounded,
          gradient: [const Color(0xFF1E293B), const Color(0xFF0F172A)],
        );
      case 3:
        return WeatherMeta(
          label: "Overcast",
          icon: Icons.cloud_rounded,
          gradient: [const Color(0xFF334155), const Color(0xFF0F172A)],
        );
      case 45:
      case 48:
        return WeatherMeta(
          label: "Foggy",
          icon: Icons.blur_on_rounded,
          gradient: [const Color(0xFF475569), const Color(0xFF1E293B)],
        );
      case 51:
      case 53:
      case 55:
        return WeatherMeta(
          label: "Drizzle",
          icon: Icons.grain_rounded,
          gradient: [const Color(0xFF0891B2), const Color(0xFF0F172A)],
        );
      case 56:
      case 57:
        return WeatherMeta(
          label: "Freezing Drizzle",
          icon: Icons.ac_unit_rounded,
          gradient: [const Color(0xFF475569), const Color(0xFF1E293B)],
        );
      case 61:
      case 63:
      case 65:
        return WeatherMeta(
          label: "Rainy",
          icon: Icons.opacity_rounded,
          gradient: [const Color(0xFF0284C7), const Color(0xFF020617)],
        );
      case 66:
      case 67:
        return WeatherMeta(
          label: "Freezing Rain",
          icon: Icons.ac_unit_rounded,
          gradient: [const Color(0xFF334155), const Color(0xFF020617)],
        );
      case 71:
      case 73:
      case 75:
      case 77:
        return WeatherMeta(
          label: "Snowy",
          icon: Icons.ac_unit_rounded,
          gradient: [const Color(0xFF475569), const Color(0xFF1E293B)],
        );
      case 80:
      case 81:
      case 82:
        return WeatherMeta(
          label: "Showers",
          icon: Icons.umbrella_rounded,
          gradient: [const Color(0xFF0284C7), const Color(0xFF0F172A)],
        );
      case 85:
      case 86:
        return WeatherMeta(
          label: "Snow Showers",
          icon: Icons.ac_unit_rounded,
          gradient: [const Color(0xFF334155), const Color(0xFF1E293B)],
        );
      case 95:
      case 96:
      case 99:
        return WeatherMeta(
          label: "Thunderstorm",
          icon: Icons.thunderstorm_rounded,
          gradient: [const Color(0xFF6B21A8), const Color(0xFF090D16)],
        );
      default:
        return WeatherMeta(
          label: "Cloudy",
          icon: Icons.cloud_rounded,
          gradient: [const Color(0xFF1E293B), const Color(0xFF0F172A)],
        );
    }
  }
}
