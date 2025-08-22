import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_osm_plugin/flutter_osm_plugin.dart';
import 'package:location/location.dart';
import 'package:http/http.dart' as http;

// FASTA API Configuration
class FastaConfig {
  static const String baseUri = "https://dev.fastaweather.com";
  static const String clientId = "yrXBYinyNPY";
  static const String apiKey = "E4GMQWfxtddhks6TZf1olMHq-py3K9zN2mY4N98TRxA";
  static const String token = "YL0XfvchO2YXMMUAflZMUyFNhwGVSOEIYQGzMJYfx34";
}

// Ghana geographical constants
class GhanaConstants {
  static const double centerLat = 7.9465;
  static const double centerLon = -1.0232;
  static const double northBorder = 11.1733; // Burkina Faso border
  static const double southBorder = 4.7367; // Gulf of Guinea coast
  static const double westBorder = -3.2554; // Côte d'Ivoire border
  static const double eastBorder = 1.1990; // Togo border
}

// Data Models with improved null safety
class LocationCoords {
  final double latitude;
  final double longitude;

  LocationCoords({required this.latitude, required this.longitude});
}

class CRRFeature {
  final String type;
  final Geometry geometry;
  final CRRProperties properties;

  CRRFeature({
    required this.type,
    required this.geometry,
    required this.properties,
  });

  factory CRRFeature.fromJson(Map<String, dynamic> json) {
    try {
      return CRRFeature(
        type: json['type'] ?? 'Feature',
        geometry: Geometry.fromJson(
          json['geometry'] as Map<String, dynamic>? ?? {},
        ),
        properties: CRRProperties.fromJson(
          json['properties'] as Map<String, dynamic>? ?? {},
        ),
      );
    } catch (e) {
      print('Error parsing CRRFeature: $e');
      return CRRFeature(
        type: 'Feature',
        geometry: Geometry(type: 'Point', coordinates: []),
        properties: CRRProperties(objectType: '', rainRate: ''),
      );
    }
  }
}

class RDTFeature {
  final String type;
  final Geometry geometry;
  final RDTProperties properties;

  RDTFeature({
    required this.type,
    required this.geometry,
    required this.properties,
  });

  factory RDTFeature.fromJson(Map<String, dynamic> json) {
    try {
      return RDTFeature(
        type: json['type'] ?? 'Feature',
        geometry: Geometry.fromJson(
          json['geometry'] as Map<String, dynamic>? ?? {},
        ),
        properties: RDTProperties.fromJson(
          json['properties'] as Map<String, dynamic>? ?? {},
        ),
      );
    } catch (e) {
      print('Error parsing RDTFeature: $e');
      return RDTFeature(
        type: 'Feature',
        geometry: Geometry(type: 'Point', coordinates: []),
        properties: RDTProperties(objectType: ''),
      );
    }
  }
}

class Geometry {
  final String type;
  final dynamic coordinates;

  Geometry({required this.type, required this.coordinates});

  factory Geometry.fromJson(Map<String, dynamic> json) {
    return Geometry(
      type: json['type'] ?? 'Point',
      coordinates: json['coordinates'] ?? [],
    );
  }
}

class CRRProperties {
  final String objectType;
  final String rainRate;

  CRRProperties({required this.objectType, required this.rainRate});

  factory CRRProperties.fromJson(Map<String, dynamic> json) {
    return CRRProperties(
      objectType: json['object_type'] ?? '',
      rainRate: json['rain_rate'] ?? '',
    );
  }
}

class RDTProperties {
  final String objectType;
  final int? phaseLife;
  final String? phaseLifeValue;
  final int? severityIntensity;
  final String? severityIntensityValue;
  final int? level;

  RDTProperties({
    required this.objectType,
    this.phaseLife,
    this.phaseLifeValue,
    this.severityIntensity,
    this.severityIntensityValue,
    this.level,
  });

  factory RDTProperties.fromJson(Map<String, dynamic> json) {
    return RDTProperties(
      objectType: json['object_type'] ?? '',
      phaseLife: json['phase_life'] as int?,
      phaseLifeValue: json['phase_life_value'] as String?,
      severityIntensity: json['severity_intensity'] as int?,
      severityIntensityValue: json['severity_intensity_value'] as String?,
      level: json['level'] as int?,
    );
  }
}

class TimelineSlot {
  final int offset;
  final String timeslot;
  final WeatherIcon icon;

  TimelineSlot({
    required this.offset,
    required this.timeslot,
    required this.icon,
  });

  factory TimelineSlot.fromJson(Map<String, dynamic> json) {
    try {
      return TimelineSlot(
        offset: json['offset'] ?? 0,
        timeslot: json['timeslot'] ?? DateTime.now().toIso8601String(),
        icon: WeatherIcon.fromJson(
          json['icon'] as Map<String, dynamic>? ??
              {'code': 0, 'description': 'Unknown'},
        ),
      );
    } catch (e) {
      print('Error parsing TimelineSlot: $e');
      return TimelineSlot(
        offset: 0,
        timeslot: DateTime.now().toIso8601String(),
        icon: WeatherIcon(code: 0, description: 'Unknown'),
      );
    }
  }
}

class WeatherIcon {
  final int code;
  final String description;

  WeatherIcon({required this.code, required this.description});

  factory WeatherIcon.fromJson(Map<String, dynamic> json) {
    return WeatherIcon(
      code: json['code'] ?? 0,
      description: json['description'] ?? 'Unknown',
    );
  }
}

class City {
  final String name;
  final String region;
  final double lat;
  final double lon;

  City({
    required this.name,
    required this.region,
    required this.lat,
    required this.lon,
  });
}

class WeatherMarker extends City {
  final double temperature;
  final String condition;
  final double windSpeed;
  final double humidity;
  final String iconCode;

  WeatherMarker({
    required String name,
    required String region,
    required double lat,
    required double lon,
    required this.temperature,
    required this.condition,
    required this.windSpeed,
    required this.humidity,
    required this.iconCode,
  }) : super(name: name, region: region, lat: lat, lon: lon);
}

class METNorwayWeatherData {
  final Properties properties;

  METNorwayWeatherData({required this.properties});

