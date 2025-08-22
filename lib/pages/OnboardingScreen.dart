import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intro_slider/intro_slider.dart';
import 'package:weather_app/controllers/onboarding_controller.dart';
import 'package:weather_app/routes/route.dart';

class OnboardingScreen extends StatelessWidget {
  final SplashController _splashController = Get.put(SplashController());

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF667eea), Color(0xFF764ba2)],
          ),
        ),
        child: IntroSlider(
          key: UniqueKey(),

          // List of slides with enhanced styling
          listContentConfig: [
            ContentConfig(
              title: "Welcome to WeatherApp",
              description:
                  "Experience weather like never before with our beautiful, intuitive interface and accurate forecasts.",
              pathImage: "assets/manhold1.png",
              backgroundColor: Colors.transparent,
              widgetTitle: _buildEnhancedTitle(
                "Welcome to WeatherApp",
                icon: Icons.wb_sunny_outlined,
              ),
              widgetDescription: _buildEnhancedDescription(
                "Experience weather like never before with our beautiful, intuitive interface and accurate forecasts.",
              ),
            ),
            ContentConfig(
              title: "Real-time Updates",
              description:
                  "Get instant weather updates, severe weather alerts, and hourly forecasts to plan your day perfectly.",
              pathImage: "assets/manhold2.png",
              backgroundColor: Colors.transparent,
              widgetTitle: _buildEnhancedTitle(
                "Real-time Updates",
                icon: Icons.flash_on_outlined,
              ),
              widgetDescription: _buildEnhancedDescription(
                "Get instant weather updates, severe weather alerts, and hourly forecasts to plan your day perfectly.",
              ),
            ),
            ContentConfig(
              title: "Stay Prepared",
              description:
                  "Never be caught off guard again. Our smart notifications keep you informed about weather changes.",
              pathImage: "assets/manhold1.png",
              backgroundColor: Colors.transparent,
              widgetTitle: _buildEnhancedTitle(
                "Stay Prepared",
                icon: Icons.shield_outlined,
              ),
              widgetDescription: _buildEnhancedDescription(
                "Never be caught off guard again. Our smart notifications keep you informed about weather changes.",
              ),
            ),
          ],

          // Enhanced callback functions
          onDonePress: () {
            _splashController.completeOnboarding();
            Get.offAllNamed(AppRoutes.home);
          },

          onSkipPress: () {
            _splashController.completeOnboarding();
            Get.offAllNamed(AppRoutes.home);
          },

          // Custom styled buttons
          renderSkipBtn: _buildSkipButton(),
          renderNextBtn: _buildNextButton(),
          renderDoneBtn: _buildDoneButton(),

          // Enhanced indicator styling
          indicatorConfig: IndicatorConfig(
            sizeIndicator: 12,
            indicatorWidget: Container(
              width: 12,
              height: 12,
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.4),
                borderRadius: BorderRadius.circular(6),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.1),
                    blurRadius: 4,
                    offset: Offset(0, 2),
                  ),
                ],
              ),
            ),
            activeIndicatorWidget: Container(
              width: 40,
              height: 12,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [Colors.white, Colors.white.withOpacity(0.8)],
                ),
                borderRadius: BorderRadius.circular(6),
                boxShadow: [
                  BoxShadow(
                    color: Colors.white.withOpacity(0.3),
                    blurRadius: 8,
                    offset: Offset(0, 2),
                  ),
                ],
              ),
            ),
            spaceBetweenIndicator: 12,
            typeIndicatorAnimation: TypeIndicatorAnimation.sliding,
          ),

          // Navigation settings
          isShowSkipBtn: true,
          isShowPrevBtn: false,
          isShowDoneBtn: true,
          isShowNextBtn: true,

          // Scroll physics for smooth experience
          scrollPhysics: BouncingScrollPhysics(),
        ),
      ),
    );
  }

  // Enhanced title widget with icon and animation
  Widget _buildEnhancedTitle(String title, {required IconData icon}) {
    return Container(
      margin: EdgeInsets.only(bottom: 20),
      child: Column(
        children: [
          Container(
            padding: EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.15),
              borderRadius: BorderRadius.circular(25),
              border: Border.all(
                color: Colors.white.withOpacity(0.3),
                width: 1,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.1),
                  blurRadius: 20,
                  offset: Offset(0, 5),
                ),
              ],
            ),
            child: Icon(icon, size: 40, color: Colors.white),
          ),
          SizedBox(height: 24),
          Text(
            title,
            style: TextStyle(
              color: Colors.white,
              fontSize: 32,
              fontWeight: FontWeight.bold,
              letterSpacing: 0.5,
              shadows: [
                Shadow(
                  color: Colors.black.withOpacity(0.3),
                  offset: Offset(0, 2),
                  blurRadius: 4,
                ),
              ],
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  // Enhanced description widget with better typography
  Widget _buildEnhancedDescription(String description) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 24),
      child: Text(
        description,
        style: TextStyle(
          color: Colors.white.withOpacity(0.9),
          fontSize: 18,
          height: 1.6,
          letterSpacing: 0.3,
          fontWeight: FontWeight.w400,
          shadows: [
            Shadow(
              color: Colors.black.withOpacity(0.2),
              offset: Offset(0, 1),
              blurRadius: 2,
            ),
          ],
        ),
        textAlign: TextAlign.center,
      ),
    );
  }

  // Enhanced skip button
  Widget _buildSkipButton() {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(25),
        border: Border.all(color: Colors.white.withOpacity(0.5), width: 1),
      ),
      child: Text(
        "Skip",
        style: TextStyle(
          color: Colors.white.withOpacity(0.9),
          fontSize: 16,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.5,
        ),
      ),
    );
  }

  // Enhanced next button with gradient
  Widget _buildNextButton() {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 24, vertical: 12),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Colors.white.withOpacity(0.2),
            Colors.white.withOpacity(0.1),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: Colors.white.withOpacity(0.6), width: 1.5),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 10,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            "Next",
            style: TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.5,
            ),
          ),
          SizedBox(width: 8),
          Icon(Icons.arrow_forward_ios, color: Colors.white, size: 16),
        ],
      ),
    );
  }

  // Enhanced done button with premium styling
  Widget _buildDoneButton() {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 32, vertical: 16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [Colors.white, Colors.white.withOpacity(0.95)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(30),
        boxShadow: [
          BoxShadow(
            color: Colors.white.withOpacity(0.3),
            blurRadius: 15,
            offset: Offset(0, 5),
          ),
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 10,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.rocket_launch_outlined,
            color: Color(0xFF667eea),
            size: 20,
          ),
          SizedBox(width: 10),
          Text(
            "Get Started",
            style: TextStyle(
              color: Color(0xFF667eea),
              fontSize: 18,
              fontWeight: FontWeight.bold,
              letterSpacing: 0.5,
            ),
          ),
        ],
      ),
    );
  }
}
