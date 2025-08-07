import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:firebase_core/firebase_core.dart';
import 'app/core/theme/app_theme.dart';
import 'app/core/constants/app_constants.dart';
import 'app/routes/app_pages.dart';
import 'app/routes/app_routes.dart';
import 'app/bindings/initial_binding.dart';
import 'firebase_options.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    // Initialize Firebase with production configuration
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );

    if (Get.isLogEnable) {
      Get.log('Firebase initialized successfully');
    }
  } catch (e) {
    // Log Firebase initialization error and rethrow for production
    if (Get.isLogEnable) {
      Get.log('Firebase initialization error: $e');
    }
    rethrow;
  }

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return GetMaterialApp(
      title: AppConstants.appName,
      theme: AppTheme.lightTheme,
      initialBinding:
          InitialBinding(), // <-- Make sure InitialBinding exists and is imported
      initialRoute: AppRoutes.splash, // Start with splash screen
      getPages: AppPages.routes,
      debugShowCheckedModeBanner: false,
    );
  }
}
