import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'screens/tesbih_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarColor: Colors.black,
      systemNavigationBarIconBrightness: Brightness.light,
    ),
  );
  runApp(const ImameApp());
}

class ImameApp extends StatelessWidget {
  const ImameApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'TesbihEl',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: Colors.black,
        colorScheme: const ColorScheme.dark(
          primary: Color(0xFFEBC05E),
          surface: Color(0xFF0A0A0C),
        ),
      ),
      home: const TesbihScreen(),
    );
  }
}
