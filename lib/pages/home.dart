import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:location/location.dart';
import 'package:url_launcher/url_launcher.dart';
import 'dart:convert';
import 'dart:math';
import 'dart:async';
import 'dart:ui';

import 'package:weather_app/app.dart';
import 'package:weather_app/controllers/onboarding_controller.dart';
import 'package:weather_app/routes/route.dart';

// Models and Data Classes
class WeatherData {
  final String city;
  final double temperature;
  final String description;
  final String icon;
  final String? localImage;
  final double? windSpeed;
  final double? windDirection;
  final int? hour;
  final double? feelsLike;
  final double? humidity;
  final double? pressure;
  final double? visibility;
  final double? uvIndex;
  final int? sunrise;
  final int? sunset;
  final double? rainfall;
  final double? dewPoint;
  final double? highTemp;
  final double? lowTemp;

  const WeatherData({
    required this.city,
    required this.temperature,
    required this.description,
    required this.icon,
    this.localImage,
    this.windSpeed,
    this.windDirection,
    this.hour,
    this.feelsLike,
    this.humidity,
    this.pressure,
    this.visibility,
    this.uvIndex,
    this.sunrise,
    this.sunset,
    this.rainfall,
    this.dewPoint,
    this.highTemp,
    this.lowTemp,
  });

  factory WeatherData.fromJson(Map<String, dynamic> json, String cityName) {
    final instant = json['instant']['details'];
    final next1Hour = json['next_1_hours'];
    final symbolCode = next1Hour?['summary']['symbol_code'] ?? 'clearsky_day';
    final currentHour = DateTime.now().hour;

    return WeatherData(
      city: cityName,
      temperature: (instant['air_temperature'] ?? 0.0).toDouble(),
      description: symbolCode.replaceAll('_', ' '),
      icon: WeatherUtils.getWeatherIconUrl(symbolCode),
      localImage: WeatherUtils.getLocalWeatherImage(symbolCode, currentHour),
      windSpeed: instant['wind_speed']?.toDouble(),
      windDirection: instant['wind_from_direction']?.toDouble(),
      hour: currentHour,
      feelsLike: instant['air_temperature']?.toDouble(),
      humidity: instant['relative_humidity']?.toDouble(),
      pressure: instant['air_pressure_at_sea_level']?.toDouble(),
      visibility: 10000.0,
      uvIndex: 0.0,
      sunrise: 0,
      sunset: 0,
      rainfall:
          next1Hour?['details']?['precipitation_amount']?.toDouble() ?? 0.0,
      highTemp: (instant['air_temperature'] ?? 0.0).toDouble() + 2,
      lowTemp: (instant['air_temperature'] ?? 0.0).toDouble() - 3,
    );
  }
}

class HourlyForecastItem {
  final int dt;
  final double temp;
  final String description;
  final String icon;
  final String? localImage;
  final double windSpeed;
  final double windDeg;
  final double? pop;

  const HourlyForecastItem({
    required this.dt,
    required this.temp,
    required this.description,
    required this.icon,
    this.localImage,
    required this.windSpeed,
    required this.windDeg,
    this.pop,
  });

  factory HourlyForecastItem.fromJson(Map<String, dynamic> json) {
    final instant = json['data']['instant']['details'];
    final next1Hour = json['data']['next_1_hours'];
    final symbolCode = next1Hour?['summary']['symbol_code'] ?? 'clearsky_day';
    final dateTime = DateTime.parse(json['time']);

    return HourlyForecastItem(
      dt: dateTime.millisecondsSinceEpoch ~/ 1000,
      temp: (instant['air_temperature'] ?? 0.0).toDouble(),
      description: symbolCode.replaceAll('_', ' '),
      icon: symbolCode,
      localImage: WeatherUtils.getLocalWeatherImage(symbolCode, dateTime.hour),
      windSpeed: instant['wind_speed']?.toDouble() ?? 0.0,
      windDeg: instant['wind_from_direction']?.toDouble() ?? 0.0,
      pop: next1Hour?['details']?['precipitation_amount']?.toDouble() ?? 0.0,
    );
  }
}

class DailyForecastItem {
  final String date;
  final double minTemp;
  final double maxTemp;
  final String description;
  final String condition;
  final String? localImage;
  final int? hour;

  const DailyForecastItem({
    required this.date,
    required this.minTemp,
    required this.maxTemp,
    required this.description,
    required this.condition,
    this.localImage,
    this.hour,
  });
}

class City {
  final String name;
  final String region;
  final double lat;
  final double lon;

  const City({
    required this.name,
    required this.region,
    required this.lat,
    required this.lon,
  });

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is City &&
          runtimeType == other.runtimeType &&
          name == other.name &&
          region == other.region;

  @override
  int get hashCode => name.hashCode ^ region.hashCode;
}

class Product {
  final String id;
  final String title;
  final String image;
  final String url;

  const Product({
    required this.id,
    required this.title,
    required this.image,
    required this.url,
  });
}

// Custom Exceptions
class WeatherException implements Exception {
  final String message;
  final String? code;

  const WeatherException(this.message, {this.code});

  @override
  String toString() => 'WeatherException: $message';
}

class LocationException implements Exception {
  final String message;

  const LocationException(this.message);

  @override
  String toString() => 'LocationException: $message';
}

