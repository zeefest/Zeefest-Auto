import 'package:flutter/material.dart';
import 'core/theme.dart';
import 'screens/login_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const AutoSystemApp());
}

class AutoSystemApp extends StatelessWidget {
  const AutoSystemApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Auto System',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.darkTheme(),
      home: const LoginScreen(),
    );
  }
}
