import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:get/route_manager.dart';
import 'package:get_storage/get_storage.dart';
import 'package:weather_app/controllers/onboarding_controller.dart';
import 'package:weather_app/pages/OnboardingScreen.dart';
import 'package:weather_app/routes/route.dart';

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return GetMaterialApp(
      title: 'Ghana Weather App',
      theme: ThemeData(
        primarySwatch: Colors.blue,
        visualDensity: VisualDensity.adaptivePlatformDensity,
        fontFamily: 'SF Pro Display',
      ),
      // Use splash screen with embedded logic
      initialRoute: '/splash',
      getPages: [
        ...AppRoutes.getPages(), // Add your existing routes
      ],
      debugShowCheckedModeBanner: false,
    );
  }
}