// Utility Functions
class WeatherUtils {
  static const Map<String, String> _iconMap = {
    'clearsky_day': '☀️',
    'clearsky_night': '🌙',
    'fair_day': '🌤️',
    'fair_night': '☁️',
    'partlycloudy_day': '⛅',
    'partlycloudy_night': '☁️',
    'cloudy': '☁️',
    'lightrain': '🌧️',
    'heavyrain': '🌧️',
    'rainshowers_day': '🌦️',
    'rainshowers_night': '🌧️',
    'snow': '❄️',
    'fog': '🌫️',
  };

  static const List<String> _windDirections = [
    'N',
    'NE',
    'E',
    'SE',
    'S',
    'SW',
    'W',
    'NW',
  ];

  static const List<String> _windDirectionsFull = [
    'North',
    'Northeast',
    'East',
    'Southeast',
    'South',
    'Southwest',
    'West',
    'Northwest',
  ];

  static const List<String> _windArrows = [
    '↑',
    '↗',
    '→',
    '↘',
    '↓',
    '↙',
    '←',
    '↖',
  ];

  static String getLocalWeatherImage(String condition, int? hour) {
    final isNight = hour != null && (hour < 6 || hour >= 18);
    final normalizedCondition = condition
        .toLowerCase()
        .replaceAll('_', '')
        .replaceAll(' ', '');

    switch (normalizedCondition) {
      case 'clearskyday':
      case 'clearsky':
        return isNight ? '🌙' : '☀️';
      case 'clearskynight':
        return '🌙';
      case 'fairday':
      case 'fair':
        return isNight ? '☁️' : '🌤️';
      case 'partlycloudyday':
      case 'partlycloudy':
        return isNight ? '☁️' : '⛅';
      case 'cloudy':
      case 'overcast':
        return '☁️';
      case 'lightrain':
      case 'heavyrain':
      case 'rain':
        return '🌧️';
      case 'rainshowersday':
      case 'rainshowers':
        return '🌦️';
      case 'thunderstorm':
        return '⛈️';
      case 'fog':
      case 'mist':
        return '🌫️';
      default:
        return isNight ? '🌙' : '☀️';
    }
  }

  static String getWindDirectionText(double? deg) {
    if (deg == null) return "Unknown";
    final index = ((deg + 22.5) / 45).floor() % 8;
    return _windDirections[index];
  }

  static String getWindDirectionFullText(double? deg) {
    if (deg == null) return "Unknown direction";
    final index = ((deg + 22.5) / 45).floor() % 8;
    return _windDirectionsFull[index];
  }

  static String getWindDirectionArrow(double deg) {
    final index = ((deg + 22.5) / 45).floor() % 8;
    return _windArrows[index];
  }

  static String getVisibilityDescription(double visibility) {
    final visibilityKm = visibility / 1000;
    if (visibilityKm >= 10) return "Excellent visibility";
    if (visibilityKm >= 5) return "Good visibility";
    if (visibilityKm >= 2) return "Moderate visibility";
    if (visibilityKm >= 1) return "Poor visibility";
    return "Very poor visibility";
  }

  static String getWeatherIconUrl(String symbolCode) {
    const defaultIcon = "01d";
    final owmIcon = _iconMap[symbolCode] ?? defaultIcon;
    return "https://openweathermap.org/img/wn/$owmIcon.png";
  }

  static String capitalizeWords(String text) {
    if (text.isEmpty) return text;
    return text
        .split(' ')
        .map(
          (word) => word.isNotEmpty
              ? '${word[0].toUpperCase()}${word.substring(1).toLowerCase()}'
              : word,
        )
        .join(' ');
  }

  static String formatTimeAmPm(int timestamp) {
    final date = DateTime.fromMillisecondsSinceEpoch(timestamp * 1000);
    final hour = date.hour;

    if (hour == 0) {
      return "12AM";
    } else if (hour < 12) {
      return "${hour}AM";
    } else if (hour == 12) {
      return "12PM";
    } else {
      return "${hour - 12}PM";
    }
  }
}

// Ghana Cities Data
class GhanaCities {
  static const List<City> cities = [
    // Greater Accra Region
    City(name: "Accra", region: "Greater Accra", lat: 5.6037, lon: -0.187),
    City(name: "Tema", region: "Greater Accra", lat: 5.6667, lon: -0.0167),
    City(name: "Kasoa", region: "Greater Accra", lat: 5.5333, lon: -0.4167),
    City(name: "Madina", region: "Greater Accra", lat: 5.6833, lon: -0.1667),
    City(name: "Dansoman", region: "Greater Accra", lat: 5.5333, lon: -0.2833),
    City(name: "Teshie", region: "Greater Accra", lat: 5.5833, lon: -0.1),

    // Ashanti Region
    City(name: "Kumasi", region: "Ashanti", lat: 6.6666, lon: -1.6163),
    City(name: "Obuasi", region: "Ashanti", lat: 6.2, lon: -1.6833),

    // Northern Region
    City(name: "Tamale", region: "Northern", lat: 9.4075, lon: -0.853),
    City(name: "Yendi", region: "Northern", lat: 9.4427, lon: -0.0093),

    // Western Region
    City(
      name: "Sekondi-Takoradi",
      region: "Western",
      lat: 4.9349,
      lon: -1.7542,
    ),
    City(name: "Tarkwa", region: "Western", lat: 5.3, lon: -1.9833),

    // Central Region
    City(name: "Cape Coast", region: "Central", lat: 5.1054, lon: -1.2466),
    City(name: "Winneba", region: "Central", lat: 5.35, lon: -0.6167),

    // Eastern Region
    City(name: "Koforidua", region: "Eastern", lat: 6.0833, lon: -0.25),

    // Volta Region
    City(name: "Ho", region: "Volta", lat: 6.6, lon: 0.4667),

    // Upper East Region
    City(name: "Bolgatanga", region: "Upper East", lat: 10.7856, lon: -0.8506),

    // Upper West Region
    City(name: "Wa", region: "Upper West", lat: 10.0608, lon: -2.5093),
  ];

