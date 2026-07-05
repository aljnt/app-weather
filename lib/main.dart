import 'dart:async';
import 'package:flutter/material.dart';
import 'dart:ui';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'models/weather_data.dart';
import 'services/weather_service.dart';

void main() {
  runApp(const AuraWeatherApp());
}

class AuraWeatherApp extends StatelessWidget {
  const AuraWeatherApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Aura Weather',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        useMaterial3: true,
        textTheme: GoogleFonts.plusJakartaSansTextTheme(
          ThemeData.dark().textTheme,
        ),
      ),
      home: const WeatherDashboardScreen(),
    );
  }
}

class WeatherDashboardScreen extends StatefulWidget {
  const WeatherDashboardScreen({super.key});

  @override
  State<WeatherDashboardScreen> createState() => _WeatherDashboardScreenState();
}

class _WeatherDashboardScreenState extends State<WeatherDashboardScreen> {
  final WeatherService _weatherService = WeatherService();
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();

  bool _isLoading = true;
  String _errorMessage = '';
  WeatherData? _weatherData;

  // State variables
  String _currentUnit = 'C'; // 'C' or 'F'
  String _activeCityName = 'London';
  double _activeLat = 51.5074;
  double _activeLon = -0.1278;

  List<Map<String, dynamic>> _suggestions = [];
  Timer? _debounceTimer;
  bool _showSuggestions = false;

  @override
  void initState() {
    super.initState();
    _fetchWeather();
    _searchController.addListener(_onSearchChanged);
  }

  @override
  void dispose() {
    _searchController.removeListener(_onSearchChanged);
    _searchController.dispose();
    _searchFocusNode.dispose();
    _debounceTimer?.cancel();
    super.dispose();
  }

  // Handle autocomplete input changes
  void _onSearchChanged() {
    if (_debounceTimer?.isActive ?? false) _debounceTimer!.cancel();
    _debounceTimer = Timer(const Duration(milliseconds: 300), () async {
      final query = _searchController.text;
      if (query.length >= 2) {
        try {
          final results = await _weatherService.searchCities(query);
          setState(() {
            _suggestions = results;
            _showSuggestions = true;
          });
        } catch (e) {
          debugPrint('Suggestions lookup error: $e');
        }
      } else {
        setState(() {
          _suggestions = [];
          _showSuggestions = false;
        });
      }
    });
  }

  // Fetch Weather
  Future<void> _fetchWeather() async {
    setState(() {
      _isLoading = true;
      _errorMessage = '';
    });
    try {
      final data = await _weatherService.fetchWeather(_activeLat, _activeLon, _activeCityName);
      setState(() {
        _weatherData = data;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _errorMessage = 'Could not load weather. Please check connection.';
        _isLoading = false;
      });
    }
  }

  // Trigger GPS locator
  Future<void> _getCurrentLocation() async {
    setState(() {
      _isLoading = true;
      _errorMessage = '';
    });
    try {
      final position = await _weatherService.getCurrentLocation();
      final cityName = await _weatherService.getCityNameFromCoords(position.latitude, position.longitude);

      setState(() {
        _activeLat = position.latitude;
        _activeLon = position.longitude;
        _activeCityName = cityName;
      });
      await _fetchWeather();
    } catch (e) {
      setState(() {
        _errorMessage = e.toString().replaceAll('Exception: ', '');
        _isLoading = false;
      });
    }
  }

  // Temperature convert
  double _convertTemp(double tempC) {
    if (_currentUnit == 'F') {
      return (tempC * 9 / 5) + 32;
    }
    return tempC;
  }

  String _formatTemp(double tempC) {
    return '${_convertTemp(tempC).round()}°';
  }

  // Sunrise/Sunset formatting
  String _formatTimeString(String isoTimeStr) {
    try {
      final dateTime = DateTime.parse(isoTimeStr);
      return DateFormat('hh:mm a').format(dateTime);
    } catch (e) {
      return '';
    }
  }

