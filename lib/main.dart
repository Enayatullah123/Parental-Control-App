import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:parental_control_app/firebase_options.dart';
import 'package:parental_control_app/app_bindings.dart';
import 'package:parental_control_app/routes.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:parental_control_app/core/theme/app_theme.dart';
import 'package:parental_control_app/services/pin_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Hive.initFlutter();
  Get.lazyPut(() => PinService());
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return GetMaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Parental Control',
      initialBinding: AppBinding(),
      initialRoute: Routes.splash,
      getPages: appPages,
      theme: AppTheme.light(),
    );
  }
}