  static City? findCity(String searchTerm) {
    if (searchTerm.trim().isEmpty) return null;
    final normalizedSearch = searchTerm.trim().toLowerCase();

    for (final city in cities) {
      if (city.name.toLowerCase() == normalizedSearch) {
        return city;
      }
    }

    for (final city in cities) {
      if (city.name.toLowerCase().startsWith(normalizedSearch)) {
        return city;
      }
    }

    for (final city in cities) {
      if (city.name.toLowerCase().contains(normalizedSearch)) {
        return city;
      }
    }

    return null;
  }

  static List<City> filterCities(String searchTerm) {
    if (searchTerm.length <= 1) return [];
    final normalizedSearch = searchTerm.toLowerCase();
    return cities
        .where(
          (city) =>
              city.name.toLowerCase().contains(normalizedSearch) ||
              city.region.toLowerCase().contains(normalizedSearch),
        )
        .take(10)
        .toList();
  }
}

// Weather Service
class WeatherService {
  static const String _baseUrl =
      'https://api.met.no/weatherapi/locationforecast/2.0/compact';
  static const Duration _timeout = Duration(seconds: 15);
  static const Map<String, String> _headers = {
    'User-Agent': 'GhanaWeatherApp/1.0 (contact@example.com)',
    'Cache-Control': 'no-cache',
  };

  static Future<Map<String, dynamic>> fetchWeatherData(City city) async {
    try {
      final url = '$_baseUrl?lat=${city.lat}&lon=${city.lon}';
      final response = await http
          .get(Uri.parse(url), headers: _headers)
          .timeout(_timeout);

      if (response.statusCode == 200) {
        return json.decode(response.body);
      } else {
        throw WeatherException(
          'Failed to fetch weather data: ${response.statusCode}',
          code: response.statusCode.toString(),
        );
      }
    } on TimeoutException {
      throw const WeatherException(
        'Request timeout. Please check your connection.',
      );
    } catch (e) {
      throw WeatherException('Network error: ${e.toString()}');
    }
  }
}

// Location Service
class LocationService {
  static final Location _location = Location();

  static Future<LocationData> getCurrentLocation() async {
    try {
      bool serviceEnabled = await _location.serviceEnabled();
      if (!serviceEnabled) {
        serviceEnabled = await _location.requestService();
        if (!serviceEnabled) {
          throw const LocationException('Location service is disabled');
        }
      }

      PermissionStatus permissionGranted = await _location.hasPermission();
      if (permissionGranted == PermissionStatus.denied) {
        permissionGranted = await _location.requestPermission();
        if (permissionGranted != PermissionStatus.granted) {
          throw const LocationException('Location permission denied');
        }
      }

      return await _location.getLocation().timeout(
        const Duration(seconds: 10),
        onTimeout: () => throw const LocationException('Location timeout'),
      );
    } catch (e) {
      if (e is LocationException) rethrow;
      throw LocationException('Failed to get location: ${e.toString()}');
    }
  }

  static City findNearestCity(double lat, double lon) {
    City nearestCity = GhanaCities.cities.first;
    double minDistance = double.infinity;

    for (final city in GhanaCities.cities) {
      final distance = _getDistance(lat, lon, city.lat, city.lon);
      if (distance < minDistance) {
        minDistance = distance;
        nearestCity = city;
      }
    }

    return nearestCity;
  }

  static double _getDistance(
    double lat1,
    double lon1,
    double lat2,
    double lon2,
  ) {
    const double R = 6371;
    final double dLat = _toRad(lat2 - lat1);
    final double dLon = _toRad(lon2 - lon1);
    final double a =
        sin(dLat / 2) * sin(dLat / 2) +
        cos(_toRad(lat1)) * cos(_toRad(lat2)) * sin(dLon / 2) * sin(dLon / 2);
    final double c = 2 * atan2(sqrt(a), sqrt(1 - a));
    return R * c;
  }

  static double _toRad(double degree) => degree * (pi / 180);
}

// App State Management
enum WeatherState { loading, loaded, error, refreshing }

class WeatherBloc extends ChangeNotifier {
  WeatherData? _currentWeather;
  List<HourlyForecastItem> _hourlyForecast = [];
  List<DailyForecastItem> _dailyForecast = [];
  WeatherState _state = WeatherState.loading;
  String? _errorMessage;
  DateTime? _lastUpdated;

  WeatherData? get currentWeather => _currentWeather;
  List<HourlyForecastItem> get hourlyForecast => _hourlyForecast;
  List<DailyForecastItem> get dailyForecast => _dailyForecast;
  WeatherState get state => _state;
  String? get errorMessage => _errorMessage;
  DateTime? get lastUpdated => _lastUpdated;

  void _setState(WeatherState newState) {
    _state = newState;
    notifyListeners();
  }

  void _setError(String message) {
    _errorMessage = message;
    _setState(WeatherState.error);
  }