  // Feel descriptions
  String _getFeelsLikeDesc(double rawC) {
    if (rawC >= 30) return "Feels very hot";
    if (rawC >= 22) return "Feels warm";
    if (rawC >= 13) return "Feels comfortable";
    if (rawC >= 0) return "Feels cool";
    return "Feels freezing cold";
  }

  @override
  Widget build(BuildContext context) {
    // Determine dynamic theme gradients based on active weather state
    final isDay = _weatherData?.current.isDay ?? true;
    final weatherCode = _weatherData?.current.weatherCode ?? 0;
    final weatherMeta = WeatherMeta.fromCode(weatherCode, isDay);

    return Scaffold(
      body: Stack(
        children: [
          // 1. Dynamic Gradient Background
          AnimatedContainer(
            duration: const Duration(seconds: 1),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: weatherMeta.gradient,
              ),
            ),
          ),

          // Background soft glowing orbs (Visual Ambience)
          Positioned(
            top: -100,
            right: -100,
            child: Container(
              width: 300,
              height: 300,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withOpacity(0.05),
              ),
            ),
          ),

          // 2. Main content
          SafeArea(
            child: Column(
              children: [
                // Header (Search & Controls)
                _buildHeader(context),

                Expanded(
                  child: Stack(
                    children: [
                      // Loading State
                      if (_isLoading)
                        const Center(
                          child: CircularProgressIndicator(
                            color: Colors.white,
                          ),
                        )
                      // Error State
                      else if (_errorMessage.isNotEmpty)
                        Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(Icons.error_outline_rounded, size: 64, color: Colors.redAccent),
                              const SizedBox(height: 16),
                              Text(_errorMessage, style: const TextStyle(fontSize: 16, color: Colors.white70)),
                              const SizedBox(height: 24),
                              ElevatedButton(
                                onPressed: _fetchWeather,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.white24,
                                  foregroundColor: Colors.white,
                                ),
                                child: const Text("Retry"),
                              )
                            ],
                          ),
                        )
                      // Weather Details Dashboard
                      else if (_weatherData != null)
                        RefreshIndicator(
                          onRefresh: _fetchWeather,
                          color: Colors.black,
                          backgroundColor: Colors.white,
                          child: SingleChildScrollView(
                            physics: const AlwaysScrollableScrollPhysics(),
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _buildCurrentWeatherCard(weatherMeta),
                                const SizedBox(height: 20),
                                _buildHourlyForecastSection(),
                                const SizedBox(height: 20),
                                _buildDailyForecastSection(),
                                const SizedBox(height: 20),
                                _buildHighlightsSection(),
                                const SizedBox(height: 40),
                                _buildFooter(),
                              ],
                            ),
                          ),
                        ),

                      // Autocomplete Suggestion Overlay List
                      if (_showSuggestions && _suggestions.isNotEmpty)
                        Positioned(
                          top: 0,
                          left: 16,
                          right: 16,
                          child: _buildSuggestionsCard(),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // --- Widget: Header ---
  Widget _buildHeader(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Row(
        children: [
          // App Brand Label
          Row(
            children: [
              Icon(Icons.cloud_sync_rounded, color: Colors.white.withOpacity(0.9), size: 28),
              const SizedBox(width: 8),
              Text(
                "Aura",
                style: GoogleFonts.plusJakartaSans(
                  fontWeight: FontWeight.w800,
                  fontSize: 20,
                  color: Colors.white,
                ),
              ),
              Text(
                "Weather",
                style: GoogleFonts.plusJakartaSans(
                  fontWeight: FontWeight.w300,
                  fontSize: 20,
                  color: Colors.white70,
                ),
              ),
            ],
          ),
          const Spacer(),

          // Search Icon Button
          IconButton(
            icon: const Icon(Icons.search_rounded, color: Colors.white),
            onPressed: () {
              _showSearchDialog(context);
            },
          ),

          // Geolocation Pin Button
          IconButton(
            icon: const Icon(Icons.my_location_rounded, color: Colors.white),
            onPressed: _getCurrentLocation,
          ),

          // Unit Switcher Toggle
          GestureDetector(
            onTap: () {
              setState(() {
                _currentUnit = _currentUnit == 'C' ? 'F' : 'C';
              });
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.white10,
                border: Border.all(color: Colors.white24),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                '°$_currentUnit',
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // --- Search Dialog ---
  void _showSearchDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return Dialog(
              backgroundColor: Colors.transparent,
              insetPadding: const EdgeInsets.all(16),
              child: _GlassContainer(
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.search_rounded),
                          const SizedBox(width: 12),
                          Expanded(
                            child: TextField(
                              controller: _searchController,
                              focusNode: _searchFocusNode,
                              autofocus: true,
                              decoration: const InputDecoration(
                                hintText: "Search city...",
                                border: InputBorder.none,
                              ),
                              onChanged: (val) {
                                Future.delayed(const Duration(milliseconds: 310), () {
                                  if (context.mounted) {
                                    setDialogState(() {});
                                  }
                                });
                              },
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.close_rounded),
                            onPressed: () {
                              _searchController.clear();
                              Navigator.pop(context);
                            },
                          )
                        ],
                      ),
                      if (_searchController.text.isNotEmpty && _suggestions.isNotEmpty) ...[
                        const Divider(color: Colors.white12),
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxHeight: 250),
                          child: ListView.builder(
                            shrinkWrap: true,
                            itemCount: _suggestions.length,
                            itemBuilder: (context, index) {
                              final city = _suggestions[index];
                              final stateStr = city['admin1'] != null ? ', ${city['admin1']}' : '';
                              final countryStr = city['country'] != null ? ', ${city['country']}' : '';
                              return ListTile(
                                title: Text(city['name'] ?? '', style: const TextStyle(fontWeight: FontWeight.bold)),
                                subtitle: Text('$stateStr$countryStr', style: const TextStyle(fontSize: 12, color: Colors.white60)),
                                contentPadding: EdgeInsets.zero,
                                onTap: () {
                                  setState(() {
                                    _activeCityName = city['name'];
                                    _activeLat = city['latitude'];
                                    _activeLon = city['longitude'];
                                    _showSuggestions = false;
                                  });
                                  _searchController.clear();
                                  Navigator.pop(context);
                                  _fetchWeather();
                                },
                              );
                            },
                          ),
                        )
                      ] else if (_searchController.text.length >= 2 && _suggestions.isEmpty) ...[
                        const Divider(color: Colors.white12),
                        Padding(
                          padding: const EdgeInsets.all(8.0),
                          child: Text("No cities found", style: TextStyle(color: Colors.white.withOpacity(0.55))),
                        )
                      ]
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  // --- Suggestion Box ---
  Widget _buildSuggestionsCard() {
    return _GlassContainer(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxHeight: 250),
        child: ListView.builder(
          shrinkWrap: true,
          padding: EdgeInsets.zero,
          itemCount: _suggestions.length,
          itemBuilder: (context, index) {
            final city = _suggestions[index];
            final stateStr = city['admin1'] != null ? ', ${city['admin1']}' : '';
            final countryStr = city['country'] != null ? ', ${city['country']}' : '';
            return ListTile(
              title: Text(city['name'] ?? '', style: const TextStyle(fontWeight: FontWeight.bold)),
              subtitle: Text('$stateStr$countryStr', style: const TextStyle(fontSize: 12, color: Colors.white60)),
              onTap: () {
                setState(() {
                  _activeCityName = city['name'];
                  _activeLat = city['latitude'];
                  _activeLon = city['longitude'];
                  _showSuggestions = false;
                });
                _searchController.clear();
                _fetchWeather();
              },
            );
          },
        ),
      ),
    );
  }

  // --- Widget: Main Weather Card ---
  Widget _buildCurrentWeatherCard(WeatherMeta meta) {
    final current = _weatherData!.current;

    return _GlassContainer(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _weatherData!.cityName,
                      style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800, letterSpacing: -0.5),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      DateFormat('EEEE, MMM d').format(DateTime.now()),
                      style: const TextStyle(fontSize: 14, color: Colors.white60, fontWeight: FontWeight.w500),
                    ),
                  ],
                ),
                Icon(
                  meta.icon,
                  size: 56,
                  color: Colors.white.withOpacity(0.9),
                ),
              ],
            ),
            const SizedBox(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${_convertTemp(current.tempC).round()}',
                      style: const TextStyle(fontSize: 84, fontWeight: FontWeight.w800, letterSpacing: -4, height: 1),
                    ),
                    Text(
                      '°',
                      style: TextStyle(fontSize: 36, fontWeight: FontWeight.w300, color: Colors.white.withOpacity(0.6)),
                    ),
                  ],
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      meta.label,
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'H: ${_formatTemp(_weatherData!.daily[0].maxTempC)}  L: ${_formatTemp(_weatherData!.daily[0].minTempC)}',
                      style: const TextStyle(fontSize: 14, color: Colors.white70, fontWeight: FontWeight.w500),
                    ),
                  ],
                )
              ],
            )
          ],
        ),
      ),
    );
  }

  // --- Widget: Hourly Scrollable list ---
  Widget _buildHourlyForecastSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.only(left: 4.0, bottom: 12),
          child: Text("Hourly Forecast", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        ),
        SizedBox(
          height: 110,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            itemCount: _weatherData!.hourly.length,
            itemBuilder: (context, index) {
              final hr = _weatherData!.hourly[index];
              final hrHour = hr.time.hour;
              final isHrDay = hrHour >= 6 && hrHour < 19;
              final hrMeta = WeatherMeta.fromCode(hr.weatherCode, isHrDay);
              final timeLabel = DateFormat('h a').format(hr.time);

              return Container(
                width: 68,
                margin: const EdgeInsets.only(right: 12),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.04),
                  border: Border.all(color: Colors.white.withOpacity(0.05)),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(timeLabel, style: TextStyle(fontSize: 11, color: Colors.white.withOpacity(0.55), fontWeight: FontWeight.w500)),
                      Icon(hrMeta.icon, size: 22, color: Colors.white.withOpacity(0.9)),
                      Text(_formatTemp(hr.tempC), style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
                    ],
                  ),
                ),
              );
            },
          ),
        )
      ],
    );
  }

  // --- Widget: Daily forecast list ---
  Widget _buildDailyForecastSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.only(left: 4.0, bottom: 12),
          child: Text("7-Day Forecast", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        ),
        _GlassContainer(
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              padding: EdgeInsets.zero,
              itemCount: _weatherData!.daily.length,
              itemBuilder: (context, index) {
                final day = _weatherData!.daily[index];
                final isDayToday = index == 0;
                final dayName = isDayToday ? 'Today' : DateFormat('EEE').format(day.date);
                final dayMeta = WeatherMeta.fromCode(day.weatherCode, true);

                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 10.0),
                  child: Row(
                    children: [
                      Expanded(
                        flex: 2,
                        child: Text(dayName, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                      ),
                      Expanded(
                        flex: 3,
                        child: Row(
                          children: [
                            Icon(dayMeta.icon, size: 20, color: Colors.white.withOpacity(0.8)),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                dayMeta.label,
                                style: const TextStyle(fontSize: 12, color: Colors.white60, fontWeight: FontWeight.w500),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Expanded(
                        flex: 2,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            Text(_formatTemp(day.maxTempC), style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
                            const SizedBox(width: 12),
                            Text(_formatTemp(day.minTempC), style: const TextStyle(fontSize: 14, color: Colors.white60)),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        )
      ],
    );
  }

  // --- Widget: Metric grid highlights ---
  Widget _buildHighlightsSection() {
    final current = _weatherData!.current;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.only(left: 4.0, bottom: 12),
          child: Text("Weather Highlights", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        ),
        GridView.count(
          crossAxisCount: 2,
          crossAxisSpacing: 16,
          mainAxisSpacing: 16,
          shrinkWrap: true,
          childAspectRatio: 1.35,
          physics: const NeverScrollableScrollPhysics(),
          padding: EdgeInsets.zero,
          children: [
            // Feels Like
            _buildHighlightCard(
              title: "Feels Like",
              value: _formatTemp(current.feelsLikeC),
              sub: _getFeelsLikeDesc(current.feelsLikeC),
              icon: Icons.thermostat_rounded,
            ),
            // Humidity
            _buildHighlightCard(
              title: "Humidity",
              value: "${current.humidity}%",
              sub: current.humidity > 70 ? "High moisture" : "Comfortable moisture",
              icon: Icons.opacity_rounded,
            ),
            // Wind Speed
            _buildHighlightCard(
              title: "Wind",
              value: _currentUnit == 'F'
                  ? '${(current.windSpeedKmh * 0.621371).round()} mph'
                  : '${current.windSpeedKmh.round()} km/h',
              sub: current.windSpeedKmh > 20 ? "Moderate breeze" : "Calm wind",
              icon: Icons.air_rounded,
            ),
            // UV Index
            _buildHighlightCard(
              title: "UV Index",
              value: "${current.uvIndex.round()}",
              sub: current.uvIndex >= 6 ? "High risk" : "Low to moderate",
              icon: Icons.wb_sunny_outlined,
            ),
            // Precipitation
            _buildHighlightCard(
              title: "Precipitation",
              value: "${current.precipitationMm} mm",
              sub: current.precipitationMm > 0 ? "Rain expected" : "No rain",
              icon: Icons.umbrella_rounded,
            ),
            // Sun Cycle
            _buildSunCycleCard(),
          ],
        )
      ],
    );
  }

  // Sub Highlight item generator
  Widget _buildHighlightCard({
    required String title,
    required String value,
    required String sub,
    required IconData icon,
  }) {
    return _GlassContainer(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                Icon(icon, size: 16, color: Colors.white60),
                const SizedBox(width: 8),
                Text(
                  title.toUpperCase(),
                  style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: Colors.white.withOpacity(0.55), letterSpacing: 0.5),
                ),
              ],
            ),
            Text(value, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, letterSpacing: -0.5)),
            Text(sub, style: TextStyle(fontSize: 10, color: Colors.white.withOpacity(0.55))),
          ],
        ),
      ),
    );
  }

  Widget _buildSunCycleCard() {
    final current = _weatherData!.current;

    return _GlassContainer(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.wb_twilight_rounded, size: 16, color: Colors.white60),
                const SizedBox(width: 8),
                Text(
                  "SUN CYCLE",
                  style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: Colors.white.withOpacity(0.55), letterSpacing: 0.5),
                ),
              ],
            ),
            const Spacer(),
            Row(
              children: [
                const Icon(Icons.arrow_upward_rounded, size: 14, color: Colors.orangeAccent),
                const SizedBox(width: 6),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text("Sunrise", style: TextStyle(fontSize: 9, color: Colors.white.withOpacity(0.55))),
                    Text(_formatTimeString(current.sunrise), style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
                  ],
                )
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                const Icon(Icons.arrow_downward_rounded, size: 14, color: Colors.deepPurpleAccent),
                const SizedBox(width: 6),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text("Sunset", style: TextStyle(fontSize: 9, color: Colors.white.withOpacity(0.55))),
                    Text(_formatTimeString(current.sunset), style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
                  ],
                )
              ],
            ),
          ],
        ),
      ),
    );
  }

  // --- Widget: Footer ---
  Widget _buildFooter() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            Text(
              "Aura Weather © 2026",
              style: TextStyle(fontSize: 11, color: Colors.white.withOpacity(0.3), fontWeight: FontWeight.w500),
            ),
            const SizedBox(height: 4),
            Text(
              "Powered by Open-Meteo API",
              style: TextStyle(fontSize: 10, color: Colors.white.withOpacity(0.3)),
            ),
          ],
        ),
      ),
    );
  }
}

// --- Glassmorphic Container Helper Widget ---
class _GlassContainer extends StatelessWidget {
  final Widget child;
  const _GlassContainer({required this.child});

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.06),
            border: Border.all(
              color: Colors.white.withOpacity(0.08),
            ),
            borderRadius: BorderRadius.circular(24),
          ),
          child: child,
        ),
      ),
    );
  }
}
