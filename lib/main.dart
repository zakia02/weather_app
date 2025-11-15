import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

void main() {
  runApp(const WeatherApp());
}

class WeatherApp extends StatelessWidget {
  const WeatherApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Open-Meteo Weather',
      theme: ThemeData(
        colorSchemeSeed: Colors.blue,
        useMaterial3: true,
      ),
      home: const WeatherPage(),
    );
  }
}

class WeatherPage extends StatefulWidget {
  const WeatherPage({super.key});

  @override
  State<WeatherPage> createState() => _WeatherPageState();
}

class _WeatherPageState extends State<WeatherPage> {
  final TextEditingController _latController =
  TextEditingController(text: '23.8103'); // Dhaka default
  final TextEditingController _lonController =
  TextEditingController(text: '90.4125'); // Dhaka default

  bool _isLoading = false;
  String? _errorMessage;

  Map<String, dynamic>? _current;
  Map<String, dynamic>? _hourly;
  Map<String, dynamic>? _daily;

  Future<void> _fetchWeather() async {
    final lat = _latController.text.trim();
    final lon = _lonController.text.trim();

    if (lat.isEmpty || lon.isEmpty) {
      setState(() {
        _errorMessage = 'Please enter both latitude and longitude.';
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
      _current = null;
      _hourly = null;
      _daily = null;
    });

    final url = Uri.parse(
      'https://api.open-meteo.com/v1/forecast'
          '?latitude=$lat'
          '&longitude=$lon'
          '&current=temperature_2m,weather_code,wind_speed_10m'
          '&hourly=temperature_2m,weather_code,wind_speed_10m'
          '&daily=temperature_2m_max,temperature_2m_min,sunrise,sunset'
          '&forecast_days=10'
          '&timezone=Asia%2FDhaka',
    );

    try {
      final response = await http.get(url);

      if (response.statusCode != 200) {
        setState(() {
          _isLoading = false;
          _errorMessage =
          'Failed to load data. Status code: ${response.statusCode}';
        });
        return;
      }

      final json = jsonDecode(response.body) as Map<String, dynamic>;

      setState(() {
        _isLoading = false;
        _current = json['current'] as Map<String, dynamic>?;
        _hourly = json['hourly'] as Map<String, dynamic>?;
        _daily = json['daily'] as Map<String, dynamic>?;
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
        _errorMessage = 'Error: $e';
      });
    }
  }

  String _weatherDescription(int code) {
    // Simplified WMO weather code -> description
    if (code == 0) return 'Clear sky';
    if (code == 1 || code == 2) return 'Partly cloudy';
    if (code == 3) return 'Overcast';
    if (code == 45 || code == 48) return 'Fog';
    if (code == 51 || code == 53 || code == 55) return 'Drizzle';
    if (code == 61 || code == 63 || code == 65) return 'Rain';
    if (code == 71 || code == 73 || code == 75) return 'Snow';
    if (code == 80 || code == 81 || code == 82) return 'Rain showers';
    if (code == 95) return 'Thunderstorm';
    return 'Unknown';
  }

  Widget _buildCurrentSection() {
    if (_current == null) {
      return const SizedBox.shrink();
    }

    final temp = _current!['temperature_2m'];
    final wind = _current!['wind_speed_10m'];
    final code = _current!['weather_code'];
    final time = _current!['time'];

    return Card(
      margin: const EdgeInsets.symmetric(vertical: 8),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Current Weather',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text('Time: $time'),
            const SizedBox(height: 4),
            Text('Temperature: $temp °C'),
            Text('Wind Speed: $wind m/s'),
            Text('Condition: ${_weatherDescription(code)}'),
          ],
        ),
      ),
    );
  }

  Widget _buildHourlySection() {
    if (_hourly == null) {
      return const SizedBox.shrink();
    }

    final times = List<String>.from(_hourly!['time'] as List);
    final temps =
    List<double>.from((_hourly!['temperature_2m'] as List).map((e) => (e as num).toDouble()));
    final codes =
    List<int>.from((_hourly!['weather_code'] as List).map((e) => (e as num).toInt()));
    final winds =
    List<double>.from((_hourly!['wind_speed_10m'] as List).map((e) => (e as num).toDouble()));

    // Show next 24 hours (if available)
    final length = times.length < 24 ? times.length : 24;

    return Card(
      margin: const EdgeInsets.symmetric(vertical: 8),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Hourly Forecast (Next 24h)',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: 140,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                itemCount: length,
                itemBuilder: (context, index) {
                  final time = times[index];
                  final hourLabel = time.length >= 16 ? time.substring(11, 16) : time;
                  final t = temps[index];
                  final c = codes[index];
                  final w = winds[index];

                  return Container(
                    width: 110,
                    margin: const EdgeInsets.only(right: 8),
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      color: Colors.blue.withOpacity(0.06),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(hourLabel,
                            style: const TextStyle(
                                fontWeight: FontWeight.bold, fontSize: 14)),
                        const SizedBox(height: 4),
                        Text('${t.toStringAsFixed(1)} °C'),
                        const SizedBox(height: 4),
                        Text(
                          _weatherDescription(c),
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontSize: 11),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Wind: ${w.toStringAsFixed(1)} m/s',
                          style: const TextStyle(fontSize: 11),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDailySection() {
    if (_daily == null) {
      return const SizedBox.shrink();
    }

    final times = List<String>.from(_daily!['time'] as List);
    final maxTemps =
    List<double>.from((_daily!['temperature_2m_max'] as List).map((e) => (e as num).toDouble()));
    final minTemps =
    List<double>.from((_daily!['temperature_2m_min'] as List).map((e) => (e as num).toDouble()));
    final sunrises = List<String>.from(_daily!['sunrise'] as List);
    final sunsets = List<String>.from(_daily!['sunset'] as List);

    return Card(
      margin: const EdgeInsets.symmetric(vertical: 8),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              '10-Day Forecast (High / Low)',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: times.length,
              itemBuilder: (context, index) {
                final date = times[index];
                final max = maxTemps[index];
                final min = minTemps[index];
                final sunrise = sunrises[index];
                final sunset = sunsets[index];

                final sunriseShort =
                sunrise.length >= 16 ? sunrise.substring(11, 16) : sunrise;
                final sunsetShort =
                sunset.length >= 16 ? sunset.substring(11, 16) : sunset;

                return ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(date),
                  subtitle: Text(
                    'High: ${max.toStringAsFixed(1)} °C   '
                        'Low: ${min.toStringAsFixed(1)} °C\n'
                        'Sunrise: $sunriseShort   Sunset: $sunsetShort',
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(),
      );
    }

    if (_errorMessage != null) {
      return Center(
        child: Text(
          _errorMessage!,
          style: const TextStyle(color: Colors.red),
          textAlign: TextAlign.center,
        ),
      );
    }

    if (_current == null && _hourly == null && _daily == null) {
      return const Center(
        child: Text(
          'Enter latitude and longitude,\nthen tap "Get Weather".',
          textAlign: TextAlign.center,
        ),
      );
    }

    // Success state
    return SingleChildScrollView(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        children: [
          _buildCurrentSection(),
          _buildHourlySection(),
          _buildDailySection(),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Open-Meteo Weather'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // Input fields + button
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _latController,
                    keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(
                      labelText: 'Latitude',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: _lonController,
                    keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(
                      labelText: 'Longitude',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _isLoading ? null : _fetchWeather,
                child: const Text('Get Weather'),
              ),
            ),
            const SizedBox(height: 8),
            Expanded(child: _buildBody()),
          ],
        ),
      ),
    );
  }
}
