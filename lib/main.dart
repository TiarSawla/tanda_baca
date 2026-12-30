import 'package:material_ui/material_ui.dart';
import 'package:google_fonts/google_fonts.dart';
import 'screens/splash_screen.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Tanda Baca',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        primaryColor: const Color(0xFFD96B43),
        scaffoldBackgroundColor: const Color(0xFFFAF8F5),
        colorScheme: const ColorScheme.light(
          primary: Color(0xFFD96B43),
          secondary: Color(0xFF1A1A1A),
          surface: Color(0xFFFAF8F5),
        ),
        fontFamily: GoogleFonts.manrope().fontFamily,
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFFFAF8F5),
          foregroundColor: Color(0xFF1E1E1E),
          elevation: 0,
        ),
      ),
      home: const SplashScreen(),
    );
  }
}