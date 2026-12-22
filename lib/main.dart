import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'editor_engine.dart';

void main() => runApp(const SudanDesignApp());

class SudanDesignApp extends StatelessWidget {
  const SudanDesignApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SUDAN DESIGN STUDIO PRO',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: const Color(0xFF0E1116),
        appBarTheme: const AppBarTheme(backgroundColor: Color(0xFF151A22), elevation: 0),
        textTheme: GoogleFonts.cairoTextTheme(ThemeData.dark().textTheme),
      ),
      home: const HomeScreen(),
    );
  }
}

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('SUDAN DESIGN STUDIO PRO'), centerTitle: true),
      body: Center(
        child: ElevatedButton(
          onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const EditorEnginePage())),
          child: const Text('فتح المحرك الموحد'),
        ),
      ),
    );
  }
}
