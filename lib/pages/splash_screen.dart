import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:lottie/lottie.dart';
import 'package:weather_app/controllers/onboarding_controller.dart';
import 'package:weather_app/routes/route.dart';

class LottieSplashScreen extends StatefulWidget {
  const LottieSplashScreen({Key? key}) : super(key: key);

  @override
  State<LottieSplashScreen> createState() => _LottieSplashScreenState();
}

class _LottieSplashScreenState extends State<LottieSplashScreen>
    with TickerProviderStateMixin {
  late AnimationController _animationController;
  late AnimationController _fadeController;

  SplashController splashController = Get.find<SplashController>();

  @override
  void initState() {
    super.initState();

    // Set status bar to transparent
    SystemChrome.setSystemUIOverlayStyle(SystemUiOverlayStyle.light);

    _animationController = AnimationController(vsync: this);
    _fadeController = AnimationController(
      duration: Duration(milliseconds: 1000),
      vsync: this,
    );

    // Start fade animation
    _fadeController.forward();

    // Listen for animation completion
    _animationController.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        _navigateToHome();
      }
    });
  }

  void _navigateToHome() {
    // FIXED: Remove the ! operator and use proper route string
    splashController.shouldShowOnboarding()
        ? Get.offAllNamed(AppRoutes.onboarding) // Navigate to onboarding screen
        : Get.offAllNamed(AppRoutes.home); // Navigate to home screen
  }

  @override
  void dispose() {
    _animationController.dispose();
    _fadeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        // Enhanced background with gradient
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color.fromARGB(255, 248, 248, 249),
              Color.fromARGB(255, 252, 252, 253),
              Color.fromARGB(255, 252, 252, 253),
            ],
          ),
        ),
        child: SafeArea(
          child: FadeTransition(
            opacity: _fadeController,
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // Lottie animation with enhanced container
                  Container(
                    padding: EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: Color.fromARGB(255, 248, 248, 249),

                      borderRadius: BorderRadius.circular(25),
                      boxShadow: [
                        BoxShadow(
                          color: const Color.fromARGB(
                            255,
                            248,
                            248,
                            248,
                          ).withOpacity(0.1),
                          blurRadius: 20,
                          offset: Offset(0, 10),
                        ),
                      ],
                    ),
                    child: Lottie.asset(
                      'assets/animations/splash_animation.json',
                      controller: _animationController,
                      onLoaded: (composition) {
                        // Configure animation duration and start
                        _animationController.duration = composition.duration;
                        _animationController.forward();
                      },
                      width: 300,
                      height: 300,

                      fit: BoxFit.contain,
                    ),
                  ),

                  SizedBox(height: 40),

                  // App title
                  Text(
                    'GMet weather app',
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      color: Color.fromARGB(255, 1, 1, 1),

                      letterSpacing: 1.5,
                      shadows: [
                        Shadow(
                          color: Colors.black.withOpacity(0.3),
                          offset: Offset(0, 2),
                          blurRadius: 4,
                        ),
                      ],
                    ),
                  ),

                  SizedBox(height: 8),

                  // Subtitle
                  Text(
                    'Beautiful Weather, Beautiful Day',
                    style: TextStyle(
                      fontSize: 16,
                      color: const Color.fromARGB(
                        255,
                        1,
                        0,
                        0,
                      ).withOpacity(0.8),
                      fontWeight: FontWeight.w300,
                    ),
                  ),

                  SizedBox(height: 40),

                  // Loading indicator
                  SizedBox(
                    width: 30,
                    height: 30,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