  Future<void> loadWeatherForCurrentLocation() async {
    try {
      _setState(WeatherState.loading);

      final locationData = await LocationService.getCurrentLocation();
      final nearestCity = LocationService.findNearestCity(
        locationData.latitude!,
        locationData.longitude!,
      );

      await _loadWeatherForCity(nearestCity);
    } on LocationException catch (e) {
      const defaultCity = City(
        name: "Accra",
        region: "Greater Accra",
        lat: 5.6037,
        lon: -0.187,
      );
      await _loadWeatherForCity(defaultCity);
      _errorMessage = 'Using default location (Accra): ${e.message}';
    } catch (e) {
      _setError('Failed to load weather data: ${e.toString()}');
    }
  }

  Future<void> loadWeatherForCity(String cityName) async {
    final city = GhanaCities.findCity(cityName);
    if (city == null) {
      _setError('City not found. Please try a different city.');
      return;
    }

    await _loadWeatherForCity(city);
  }

  Future<void> refreshWeather() async {
    if (_currentWeather == null) return;

    try {
      _setState(WeatherState.refreshing);
      final city = GhanaCities.findCity(_currentWeather!.city);
      if (city != null) {
        await _loadWeatherForCity(city);
      }
    } catch (e) {
      _setError('Failed to refresh weather data: ${e.toString()}');
    }
  }

  Future<void> _loadWeatherForCity(City city) async {
    try {
      final data = await WeatherService.fetchWeatherData(city);
      _processWeatherData(data, city);
      _setState(WeatherState.loaded);
    } on WeatherException catch (e) {
      _setError(e.message);
    } catch (e) {
      _setError('Unexpected error: ${e.toString()}');
    }
  }

  void _processWeatherData(Map<String, dynamic> data, City city) {
    final timeseries = data['properties']['timeseries'] as List;
    if (timeseries.isEmpty) {
      throw const WeatherException('No weather data available');
    }

    final currentData = timeseries[0]['data'];
    _currentWeather = WeatherData.fromJson(currentData, city.name);

    _hourlyForecast = timeseries
        .take(24)
        .map<HourlyForecastItem>((item) => HourlyForecastItem.fromJson(item))
        .toList();

    _processDailyForecast(timeseries);

    _lastUpdated = DateTime.parse(data['properties']['meta']['updated_at']);
    _errorMessage = null;
  }

  void _processDailyForecast(List timeseries) {
    final Map<String, DailyForecastItem> dailyData = {};
    final now = DateTime.now();

    for (final entry in timeseries) {
      final entryDate = DateTime.parse(entry['time']);
      if (entryDate.isBefore(now) ||
          entryDate.isAfter(now.add(const Duration(days: 10)))) {
        continue;
      }

      final dateKey = _formatDateKey(entryDate);
      final temp =
          (entry['data']['instant']['details']['air_temperature'] ?? 0.0)
              .toDouble();
      final weatherSymbol =
          entry['data']['next_1_hours']?['summary']['symbol_code'] ??
          'clearsky_day';
      final hour = entryDate.hour;

      if (!dailyData.containsKey(dateKey)) {
        dailyData[dateKey] = DailyForecastItem(
          date: dateKey,
          minTemp: temp,
          maxTemp: temp,
          description: weatherSymbol.replaceAll('_', ' '),
          condition: weatherSymbol,
          localImage: WeatherUtils.getLocalWeatherImage(weatherSymbol, hour),
          hour: hour,
        );
      } else {
        final existing = dailyData[dateKey]!;
        dailyData[dateKey] = DailyForecastItem(
          date: existing.date,
          minTemp: min(existing.minTemp, temp),
          maxTemp: max(existing.maxTemp, temp),
          description: existing.description,
          condition: existing.condition,
          localImage: (hour >= 10 && hour <= 16)
              ? WeatherUtils.getLocalWeatherImage(weatherSymbol, hour)
              : existing.localImage,
          hour: (hour >= 10 && hour <= 16) ? hour : existing.hour,
        );
      }
    }

    _dailyForecast = dailyData.values.toList();
  }

  String _formatDateKey(DateTime date) {
    final now = DateTime.now();
    if (date.day == now.day && date.month == now.month) {
      return 'Today';
    }
    if (date.day == now.add(Duration(days: 1)).day) {
      return 'Tomorrow';
    }

    const days = ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'];
    return days[date.weekday % 7];
  }
}

// Navigation Controller
class NavigationController extends GetxController {
  var currentIndex = 0.obs;

  void changePage(int index) {
    currentIndex.value = index;
    switch (index) {
      case 0:
        Get.offAllNamed(AppRoutes.home);
        break;
      case 1:
        Get.offAllNamed(AppRoutes.map);
        break;
      case 2:
        Get.offAllNamed(AppRoutes.notification);
        break;
    }
  }

  void updateIndex(int index) {
    currentIndex.value = index;
  }
}

// Main Scaffold with Bottom Navigation
class MainScaffold extends StatelessWidget {
  final Widget child;
  final int currentIndex;

  const MainScaffold({Key? key, required this.child, this.currentIndex = 0})
    : super(key: key);