  factory METNorwayWeatherData.fromJson(Map<String, dynamic> json) {
    return METNorwayWeatherData(
      properties: Properties.fromJson(
        json['properties'] as Map<String, dynamic>? ?? {},
      ),
    );
  }
}

class Properties {
  final Meta meta;
  final List<TimeSeries> timeseries;

  Properties({required this.meta, required this.timeseries});

  factory Properties.fromJson(Map<String, dynamic> json) {
    final List<dynamic> timeseriesData =
        json['timeseries'] as List<dynamic>? ?? [];
    return Properties(
      meta: Meta.fromJson(json['meta'] as Map<String, dynamic>? ?? {}),
      timeseries: timeseriesData
          .map((e) => TimeSeries.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}

class Meta {
  final String updatedAt;

  Meta({required this.updatedAt});

  factory Meta.fromJson(Map<String, dynamic> json) {
    return Meta(
      updatedAt: json['updated_at'] ?? DateTime.now().toIso8601String(),
    );
  }
}

class TimeSeries {
  final String time;
  final TimeSeriesData data;

  TimeSeries({required this.time, required this.data});

  factory TimeSeries.fromJson(Map<String, dynamic> json) {
    return TimeSeries(
      time: json['time'] ?? DateTime.now().toIso8601String(),
      data: TimeSeriesData.fromJson(
        json['data'] as Map<String, dynamic>? ?? {},
      ),
    );
  }
}

class TimeSeriesData {
  final Instant instant;
  final NextHours? nextHours;

  TimeSeriesData({required this.instant, this.nextHours});

  factory TimeSeriesData.fromJson(Map<String, dynamic> json) {
    return TimeSeriesData(
      instant: Instant.fromJson(json['instant'] as Map<String, dynamic>? ?? {}),
      nextHours: json['next_1_hours'] != null
          ? NextHours.fromJson(json['next_1_hours'] as Map<String, dynamic>)
          : null,
    );
  }
}

class Instant {
  final InstantDetails details;

  Instant({required this.details});

  factory Instant.fromJson(Map<String, dynamic> json) {
    return Instant(
      details: InstantDetails.fromJson(
        json['details'] as Map<String, dynamic>? ?? {},
      ),
    );
  }
}

class InstantDetails {
  final double airTemperature;
  final double windSpeed;
  final double relativeHumidity;

  InstantDetails({
    required this.airTemperature,
    required this.windSpeed,
    required this.relativeHumidity,
  });

  factory InstantDetails.fromJson(Map<String, dynamic> json) {
    return InstantDetails(
      airTemperature: _toDouble(json['air_temperature']),
      windSpeed: _toDouble(json['wind_speed']),
      relativeHumidity: _toDouble(json['relative_humidity']),
    );
  }

  static double _toDouble(dynamic value) {
    if (value == null) return 0.0;
    if (value is double) return value;
    if (value is int) return value.toDouble();
    if (value is String) return double.tryParse(value) ?? 0.0;
    return 0.0;
  }
}

class NextHours {
  final Summary summary;

  NextHours({required this.summary});

  factory NextHours.fromJson(Map<String, dynamic> json) {
    return NextHours(
      summary: Summary.fromJson(json['summary'] as Map<String, dynamic>? ?? {}),
    );
  }
}

class Summary {
  final String symbolCode;

  Summary({required this.symbolCode});

  factory Summary.fromJson(Map<String, dynamic> json) {
    return Summary(symbolCode: json['symbol_code'] ?? 'clearsky_day');
  }
}

// Main Weather Map Widget using OSM
class WeatherMapScreen extends StatefulWidget {
  @override
  _WeatherMapScreenState createState() => _WeatherMapScreenState();
}

class _WeatherMapScreenState extends State<WeatherMapScreen>
    with OSMMixinObserver {
  late MapController _mapController;
  LocationCoords? _userLocation;
  bool _isLoading = true;
  bool _isLoadingWeather = false;
  String _loadingMessage = 'Initializing...';
  bool _mapReady = false;

  // Weather data
  List<CRRFeature> _crrData = [];
  List<RDTFeature> _rdtData = [];
  List<TimelineSlot> _timeline = [];
  int _currentTimeIndex = 0;
  bool _showCRR = false;
  bool _showRDT = false;

  // City weather
  List<WeatherMarker> _weatherMarkers = [];
  bool _showCityWeather = true;
  String _lastUpdated = '';

  // UI states
  bool _showLegendModal = false;

  // Error handling
  String? _errorMessage;

  // Enhanced Ghana cities data with comprehensive coverage
  final List<City> _ghanaCities = [
    // Major cities
    City(name: "Accra", region: "Greater Accra", lat: 5.6037, lon: -0.187),
    City(name: "Kumasi", region: "Ashanti", lat: 6.6666, lon: -1.6163),
    City(name: "Tamale", region: "Northern", lat: 9.4075, lon: -0.853),
    City(
      name: "Sekondi-Takoradi",
      region: "Western",
      lat: 4.9349,
      lon: -1.7542,
    ),
    City(name: "Cape Coast", region: "Central", lat: 5.1054, lon: -1.2466),

    // Regional capitals
    City(name: "Ho", region: "Volta", lat: 6.6008, lon: 0.4713),
    City(name: "Sunyani", region: "Bono", lat: 7.333, lon: -2.333),
    City(name: "Bolgatanga", region: "Upper East", lat: 10.7856, lon: -0.8514),
    City(name: "Wa", region: "Upper West", lat: 10.06, lon: -2.5),
    City(name: "Koforidua", region: "Eastern", lat: 6.0904, lon: -0.2608),
    City(name: "Goaso", region: "Ahafo", lat: 7.1667, lon: -2.5333),
    City(name: "Techiman", region: "Bono East", lat: 7.5833, lon: -1.9333),
    City(name: "Nalerigu", region: "North East", lat: 10.5333, lon: -0.3667),
    City(name: "Damongo", region: "Savannah", lat: 9.0833, lon: -1.8167),
    City(name: "Dambai", region: "Oti", lat: 8.15, lon: 0.4667),
    City(
      name: "Sefwi Wiawso",
      region: "Western North",
      lat: 6.2167,
      lon: -2.4833,
    ),

    // Additional important cities for better coverage
    City(name: "Tema", region: "Greater Accra", lat: 5.6698, lon: -0.0166),
    City(name: "Obuasi", region: "Ashanti", lat: 6.2027, lon: -1.6634),
    City(name: "Tarkwa", region: "Western", lat: 5.3006, lon: -1.9997),
    City(name: "Winneba", region: "Central", lat: 5.3511, lon: -0.6252),
    City(name: "Elmina", region: "Central", lat: 5.0831, lon: -1.3488),
    City(name: "Yendi", region: "Northern", lat: 9.4427, lon: -0.0093),
    City(name: "Bawku", region: "Upper East", lat: 11.0539, lon: -0.2426),
    City(name: "Navrongo", region: "Upper East", lat: 10.8956, lon: -1.0921),
    City(name: "Axim", region: "Western", lat: 4.8667, lon: -2.2333),
    City(name: "Kintampo", region: "Bono East", lat: 8.0547, lon: -1.7313),
  ];

  @override
  void initState() {
    super.initState();

    // Initialize MapController specifically for Ghana
    _mapController = MapController(
      // Center on Ghana's geographical center
      initPosition: GeoPoint(
        latitude: GhanaConstants.centerLat,
        longitude: GhanaConstants.centerLon,
      ),
      // Set precise boundaries for Ghana
      areaLimit: BoundingBox(
        north: GhanaConstants.northBorder,
        south: GhanaConstants.southBorder,
        west: GhanaConstants.westBorder,
        east: GhanaConstants.eastBorder,
      ),
    );

    _mapController.addObserver(this);
    _initializeApp();
  }

  @override
  void dispose() {
    _mapController.dispose();
    super.dispose();
  }

  // OSMMixinObserver methods
  @override
  Future<void> mapIsReady(bool isReady) async {
    if (isReady) {
      setState(() {
        _mapReady = true;
      });
      print("Map is ready!");

      // Add weather markers if data is available
      if (_showCityWeather && _weatherMarkers.isNotEmpty) {
        await _addWeatherMarkersToMap();
      }
    }
  }

  @override
  void onSingleTap(GeoPoint position) {
    print("Tapped at: ${position.latitude}, ${position.longitude}");
  }

  @override
  void onLongTap(GeoPoint position) {
    print("Long tapped at: ${position.latitude}, ${position.longitude}");
  }

  @override
  void onRegionChanged(Region region) {
    _validateMapBounds(region);
  }

  // Initialize the app with better error handling
  Future<void> _initializeApp() async {
    try {
      setState(() {
        _loadingMessage = 'Getting location...';
      });

      await _getCurrentLocation();

      if (_userLocation != null) {
        setState(() {
          _loadingMessage = 'Loading weather data...';
        });

        // Load data with increased timeout and better error handling
        await Future.wait([
          _fetchTimeline().timeout(Duration(seconds: 20)),
          _getWeatherForCities().timeout(Duration(seconds: 30)),
        ]).timeout(Duration(seconds: 45));
      }

      setState(() {
        _isLoading = false;
        _loadingMessage = 'Ready';
      });
    } catch (e) {
      print('Initialization error: $e');
      setState(() {
        _isLoading = false;
        _errorMessage =
            'Failed to load weather data. Please check your connection and try again.';
      });
    }
  }

  // Enhanced location methods with Ghana focus
  Future<void> _getCurrentLocation() async {
    try {
      Location location = Location();

      // Check if location service is enabled
      bool serviceEnabled = await location.serviceEnabled().timeout(
        Duration(seconds: 5),
      );
      if (!serviceEnabled) {
        serviceEnabled = await location.requestService().timeout(
          Duration(seconds: 5),
        );
        if (!serviceEnabled) {
          throw Exception('Location service not enabled');
        }
      }

      // Check location permissions
      PermissionStatus permissionGranted = await location
          .hasPermission()
          .timeout(Duration(seconds: 5));
      if (permissionGranted == PermissionStatus.denied) {
        permissionGranted = await location.requestPermission().timeout(
          Duration(seconds: 10),
        );
        if (permissionGranted != PermissionStatus.granted) {
          throw Exception('Location permission not granted');
        }
      }

      // Get location with increased timeout
      LocationData locationData = await location.getLocation().timeout(
        Duration(seconds: 20),
      );

      if (locationData.latitude == null || locationData.longitude == null) {
        throw Exception('Invalid location data received');
      }

      // Validate location is within Ghana bounds
      final lat = locationData.latitude!;
      final lon = locationData.longitude!;

      if (_isWithinGhanaBounds(lat, lon)) {
        setState(() {
          _userLocation = LocationCoords(latitude: lat, longitude: lon);
        });
        print('Location obtained within Ghana: $lat, $lon');
      } else {
        throw Exception('Location outside Ghana bounds');
      }
    } catch (e) {
      print('Error getting location: $e');
      // Fallback to Ghana's geographical center
      setState(() {
        _userLocation = LocationCoords(
          latitude: GhanaConstants.centerLat,
          longitude: GhanaConstants.centerLon,
        );
      });
      print('Using Ghana center as fallback location');
    }
  }

  // Validate if coordinates are within Ghana bounds
  bool _isWithinGhanaBounds(double lat, double lon) {
    return lat >= GhanaConstants.southBorder &&
        lat <= GhanaConstants.northBorder &&
        lon >= GhanaConstants.westBorder &&
        lon <= GhanaConstants.eastBorder;
  }

  // Method to validate map bounds stay within Ghana
  void _validateMapBounds(Region region) {
    if (!_isWithinGhanaBounds(
      region.center.latitude,
      region.center.longitude,
    )) {
      // Recenter the map to Ghana
      Future.delayed(Duration(milliseconds: 100), () {
        _mapController.moveTo(
          GeoPoint(
            latitude: GhanaConstants.centerLat,
            longitude: GhanaConstants.centerLon,
          ),
          animate: true,
        );
      });
    }
  }

  // Weather Data Methods with better error handling
  Future<void> _fetchWeatherData([String? timeslot]) async {
    if (_userLocation == null) return;

    setState(() => _isLoadingWeather = true);

    try {
      final timeParam = timeslot ?? "now";
      final point = "${_userLocation!.longitude},${_userLocation!.latitude}";
      const radius = 1000;

      final futures = <Future>[];

      if (_showCRR) {
        final crrUrl =
            "${FastaConfig.baseUri}/api/v1/crr/$timeParam/?token=${FastaConfig.token}&point=$point&radius=$radius&tolerance=0.02";
        futures.add(_fetchCRRData(crrUrl));
      }

      if (_showRDT) {
        final rdtUrl =
            "${FastaConfig.baseUri}/api/v1/rdt/$timeParam/?token=${FastaConfig.token}&point=$point&radius=$radius&forecast=30,60";
        futures.add(_fetchRDTData(rdtUrl));
      }

      if (futures.isNotEmpty) {
        await Future.wait(futures).timeout(Duration(seconds: 25));
      }

      // Draw shapes on OSM map
      if (_mapReady) {
        await _drawWeatherShapes();
      }
    } catch (e) {
      print('Error fetching weather data: $e');
      if (mounted) {
        _showErrorSnackBar('Failed to fetch weather data: Network error');
      }
    } finally {
      if (mounted) {
        setState(() => _isLoadingWeather = false);
      }
    }
  }

  Future<void> _fetchCRRData(String url) async {
    try {
      print('Fetching CRR data from: $url');
      final response = await http
          .get(Uri.parse(url))
          .timeout(Duration(seconds: 20));
      print('CRR Response status: ${response.statusCode}');

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data != null && data is Map<String, dynamic>) {
          final featuresData = data['features'];
          if (featuresData != null && featuresData is List) {
            final features = featuresData
                .map((f) => CRRFeature.fromJson(f as Map<String, dynamic>))
                .toList();
            if (mounted) {
              setState(() => _crrData = features);
            }
            print('CRR features loaded: ${features.length}');
          } else {
            print('No CRR features found in response');
          }
        } else {
          print('Invalid CRR response structure');
        }
      } else {
        print('CRR API error: ${response.statusCode} - ${response.body}');
      }
    } catch (e) {
      print('CRR data fetch failed: $e');
    }
  }

  Future<void> _fetchRDTData(String url) async {
    try {
      print('Fetching RDT data from: $url');
      final response = await http
          .get(Uri.parse(url))
          .timeout(Duration(seconds: 20));
      print('RDT Response status: ${response.statusCode}');

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data != null && data is Map<String, dynamic>) {
          final featuresData = data['features'];
          if (featuresData != null && featuresData is List) {
            final features = featuresData
                .map((f) => RDTFeature.fromJson(f as Map<String, dynamic>))
                .toList();
            if (mounted) {
              setState(() => _rdtData = features);
            }
            print('RDT features loaded: ${features.length}');
          } else {
            print('No RDT features found in response');
          }
        } else {
          print('Invalid RDT response structure');
        }
      } else {
        print('RDT API error: ${response.statusCode} - ${response.body}');
      }
    } catch (e) {
      print('RDT data fetch failed: $e');
    }
  }

  Future<void> _fetchTimeline() async {
    if (_userLocation == null) return;

    try {
      final point = "${_userLocation!.longitude},${_userLocation!.latitude}";
      final timelineUrl =
          "${FastaConfig.baseUri}/api/v1/quicklook/?point=$point&token=${FastaConfig.token}";

      print('Fetching timeline from: $timelineUrl');
      final response = await http
          .get(Uri.parse(timelineUrl))
          .timeout(Duration(seconds: 20));
      print('Timeline response status: ${response.statusCode}');

      if (response.statusCode == 200) {
        try {
          final data = json.decode(response.body);

          if (data != null && data is Map<String, dynamic>) {
            final slotsData = data['slots'];

            if (slotsData != null && slotsData is List) {
              final slots = <TimelineSlot>[];
              for (var slotData in slotsData) {
                if (slotData != null && slotData is Map<String, dynamic>) {
                  try {
                    final slot = TimelineSlot.fromJson(slotData);
                    slots.add(slot);
                  } catch (e) {
                    print('Error parsing slot: $e, data: $slotData');
                  }
                }
              }

              if (mounted) {
                setState(() {
                  _timeline = slots;
                  final currentIndex = slots.indexWhere(
                    (slot) => slot.offset == 0,
                  );
                  if (currentIndex >= 0) {
                    _currentTimeIndex = currentIndex;
                  }
                });
              }
              print('Timeline slots loaded: ${slots.length}');
            }
          }
        } catch (parseError) {
          print('JSON parsing error for timeline: $parseError');
        }
      } else {
        print('Timeline API error: ${response.statusCode} - ${response.body}');
      }
    } catch (e) {
      print('Error fetching timeline: $e');
    }
  }

  Future<void> _getWeatherForCities() async {
    try {
      final weatherPromises = _ghanaCities.map((city) async {
        try {
          final data = await _fetchMETNorwayWeatherData(city.lat, city.lon);
          if (data != null && data.properties.timeseries.isNotEmpty) {
            final current = data.properties.timeseries[0].data;
            final condition =
                current.nextHours?.summary.symbolCode ?? 'clearsky_day';

            return WeatherMarker(
              name: city.name,
              region: city.region,
              lat: city.lat,
              lon: city.lon,
              temperature: current.instant.details.airTemperature
                  .round()
                  .toDouble(),
              condition: condition.replaceAll('_', ' '),
              windSpeed: current.instant.details.windSpeed,
              humidity: current.instant.details.relativeHumidity,
              iconCode: condition,
            );
          }
        } catch (e) {
          print('Error fetching weather for ${city.name}: $e');
        }
        return null;
      });

      final results = await Future.wait(weatherPromises);
      final validMarkers = results
          .where((marker) => marker != null)
          .cast<WeatherMarker>()
          .toList();

      if (mounted) {
        setState(() {
          _weatherMarkers = validMarkers;
          _lastUpdated = TimeOfDay.now().format(context);
        });

        // Add markers to map if ready
        if (_mapReady && _showCityWeather) {
          await _addWeatherMarkersToMap();
        }
      }

      print('Weather markers loaded: ${validMarkers.length}');
    } catch (e) {
      print('Error fetching weather data: $e');
    }
  }

  Future<METNorwayWeatherData?> _fetchMETNorwayWeatherData(
    double lat,
    double lon,
  ) async {
    try {
      final url =
          'https://api.met.no/weatherapi/locationforecast/2.0/compact?lat=$lat&lon=$lon';
      final response = await http
          .get(
            Uri.parse(url),
            headers: {
              'User-Agent': 'GhanaWeatherApp/1.0 (ghana-weather@example.com)',
            },
          )
          .timeout(Duration(seconds: 20));

      if (response.statusCode == 200) {
        final jsonData = json.decode(response.body);
        return METNorwayWeatherData.fromJson(jsonData as Map<String, dynamic>);
      } else {
        print('MET Norway API error for ($lat, $lon): ${response.statusCode}');
      }
    } catch (e) {
      print('Error fetching MET Norway data for ($lat, $lon): $e');
    }
    return null;
  }

  // OSM-specific methods
  Future<void> _addWeatherMarkersToMap() async {
    if (!_mapReady) return;

    try {
      // Clear existing markers first
      final existingPoints = await _mapController.geopoints;
      for (final point in existingPoints) {
        await _mapController.removeMarker(point);
      }

      // Add weather markers
      for (final marker in _weatherMarkers) {
        final geoPoint = GeoPoint(latitude: marker.lat, longitude: marker.lon);

        await _mapController.addMarker(
          geoPoint,
          markerIcon: MarkerIcon(
            icon: Icon(
              Icons.wb_sunny,
              color: _getWeatherColorFromTemp(marker.temperature),
              size: 30,
            ),
          ),
        );
      }
    } catch (e) {
      print('Error adding weather markers: $e');
    }
  }

  Future<void> _drawWeatherShapes() async {
    if (!_mapReady) return;

    try {
      // Clear existing shapes
      await _mapController.removeAllShapes();

      // Draw CRR shapes
      if (_showCRR) {
        await _drawCRRShapes();
      }

      // Draw RDT shapes
      if (_showRDT) {
        await _drawRDTShapes();
      }
    } catch (e) {
      print('Error drawing weather shapes: $e');
    }
  }

  Future<void> _drawCRRShapes() async {
    for (int i = 0; i < _crrData.length; i++) {
      final feature = _crrData[i];
      if (feature.geometry.type == 'Polygon') {
        final coordinates = feature.geometry.coordinates;
        if (coordinates is List && coordinates.isNotEmpty) {
          final ring = coordinates[0];
          if (ring is List && ring.length >= 3) {
            final points = <GeoPoint>[];
            for (final coord in ring) {
              if (_isValidCoordinate(coord)) {
                points.add(
                  GeoPoint(
                    latitude: coord[1].toDouble(),
                    longitude: coord[0].toDouble(),
                  ),
                );
              }
            }

            if (points.length >= 3) {
              final color = _getRainColorFromRate(feature.properties.rainRate);

              // Since OSM doesn't have polygons, we'll draw a circle at the centroid
              final centroid = _calculateCentroid(points);
              await _mapController.drawCircle(
                CircleOSM(
                  key: 'crr-$i',
                  centerPoint: centroid,
                  radius: 5000.0, // 5km radius
                  color: color.withOpacity(0.3),
                  borderColor: color,
                  strokeWidth: 2.0,
                ),
              );
            }
          }
        }
      }
    }
  }

  Future<void> _drawRDTShapes() async {
    for (int i = 0; i < _rdtData.length; i++) {
      final feature = _rdtData[i];
      if (feature.geometry.type == 'Polygon') {
        final coordinates = feature.geometry.coordinates;
        if (coordinates is List && coordinates.isNotEmpty) {
          final ring = coordinates[0];
          if (ring is List && ring.length >= 3) {
            final points = <GeoPoint>[];
            for (final coord in ring) {
              if (_isValidCoordinate(coord)) {
                points.add(
                  GeoPoint(
                    latitude: coord[1].toDouble(),
                    longitude: coord[0].toDouble(),
                  ),
                );
              }
            }

            if (points.length >= 3) {
              final color = _getRDTColor(
                feature.properties.severityIntensity ?? 0,
                feature.properties.phaseLife ?? 0,
              );

              // Draw circle for RDT data
              final centroid = _calculateCentroid(points);
              await _mapController.drawCircle(
                CircleOSM(
                  key: 'rdt-$i',
                  centerPoint: centroid,
                  radius: 7500.0, // 7.5km radius
                  color: color.withOpacity(0.4),
                  borderColor: color,
                  strokeWidth: 3.0,
                ),
              );
            }
          }
        }
      } else if (feature.geometry.type == 'LineString') {
        // Draw trajectory lines using roads
        final coordinates = feature.geometry.coordinates;
        if (coordinates is List && coordinates.length >= 2) {
          final points = <GeoPoint>[];
          for (final coord in coordinates) {
            if (_isValidCoordinate(coord)) {
              points.add(
                GeoPoint(
                  latitude: coord[1].toDouble(),
                  longitude: coord[0].toDouble(),
                ),
              );
            }
          }

          if (points.length >= 2) {
            for (int i = 0; i < points.length - 1; i++) {
              await _mapController.drawRoad(
                points[i],
                points[i + 1],
                roadType: RoadType.car,
                roadOption: RoadOption(roadColor: Colors.red, roadWidth: 5),
              );
            }
          }
        }
      } else if (feature.geometry.type == 'Point') {
        // Draw point for RDT data
        final coord = feature.geometry.coordinates;
        if (_isValidCoordinate(coord)) {
          final point = GeoPoint(
            latitude: coord[1].toDouble(),
            longitude: coord[0].toDouble(),
          );
          final color = _getRDTColor(
            feature.properties.severityIntensity ?? 0,
            feature.properties.phaseLife ?? 0,
          );
          await _mapController.addMarker(
            point,
            markerIcon: MarkerIcon(
              icon: Icon(Icons.warning, color: color, size: 30),
            ),
          );
        }
      }
    }
  }

  GeoPoint _calculateCentroid(List<GeoPoint> points) {
    double lat = 0;
    double lon = 0;
    for (final point in points) {
      lat += point.latitude;
      lon += point.longitude;
    }
    return GeoPoint(
      latitude: lat / points.length,
      longitude: lon / points.length,
    );
  }

  // Color and Style Methods
  Color _getRainColorFromRate(String rainRate) {
    final colorMap = {
      'CRR_02_1': const Color(0xFF2579d4),
      'CRR_1_2': const Color(0xFF2a8cf0),
      'CRR_2_3': const Color(0xFF1cd0f5),
      'CRR_3_5': const Color(0xFF428730),
      'CRR_5_7': const Color(0xFF31c749),
      'CRR_7_10': const Color(0xFF63dd54),
      'CRR_10_15': const Color(0xFFf9e063),
      'CRR_15_20': const Color(0xFFfbc65b),
      'CRR_20_30': const Color(0xFFfb8349),
      'CRR_30_50': const Color(0xFFfd5740),
      'CRR_50_plus': const Color(0xFFb31b27),
    };
    return colorMap[rainRate] ?? const Color(0xFF87ceeb);
  }

  Color _getRDTColor(int severity, int phase) {
    final severityColors = [
      const Color(0xFF808080),
      const Color(0xFFffff00),
      const Color(0xFFffa500),
      const Color(0xFFff4500),
      const Color(0xFFff0000),
    ];
    return severityColors[min(severity, severityColors.length - 1)];
  }

  Color _getWeatherColorFromTemp(double temp) {
    if (temp < 20) return Colors.blue;
    if (temp < 25) return Colors.green;
    if (temp < 30) return Colors.orange;
    return Colors.red;
  }

  bool _isValidCoordinate(List<dynamic> coord) {
    return coord.length >= 2 &&
        coord[0] is num &&
        coord[1] is num &&
        !coord[0].isNaN &&
        !coord[1].isNaN &&
        coord[0].abs() <= 180 &&
        coord[1].abs() <= 90;
  }

  String _getWeatherIcon(int code) {
    if (code >= 0 && code <= 31) return "☀️";
    if (code >= 32 && code <= 63) return "🌧️";
    if (code >= 96 && code <= 127) return "⛈️";
    return "☁️";
  }

  String _formatTime(String timeslot) {
    try {
      final date = DateTime.parse(timeslot);
      return "${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}";
    } catch (e) {
      return "--:--";
    }
  }

  double _calculateDistance(
    double lat1,
    double lon1,
    double lat2,
    double lon2,
  ) {
    const double earthRadius = 6371; // Earth radius in kilometers
    double dLat = (lat2 - lat1) * (pi / 180);
    double dLon = (lon2 - lon1) * (pi / 180);
    double a =
        sin(dLat / 2) * sin(dLat / 2) +
        cos(lat1 * (pi / 180)) *
            cos(lat2 * (pi / 180)) *
            sin(dLon / 2) *
            sin(dLon / 2);
    double c = 2 * atan2(sqrt(a), sqrt(1 - a));
    return earthRadius * c;
  }

  // UI Methods
  void _showErrorSnackBar(String message) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: Colors.red,
          duration: Duration(seconds: 5),
        ),
      );
    }
  }

  Future<void> _refreshAllData() async {
    if (!mounted) return;

    setState(() => _isLoadingWeather = true);
    try {
      if (_showCRR || _showRDT) {
        await _fetchWeatherData();
      }
      if (_showCityWeather) {
        await _getWeatherForCities();
      }
    } finally {
      if (mounted) {
        setState(() => _isLoadingWeather = false);
      }
    }
  }

  void _toggleCRR() async {
    setState(() {
      _showCRR = !_showCRR;
      _showRDT = false;
      _showCityWeather = !_showCRR;
    });

    if (_showCRR) {
      await _fetchWeatherData();
    } else {
      setState(() => _crrData = []);
      if (_mapReady) {
        await _mapController.removeAllShapes();
      }
    }
  }

  void _toggleRDT() async {
    setState(() {
      _showRDT = !_showRDT;
      _showCRR = false;
      _showCityWeather = !_showRDT;
    });

    if (_showRDT) {
      await _fetchWeatherData();
    } else {
      setState(() => _rdtData = []);
      if (_mapReady) {
        await _mapController.removeAllShapes();
        await _mapController.clearAllRoads();
      }
    }
  }

  void _toggleWeatherIcons() async {
    setState(() {
      _showCityWeather = !_showCityWeather;
      if (_showCityWeather) {
        _showCRR = false;
        _showRDT = false;
        _crrData = [];
        _rdtData = [];
      }
    });

    if (_showCityWeather) {
      await _getWeatherForCities();
    } else if (_mapReady) {
      // Clear markers
      final existingPoints = await _mapController.geopoints;
      for (final point in existingPoints) {
        await _mapController.removeMarker(point);
      }
    }
  }

  void _onTimelineChange(double value) {
    final newIndex = value.round();
    setState(() => _currentTimeIndex = newIndex);

    if (_timeline.isNotEmpty && newIndex < _timeline.length) {
      final timeslot = _timeline[newIndex].timeslot;
      try {
        final date = DateTime.parse(timeslot);
        final apiTimeslot =
            "${date.year}/${date.month.toString().padLeft(2, '0')}/${date.day.toString().padLeft(2, '0')}/${date.hour.toString().padLeft(2, '0')}/${date.minute.toString().padLeft(2, '0')}";
        _fetchWeatherData(apiTimeslot);
      } catch (e) {
        print('Error parsing timeline date: $e');
      }
    }
  }

  // Enhanced weather dialog for Ghana cities
  void _showWeatherDialog(WeatherMarker marker) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            Icon(Icons.location_city, color: Colors.green, size: 24),
            SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    marker.name,
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  Text(
                    '${marker.region} Region',
                    style: TextStyle(fontSize: 14, color: Colors.grey[600]),
                  ),
                ],
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildWeatherInfoRow(
              Icons.thermostat,
              'Temperature',
              '${marker.temperature.round()}°C',
              Colors.orange,
            ),
            _buildWeatherInfoRow(
              Icons.wb_cloudy,
              'Condition',
              marker.condition,
              Colors.blue,
            ),
            _buildWeatherInfoRow(
              Icons.air,
              'Wind Speed',
              '${marker.windSpeed.toStringAsFixed(1)} m/s',
              Colors.cyan,
            ),
            _buildWeatherInfoRow(
              Icons.water_drop,
              'Humidity',
              '${marker.humidity.toStringAsFixed(0)}%',
              Colors.lightBlue,
            ),
            SizedBox(height: 8),
            Container(
              padding: EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.green.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  Icon(Icons.location_on, color: Colors.green, size: 16),
                  SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      '${marker.lat.toStringAsFixed(4)}, ${marker.lon.toStringAsFixed(4)}',
                      style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Close', style: TextStyle(color: Colors.green)),
          ),
        ],
      ),
    );
  }

  Widget _buildWeatherInfoRow(
    IconData icon,
    String label,
    String value,
    Color iconColor,
  ) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Icon(icon, size: 20, color: iconColor),
          SizedBox(width: 8),
          Expanded(
            child: Text(
              '$label: ',
              style: TextStyle(fontWeight: FontWeight.w500),
            ),
          ),
          Text(
            value,
            style: TextStyle(fontWeight: FontWeight.bold, color: Colors.green),
          ),
        ],
      ),
    );
  }

  // Build Methods
  @override
  Widget build(BuildContext context) {
    // Show error message if there's one
    if (_errorMessage != null) {
      return Scaffold(
        backgroundColor: Colors.green.shade50,
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.error_outline, size: 64, color: Colors.red),
              SizedBox(height: 16),
              Text(
                '🇬🇭 Ghana Weather Map',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: Colors.green.shade700,
                ),
              ),
              SizedBox(height: 16),
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 20),
                child: Text(
                  _errorMessage!,
                  style: TextStyle(fontSize: 16),
                  textAlign: TextAlign.center,
                ),
              ),
              SizedBox(height: 16),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green,
                  foregroundColor: Colors.white,
                ),
                onPressed: () {
                  setState(() {
                    _errorMessage = null;
                    _isLoading = true;
                  });
                  _initializeApp();
                },
                child: Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }

    // Show loading screen
    if (_isLoading) {
      return Scaffold(
        backgroundColor: Colors.green.shade50,
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                '🇬🇭 Ghana Weather Map',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: Colors.green.shade700,
                ),
              ),
              SizedBox(height: 24),
              CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation<Color>(Colors.green),
              ),
              SizedBox(height: 16),
              Text(
                _loadingMessage,
                style: TextStyle(color: Colors.green.shade700),
              ),
              SizedBox(height: 8),
              Text(
                'Loading weather data for Ghana...',
                style: TextStyle(fontSize: 12, color: Colors.grey),
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      body: Stack(
        children: [
          // OpenStreetMap with Ghana-optimized settings
          OSMFlutter(
            controller: _mapController,
            osmOption: OSMOption(
              userTrackingOption: UserTrackingOption(
                enableTracking: true,
                unFollowUser: false,
              ),
              zoomOption: ZoomOption(
                initZoom: 7, // Perfect zoom level to see all of Ghana
                minZoomLevel: 6, // Prevent zooming out too far from Ghana
                maxZoomLevel: 18, // Allow detailed city-level zoom
                stepZoom: 1.0,
              ),
              userLocationMarker: UserLocationMaker(
                personMarker: MarkerIcon(
                  icon: Icon(
                    Icons.location_history_rounded,
                    color: Colors.red,
                    size: 48,
                  ),
                ),
                directionArrowMarker: MarkerIcon(
                  icon: Icon(Icons.double_arrow, size: 48),
                ),
              ),
              roadConfiguration: RoadOption(roadColor: Colors.yellowAccent),
              showDefaultInfoWindow: true,
            ),
            onGeoPointClicked: (point) {
              // Enhanced click handling for Ghana cities
              for (final marker in _weatherMarkers) {
                final distance = _calculateDistance(
                  point.latitude,
                  point.longitude,
                  marker.lat,
                  marker.lon,
                );
                if (distance < 0.05) {
                  // Reduced threshold for better precision
                  _showWeatherDialog(marker);
                  break;
                }
              }
            },
            onMapMoved: (region) {
              // Ensure map stays within Ghana bounds
              _validateMapBounds(region);
            },
          ),

          // Ghana Flag and Title
          Positioned(
            top: 20,
            left: 20,
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.95),
                borderRadius: BorderRadius.circular(15),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.2),
                    blurRadius: 3,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              padding: const EdgeInsets.all(12),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('🇬🇭', style: TextStyle(fontSize: 20)),
                  SizedBox(width: 8),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Ghana Weather',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: Colors.green.shade700,
                        ),
                      ),
                      if (_lastUpdated.isNotEmpty)
                        Text(
                          'Updated: $_lastUpdated',
                          style: TextStyle(
                            fontSize: 10,
                            color: Colors.grey.shade600,
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          // Control Panel
          Positioned(
            top: 50,
            right: 15,
            child: Column(
              children: [
                Container(
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.95),
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.3),
                        blurRadius: 4,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  padding: const EdgeInsets.all(10),
                  child: Column(
                    children: [
                      _buildToggleButton(
                        'Rain',
                        _showCRR,
                        _toggleCRR,
                        Colors.blue,
                      ),
                      const SizedBox(height: 5),
                      _buildToggleButton(
                        'Storm',
                        _showRDT,
                        _toggleRDT,
                        Colors.red,
                      ),
                      const SizedBox(height: 5),
                      _buildIconButton(
                        _showCityWeather
                            ? Icons.wb_sunny
                            : Icons.wb_sunny_outlined,
                        _showCityWeather,
                        _toggleWeatherIcons,
                        Colors.orange,
                      ),
                      const SizedBox(height: 5),
                      _buildIconButton(
                        Icons.info_outline,
                        false,
                        () => setState(() => _showLegendModal = true),
                        Colors.green,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                _buildRefreshButton(),
              ],
            ),
          ),

          // Timeline
          if (_timeline.isNotEmpty) _buildTimelineWidget(),

          // Legend Modal
          if (_showLegendModal) _buildLegendModal(),
        ],
      ),
    );
  }

  Widget _buildToggleButton(
    String text,
    bool isActive,
    VoidCallback onPressed,
    Color activeColor,
  ) {
    return GestureDetector(
      onTap: onPressed,
      child: Container(
        decoration: BoxDecoration(
          color: isActive ? activeColor : Colors.white.withOpacity(0.9),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: activeColor.withOpacity(0.5)),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Text(
          text,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: isActive ? Colors.white : activeColor,
          ),
        ),
      ),
    );
  }

  Widget _buildIconButton(
    IconData icon,
    bool isActive,
    VoidCallback onPressed,
    Color activeColor,
  ) {
    return GestureDetector(
      onTap: onPressed,
      child: Container(
        decoration: BoxDecoration(
          color: isActive ? activeColor : Colors.white.withOpacity(0.9),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: activeColor.withOpacity(0.5)),
        ),
        padding: const EdgeInsets.all(12),
        child: Icon(
          icon,
          size: 20,
          color: isActive ? Colors.white : activeColor,
        ),
      ),
    );
  }

  Widget _buildRefreshButton() {
    return GestureDetector(
      onTap: _isLoadingWeather ? null : _refreshAllData,
      child: Container(
        decoration: BoxDecoration(
          color: Colors.green,
          borderRadius: BorderRadius.circular(20),
        ),
        padding: const EdgeInsets.all(12),
        child: _isLoadingWeather
            ? const SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                ),
              )
            : const Icon(Icons.refresh, size: 24, color: Colors.white),
      ),
    );
  }

  Widget _buildTimelineWidget() {
    return Positioned(
      bottom: 100,
      left: 20,
      right: 20,
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.95),
          borderRadius: BorderRadius.circular(15),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.25),
              blurRadius: 3,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        padding: const EdgeInsets.all(15),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  _currentTimeIndex < _timeline.length
                      ? _formatTime(_timeline[_currentTimeIndex].timeslot)
                      : '--:--',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Colors.black87,
                  ),
                ),
                Text(
                  _currentTimeIndex < _timeline.length
                      ? _getWeatherIcon(_timeline[_currentTimeIndex].icon.code)
                      : '☁️',
                  style: const TextStyle(fontSize: 24),
                ),
              ],
            ),
            const SizedBox(height: 10),
            if (_timeline.length > 1)
              Slider(
                value: _currentTimeIndex.toDouble(),
                min: 0,
                max: (_timeline.length - 1).toDouble(),
                divisions: _timeline.length - 1,
                onChanged: _onTimelineChange,
                activeColor: Colors.green,
                inactiveColor: Colors.grey.shade300,
              ),
            if (_timeline.length > 1) const SizedBox(height: 10),
            if (_timeline.length > 1)
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: _timeline.asMap().entries.map((entry) {
                  final index = entry.key;
                  final slot = entry.value;
                  return Flexible(
                    child: Text(
                      _formatTime(slot.timeslot),
                      style: TextStyle(
                        fontSize: 10,
                        color: index == _currentTimeIndex
                            ? Colors.green
                            : Colors.grey.shade600,
                        fontWeight: index == _currentTimeIndex
                            ? FontWeight.bold
                            : FontWeight.normal,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  );
                }).toList(),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildLegendModal() {
    return Positioned.fill(
      child: GestureDetector(
        onTap: () => setState(() => _showLegendModal = false),
        child: Container(
          color: Colors.black.withOpacity(0.5),
          child: Center(
            child: Container(
              width: MediaQuery.of(context).size.width * 0.85,
              constraints: BoxConstraints(
                maxHeight: MediaQuery.of(context).size.height * 0.8,
              ),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(15),
              ),
              padding: const EdgeInsets.all(20),
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        Text('🇬🇭', style: TextStyle(fontSize: 24)),
                        SizedBox(width: 8),
                        Text(
                          'Ghana Weather Legend',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: Colors.green.shade700,
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 20),

                    const Text(
                      '🌧️ Rain Rate (mm/h)',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Colors.blue,
                      ),
                    ),
                    const SizedBox(height: 10),
                    _buildLegendItem(const Color(0xFF428730), '3-5'),
                    _buildLegendItem(const Color(0xFF63dd54), '5-7'),
                    _buildLegendItem(const Color(0xFFf9e063), '10-15'),
                    _buildLegendItem(const Color(0xFFfbc65b), '15-20'),
                    _buildLegendItem(const Color(0xFFfb8349), '20-30'),
                    _buildLegendItem(const Color(0xFFfd5740), '30-50'),
                    _buildLegendItem(const Color(0xFFb31b27), '50+'),

                    const SizedBox(height: 20),
                    const Text(
                      'RDT Legend',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Colors.black87,
                      ),
                    ),
                    const SizedBox(height: 10),
                    _buildLegendItem(const Color(0xFF808080), 'Weak'),
                    _buildLegendItem(const Color(0xFFffff00), 'Light'),
                    _buildLegendItem(const Color(0xFFffa500), 'Moderate'),
                    _buildLegendItem(const Color(0xFFff4500), 'Heavy'),
                    _buildLegendItem(const Color(0xFFff0000), 'Intense'),

                    const SizedBox(height: 20),
                    Center(
                      child: ElevatedButton(
                        onPressed: () =>
                            setState(() => _showLegendModal = false),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF2E86AB),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        child: const Text(
                          'Close',
                          style: TextStyle(color: Colors.white),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLegendItem(Color color, String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Container(
            width: 24,
            height: 24,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(4),
            ),
          ),
          const SizedBox(width: 10),
          Text(
            text,
            style: const TextStyle(fontSize: 14, color: Colors.black87),
          ),
        ],
      ),
    );
  }
}

// Main App
void main() {
  runApp(WeatherMapApp());
}

class WeatherMapApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Ghana Weather Map - OSM',
      theme: ThemeData(
        primarySwatch: Colors.blue,
        visualDensity: VisualDensity.adaptivePlatformDensity,
      ),
      home: WeatherMapScreen(),
      debugShowCheckedModeBanner: false,
    );
  }
}
