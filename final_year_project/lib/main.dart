import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'screens/home_screen.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // ✅ Fixed: removed /rest/v1/ from URL — must be just the project base URL
  await Supabase.initialize(
    url: 'https://algecyvxdnackdxnkmnt.supabase.co',
    anonKey: 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImFsZ2VjeXZ4ZG5hY2tkeG5rbW50Iiwicm9sZSI6ImFub24iLCJpYXQiOjE3Nzc5OTUyOTQsImV4cCI6MjA5MzU3MTI5NH0.r75Eob0jDQWeIFiWIYLHcMUwh8rZWmLTmG3ALXUyeig',
  );

  SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
    systemNavigationBarColor: Color(0xFF0F1419),
    systemNavigationBarIconBrightness: Brightness.light,
  ));

  runApp(const FitnessRehabApp());
}

class FitnessRehabApp extends StatelessWidget {
  const FitnessRehabApp({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'FormAI',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.theme,
      home: const HomeScreen(),
    );
  }
}