  @override
  Widget build(BuildContext context) {
    final NavigationController navController = Get.put(NavigationController());

    // Update the current index when page changes
    WidgetsBinding.instance.addPostFrameCallback((_) {
      navController.updateIndex(currentIndex);
    });

    return Scaffold(
      body: child,
      bottomNavigationBar: Obx(
        () => Container(
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.95),
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(20),
              topRight: Radius.circular(20),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.1),
                blurRadius: 10,
                offset: const Offset(0, -5),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(20),
              topRight: Radius.circular(20),
            ),
            child: BottomNavigationBar(
              currentIndex: navController.currentIndex.value,
              onTap: navController.changePage,
              type: BottomNavigationBarType.fixed,
              backgroundColor: Colors.transparent,
              elevation: 0,
              selectedItemColor: const Color(0xFF4A90E2),
              unselectedItemColor: Colors.grey.shade600,
              selectedLabelStyle: const TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 12,
              ),
              unselectedLabelStyle: const TextStyle(
                fontWeight: FontWeight.w400,
                fontSize: 11,
              ),
              items: const [
                BottomNavigationBarItem(
                  icon: Icon(Icons.home_outlined),
                  activeIcon: Icon(Icons.home),
                  label: 'Home',
                ),
                BottomNavigationBarItem(
                  icon: Icon(Icons.map_outlined),
                  activeIcon: Icon(Icons.map),
                  label: 'Map',
                ),
                BottomNavigationBarItem(
                  icon: Icon(Icons.notifications_outlined),
                  activeIcon: Icon(Icons.notifications),
                  label: 'Notifications',
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// iOS-Style Weather App with Enhanced Features
// Updated WeatherApp (Home Page)
class WeatherApp extends StatefulWidget {
  const WeatherApp({Key? key}) : super(key: key);

  @override
  State<WeatherApp> createState() => _WeatherAppState();
}

class _WeatherAppState extends State<WeatherApp> with TickerProviderStateMixin {
  late WeatherBloc _weatherBloc;
  late TextEditingController _searchController;
  late AnimationController _loadingAnimationController;
  late PageController _pageController;

  String _searchQuery = '';
  List<City> _filteredCities = [];
  bool _showSuggestions = false;
  Timer? _searchTimer;
  bool _isSearchMode = false;

  @override
  void initState() {
    super.initState();
    _weatherBloc = WeatherBloc();
    _searchController = TextEditingController();
    _pageController = PageController();
    _loadingAnimationController = AnimationController(
      duration: const Duration(seconds: 2),
      vsync: this,
    )..repeat();

    _initializeWeather();
  }

  @override
  void dispose() {
    _weatherBloc.dispose();
    _searchController.dispose();
    _loadingAnimationController.dispose();
    _pageController.dispose();
    _searchTimer?.cancel();
    super.dispose();
  }

  void _initializeWeather() {
    _weatherBloc.loadWeatherForCurrentLocation();
  }

  void _onSearchChanged(String value) {
    setState(() {
      _searchQuery = value;
      if (value.length > 1) {
        _filteredCities = GhanaCities.filterCities(value);
        _showSuggestions = true;
      } else {
        _filteredCities = [];
        _showSuggestions = false;
      }
    });

    _searchTimer?.cancel();
    if (value.isNotEmpty) {
      _searchTimer = Timer(const Duration(milliseconds: 500), () {});
    }
  }

  void _onCitySelect(String cityName) {
    setState(() {
      _searchQuery = cityName;
      _showSuggestions = false;
      _isSearchMode = false;
    });
    _searchController.text = cityName;
    _weatherBloc.loadWeatherForCity(cityName);
  }

  void _performSearch() {
    if (_searchQuery.trim().isNotEmpty) {
      _weatherBloc.loadWeatherForCity(_searchQuery.trim());
      setState(() {
        _showSuggestions = false;
        _isSearchMode = false;
      });
    }
  }

  Future<void> _launchURL(String url) async {
    final Uri uri = Uri.parse(url);
    try {
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      } else {
        throw 'Could not launch $url';
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not open link: $e'),
          backgroundColor: Colors.red.withOpacity(0.8),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return MainScaffold(
      currentIndex: 0, // Home page index
      child: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF1A2980), Color(0xFF26D0CE)],
          ),
        ),
        // decoration: BoxDecoration(
        //   gradient: LinearGradient(
        //     begin: Alignment.topCenter,
        //     end: Alignment.bottomCenter,
        //     colors: _getBackgroundColors(
        //       _weatherBloc.currentWeather?.description ?? 'clear',
        //       DateTime.now().hour >= 6 && DateTime.now().hour < 18,
        //     ),
        //   ),
        //   image: const DecorationImage(
        //     image: AssetImage('assets/background-hot.jpeg'),
        //     fit: BoxFit.cover,
        //     colorFilter: ColorFilter.mode(Colors.black54, BlendMode.darken),
        //   ),
        // ),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 2, sigmaY: 2),
          child: SafeArea(
            child: AnimatedBuilder(
              animation: _weatherBloc,
              builder: (context, child) => _buildBody(),
            ),
          ),
        ),
      ),
    );
  }

  // Helper method to get dynamic background colors based on weather
  List<Color> _getBackgroundColors(String condition, bool isDaytime) {
    final normalizedCondition = condition.toLowerCase();

    if (normalizedCondition.contains('rain')) {
      return [Color(0xFF4B6CB7), Color(0xFF182848)];
    } else if (normalizedCondition.contains('cloud')) {
      return [Color(0xFF757F9A), Color(0xFFD7DDE8)];
    } else if (!isDaytime) {
      return [Color(0xFF0F2027), Color(0xFF203A43), Color(0xFF2C5364)];
    } else {
      // Default sunny/daytime gradient
      return [Color(0xFF1A2980), Color(0xFF26D0CE)];
    }
  }

  Widget _buildBody() {
    return RefreshIndicator(
      onRefresh: _weatherBloc.refreshWeather,
      color: Colors.white,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: Column(
          children: [
            _buildSearchSection(),
            if (_weatherBloc.state == WeatherState.loading)
              _buildLoadingSection()
            else if (_weatherBloc.state == WeatherState.error)
              _buildErrorSection()
            else ...[
              _buildCurrentWeatherSection(),
              _buildWeatherSummarySection(),
              _buildHourlyForecastSection(),
              _buildDailyForecastSection(),
              _buildWeatherMetricsSection(),
              _buildProductsSection(),
            ],
            if (_weatherBloc.lastUpdated != null) _buildLastUpdatedSection(),
            SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  Widget _buildSearchSection() {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      child: Column(
        children: [
          Container(
            height: 50,
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.2),
              borderRadius: BorderRadius.circular(25),
              border: Border.all(color: Colors.white.withOpacity(0.3)),
            ),
            child: Row(
              children: [
                IconButton(
                  onPressed: () {
                    setState(() {
                      _isSearchMode = !_isSearchMode;
                      if (!_isSearchMode) {
                        _searchController.clear();
                        _showSuggestions = false;
                        _searchQuery = '';
                      }
                    });
                  },
                  icon: Icon(
                    _isSearchMode ? Icons.close : Icons.search,
                    color: Colors.white,
                  ),
                ),
                if (_isSearchMode)
                  Expanded(
                    child: TextField(
                      controller: _searchController,
                      onChanged: _onSearchChanged,
                      onSubmitted: (_) => _performSearch(),
                      decoration: InputDecoration(
                        hintText: 'Search for a city...',
                        border: InputBorder.none,
                        hintStyle: TextStyle(
                          color: Colors.white.withOpacity(0.7),
                          fontSize: 16,
                        ),
                      ),
                      style: TextStyle(color: Colors.white, fontSize: 16),
                      autofocus: true,
                    ),
                  )
                else
                  Expanded(
                    child: GestureDetector(
                      onTap: () {
                        setState(() {
                          _isSearchMode = true;
                        });
                      },
                      child: Container(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          _weatherBloc.currentWeather?.city ??
                              'Search cities...',
                          style: TextStyle(
                            color: Colors.white.withOpacity(0.9),
                            fontSize: 16,
                            fontWeight: FontWeight.w300,
                          ),
                        ),
                      ),
                    ),
                  ),
                if (_weatherBloc.state == WeatherState.loading ||
                    _weatherBloc.state == WeatherState.refreshing)
                  Padding(
                    padding: const EdgeInsets.only(right: 15),
                    child: SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          if (_showSuggestions && _filteredCities.isNotEmpty)
            _buildSuggestionsSection(),
        ],
      ),
    );
  }

  Widget _buildSuggestionsSection() {
    return Container(
      margin: const EdgeInsets.only(top: 8),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.95),
        borderRadius: BorderRadius.circular(15),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      constraints: const BoxConstraints(maxHeight: 200),
      child: ListView.separated(
        shrinkWrap: true,
        itemCount: _filteredCities.length,
        separatorBuilder: (context, index) => const Divider(height: 1),
        itemBuilder: (context, index) {
          final city = _filteredCities[index];
          return ListTile(
            title: Text('${city.name}, ${city.region}'),
            trailing: const Icon(Icons.arrow_forward_ios, size: 16),
            onTap: () => _onCitySelect(city.name),
            dense: true,
          );
        },
      ),
    );
  }

  Widget _buildLoadingSection() {
    return Container(
      height: 800,
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SizedBox(
              width: 40,
              height: 40,
              child: CircularProgressIndicator(
                strokeWidth: 3,
                valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
              ),
            ),
            SizedBox(height: 20),
            Text(
              'Loading weather data...',
              style: TextStyle(
                fontSize: 18,
                color: Colors.white,
                fontWeight: FontWeight.w300,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorSection() {
    return Container(
      height: 800,
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.error_outline, size: 48, color: Colors.white),
            SizedBox(height: 15),
            Text(
              _weatherBloc.errorMessage ?? 'An error occurred',
              style: TextStyle(
                fontSize: 16,
                color: Colors.white,
                fontWeight: FontWeight.w300,
              ),
              textAlign: TextAlign.center,
            ),
            SizedBox(height: 20),
            ElevatedButton(
              onPressed: _initializeWeather,
              child: Text('Try Again'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.white.withOpacity(0.2),
                foregroundColor: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCurrentWeatherSection() {
    final weather = _weatherBloc.currentWeather;
    if (weather == null) return SizedBox.shrink();

    return Container(
      padding: EdgeInsets.symmetric(horizontal: 20, vertical: 40),
      child: Column(
        children: [
          Text(
            weather.city,
            style: TextStyle(
              fontSize: 36,
              fontWeight: FontWeight.w300,
              color: Colors.white,
            ),
          ),
          SizedBox(height: 10),
          Text(
            '${weather.temperature.round()}°',
            style: TextStyle(
              fontSize: 120,
              fontWeight: FontWeight.w100,
              color: Colors.white,
              height: 0.8,
            ),
          ),
          SizedBox(height: 5),
          Text(
            WeatherUtils.capitalizeWords(weather.description),
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w300,
              color: Colors.white.withOpacity(0.9),
            ),
          ),
          SizedBox(height: 20),
          Text(
            'H:${weather.highTemp?.round() ?? '--'}° L:${weather.lowTemp?.round() ?? '--'}°',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w300,
              color: Colors.white.withOpacity(0.9),
            ),
          ),

          TextButton(
            onPressed: () {
              Get.toNamed(AppRoutes.forecast);
            },
            child: Text(
              'View Details',
              style: TextStyle(
                fontSize: 16,
                color: Colors.white.withOpacity(0.8),
                fontWeight: FontWeight.w400,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWeatherSummarySection() {
    final weather = _weatherBloc.currentWeather;
    if (weather == null) return SizedBox.shrink();

    return Container(
      margin: EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      padding: EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.15),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: Colors.white.withOpacity(0.2)),
      ),
      child: Text(
        '${WeatherUtils.capitalizeWords(weather.description)} conditions will continue throughout the day. Wind gusts are up to ${weather.windSpeed?.round() ?? 13} m/s.',
        style: TextStyle(
          fontSize: 16,
          color: Colors.white.withOpacity(0.9),
          fontWeight: FontWeight.w300,
          height: 1.4,
        ),
      ),
    );
  }

  Widget _buildHourlyForecastSection() {
    if (_weatherBloc.hourlyForecast.isEmpty) return SizedBox.shrink();

    return Container(
      margin: EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      padding: EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.15),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: Colors.white.withOpacity(0.2)),
      ),
      child: Column(
        children: [
          Container(
            height: 120,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: min(_weatherBloc.hourlyForecast.length, 8),
              itemBuilder: (context, index) {
                final item = _weatherBloc.hourlyForecast[index];
                final date = DateTime.fromMillisecondsSinceEpoch(
                  item.dt * 1000,
                );
                final isNow = index == 0;

                return Container(
                  width: 65,
                  margin: EdgeInsets.only(right: 10),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      Text(
                        isNow ? 'Now' : WeatherUtils.formatTimeAmPm(item.dt),
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.white.withOpacity(0.8),
                          fontWeight: FontWeight.w400,
                        ),
                      ),
                      Text(
                        WeatherUtils.getLocalWeatherImage(item.icon, date.hour),
                        style: TextStyle(fontSize: 32),
                      ),
                      Text(
                        '${item.temp.round()}°',
                        style: TextStyle(
                          fontSize: 18,
                          color: Colors.white,
                          fontWeight: FontWeight.w300,
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDailyForecastSection() {
    if (_weatherBloc.dailyForecast.isEmpty) return SizedBox.shrink();

    return Container(
      margin: EdgeInsets.all(20),
      padding: EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.15),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: Colors.white.withOpacity(0.2)),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Icon(
                Icons.calendar_month,
                color: Colors.white.withOpacity(0.7),
                size: 16,
              ),
              SizedBox(width: 8),
              Text(
                '10-DAY FORECAST',
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.white.withOpacity(0.7),
                  fontWeight: FontWeight.w500,
                  letterSpacing: 0.5,
                ),
              ),
            ],
          ),
          SizedBox(height: 15),
          ...List.generate(
            min(_weatherBloc.dailyForecast.length, 10),
            (index) => _buildDailyForecastItem(
              _weatherBloc.dailyForecast[index],
              index == 0,
              index,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDailyForecastItem(
    DailyForecastItem item,
    bool isToday,
    int index,
  ) {
    return Container(
      padding: EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(
        border: index < _weatherBloc.dailyForecast.length - 1
            ? Border(
                bottom: BorderSide(
                  color: Colors.white.withOpacity(0.2),
                  width: 0.5,
                ),
              )
            : null,
      ),
      child: Row(
        children: [
          // Day
          SizedBox(
            width: 60,
            child: Text(
              item.date,
              style: TextStyle(
                fontSize: 20,
                color: Colors.white,
                fontWeight: FontWeight.w300,
              ),
            ),
          ),
          SizedBox(width: 15),
          // Weather Icon
          Text(item.localImage ?? '☀️', style: TextStyle(fontSize: 28)),
          SizedBox(width: 15),
          // Low Temperature
          Expanded(
            child: Text(
              '${item.minTemp.round()}°',
              style: TextStyle(
                fontSize: 20,
                color: Colors.white.withOpacity(0.6),
                fontWeight: FontWeight.w300,
              ),
            ),
          ),
          // Temperature Bar
          Container(
            width: 80,
            height: 4,
            margin: EdgeInsets.symmetric(horizontal: 15),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(2),
              gradient: LinearGradient(
                colors: [
                  Colors.blue.withOpacity(0.3),
                  Colors.orange.withOpacity(0.8),
                ],
              ),
            ),
            child: FractionallySizedBox(
              alignment: Alignment.centerRight,
              widthFactor: 0.7,
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(2),
                  color: Colors.orange,
                ),
              ),
            ),
          ),
          // High Temperature
          SizedBox(
            width: 35,
            child: Text(
              '${item.maxTemp.round()}°',
              style: TextStyle(
                fontSize: 20,
                color: Colors.white,
                fontWeight: FontWeight.w300,
              ),
              textAlign: TextAlign.right,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWeatherMetricsSection() {
    final weather = _weatherBloc.currentWeather;
    if (weather == null) return SizedBox.shrink();

    return Container(
      margin: EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Weather Details',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w300,
              color: Colors.white,
            ),
          ),
          SizedBox(height: 15),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisSpacing: 15,
            mainAxisSpacing: 15,
            childAspectRatio: 1.3,
            children: [
              _buildMetricCard(
                'Wind',
                '${weather.windSpeed?.toStringAsFixed(1) ?? '--'}',
                'm/s',
                WeatherUtils.getWindDirectionFullText(weather.windDirection),
                Icons.air,
                windArrow: weather.windDirection != null
                    ? WeatherUtils.getWindDirectionArrow(weather.windDirection!)
                    : null,
              ),
              _buildMetricCard(
                'Humidity',
                '${weather.humidity?.toStringAsFixed(0) ?? '--'}',
                '%',
                'Relative humidity level',
                Icons.water_drop,
              ),
              _buildMetricCard(
                'Pressure',
                weather.pressure != null
                    ? '${weather.pressure!.toStringAsFixed(0)}'
                    : '--',
                'hPa',
                'Atmospheric pressure',
                Icons.speed,
              ),
              _buildMetricCard(
                'Visibility',
                weather.visibility != null
                    ? '${(weather.visibility! / 1000).toStringAsFixed(1)}'
                    : '--',
                'km',
                WeatherUtils.getVisibilityDescription(weather.visibility ?? 0),
                Icons.visibility,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMetricCard(
    String label,
    String value,
    String unit,
    String description,
    IconData icon, {
    String? windArrow,
  }) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.15),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: Colors.white.withOpacity(0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 18, color: Colors.white.withOpacity(0.8)),
              const SizedBox(width: 8),
              Text(
                label,
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.white.withOpacity(0.8),
                  fontWeight: FontWeight.w400,
                ),
              ),
            ],
          ),
          const Spacer(),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              if (windArrow != null) ...[
                Text(
                  windArrow,
                  style: const TextStyle(fontSize: 20, color: Colors.white),
                ),
                const SizedBox(width: 5),
              ],
              Text(
                value,
                style: const TextStyle(
                  fontSize: 24,
                  color: Colors.white,
                  fontWeight: FontWeight.w300,
                ),
              ),
              if (unit.isNotEmpty)
                Text(
                  ' $unit',
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.white.withOpacity(0.7),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 5),
          Text(
            description,
            style: TextStyle(
              fontSize: 12,
              color: Colors.white.withOpacity(0.7),
              fontWeight: FontWeight.w300,
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  Widget _buildProductsSection() {
    final products = [
      const Product(
        id: '1',
        title: 'Marine',
        image: 'assets/marine-products.png',
        url:
            'https://www.meteo.gov.gh/product/coastal-and-maritime-forecast/coastline-and-maritime-evening-weather-forecast-15082025/',
      ),
      const Product(
        id: '2',
        title: 'Agro',
        image: 'assets/agro-products.png', // Changed to agro-specific image
        url: 'https://www.meteo.gov.gh/Services/agrometeorology/',
      ),
      const Product(
        id: '3',
        title: 'Climate',
        image: 'assets/climo-products.png', // Changed to climate-specific image
        url: 'https://www.meteo.gov.gh/Services/climate/',
      ),
    ];

    return Container(
      margin: EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Our Services',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w300,
              color: Colors.white,
            ),
          ),
          SizedBox(height: 15),
          Container(
            height: 200,
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.15),
              borderRadius: BorderRadius.circular(15),
              border: Border.all(color: Colors.white.withOpacity(0.2)),
            ),
            padding: const EdgeInsets.all(20),
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: products.length,
              itemBuilder: (context, index) {
                final product = products[index];
                return Container(
                  width: 140,
                  margin: const EdgeInsets.only(right: 20),
                  child: Column(
                    children: [
                      GestureDetector(
                        onTap: () => _showLaunchDialog(product.url),
                        child: Container(
                          width: 100,
                          height: 100,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.white.withOpacity(0.2),
                            border: Border.all(
                              color: Colors.white.withOpacity(0.3),
                              width: 2,
                            ),
                          ),
                          child: ClipOval(
                            child: Image.asset(
                              product.image,
                              width: 80,
                              height: 80,
                              fit: BoxFit.cover,
                              errorBuilder: (context, error, stackTrace) =>
                                  Center(
                                    child: Icon(
                                      _getServiceIcon(product.title),
                                      size: 40,
                                      color: Colors.white,
                                    ),
                                  ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        product.title,
                        style: const TextStyle(
                          fontSize: 16,
                          color: Colors.white,
                          fontWeight: FontWeight.w300,
                        ),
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
    );
  }

  IconData _getServiceIcon(String title) {
    switch (title.toLowerCase()) {
      case 'marine':
        return Icons.waves;
      case 'agro':
        return Icons.grass;
      case 'climate':
        return Icons.public;
      default:
        return Icons.wb_sunny;
    }
  }

  Widget _buildLastUpdatedSection() {
    return Container(
      margin: const EdgeInsets.only(top: 20),
      child: Text(
        'Last updated: ${_weatherBloc.lastUpdated!.toLocal().toString().substring(11, 19)}',
        style: TextStyle(
          fontSize: 12,
          color: Colors.white.withOpacity(0.6),
          fontWeight: FontWeight.w300,
          fontStyle: FontStyle.italic,
        ),
        textAlign: TextAlign.center,
      ),
    );
  }

  void _showLaunchDialog(String url) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
        title: const Text('Open External Link'),
        content: const Text(
          'You are about to be redirected to your browser. Do you want to continue?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(
              'Cancel',
              style: TextStyle(color: Colors.grey.shade600),
            ),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              _launchURL(url);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Color(0xFF4A90E2),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: const Text(
              'Continue',
              style: TextStyle(color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }
}

// Enhanced Weather Image Widget
class WeatherImageWidget extends StatelessWidget {
  final String? localImagePath;
  final String networkImageUrl;
  final String condition;
  final double size;
  final Color? fallbackColor;

  const WeatherImageWidget({
    Key? key,
    this.localImagePath,
    required this.networkImageUrl,
    required this.condition,
    this.size = 80,
    this.fallbackColor,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: Center(
        child: Text(
          localImagePath ?? '☀️',
          style: TextStyle(fontSize: size * 0.8),
        ),
      ),
    );
  }
}
