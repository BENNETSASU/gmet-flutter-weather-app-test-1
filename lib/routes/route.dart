// routes/route.dart
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:get/get_navigation/src/routes/get_route.dart';
import 'package:get/get_navigation/src/routes/transitions_type.dart';
import 'package:get/state_manager.dart';
import 'package:weather_app/controllers/onboarding_controller.dart';
import 'package:weather_app/pages/forecast.dart';
import 'package:weather_app/pages/OnboardingScreen.dart';
import 'package:weather_app/pages/home.dart';
import 'package:weather_app/pages/map.dart';
import 'package:weather_app/pages/notification.dart';
import 'package:weather_app/pages/settings.dart';
import 'package:weather_app/pages/splash_screen.dart';

class AppRoutes {
  static const String home = '/';
  static const String map = '/map';
  static const String notification = '/notification';
  static const String settings = '/settings';
  static const String onboarding = '/onboarding';
  static const String splash = '/splash';
  static const String forecast = '/forecast';

  static List<GetPage> getPages() {
    return [
      GetPage(
        name: home,
        page: () => const WeatherApp(),
        transition: Transition.fadeIn,
        transitionDuration: const Duration(milliseconds: 300),
      ),
      GetPage(
        name: map,
        page: () => WeatherMapScreen(), // MapPage(),
        transition: Transition.fadeIn,
        transitionDuration: const Duration(milliseconds: 300),
      ),
      GetPage(
        name: notification,
        page: () => const NotificationPage(),
        transition: Transition.fadeIn,
        transitionDuration: const Duration(milliseconds: 300),
      ),

      GetPage(
        name: forecast,
        page: () => const ForecastScreen(),
        transition: Transition.fadeIn,
        transitionDuration: const Duration(milliseconds: 300),
      ),
      GetPage(
        name: onboarding,
        page: () => OnboardingScreen(),
        transition: Transition.fadeIn,
        transitionDuration: const Duration(milliseconds: 300),
      ),

      GetPage(
        name: splash,
        page: () => const LottieSplashScreen(),
        binding: SplashBinding(), // Optional: if you want to use binding
      ),
    ];
  }
}

// Optional: Create a binding for splash screen
class SplashBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<SplashController>(() => SplashController());
  }
}
