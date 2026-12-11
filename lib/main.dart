import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'data/kunjungan_repository.dart';
import 'pages/auth_page.dart';
import 'pages/main_shell.dart';
import 'pages/splash_page.dart';

const String themeKey = 'posyandu_theme';
const String supabaseUrl = String.fromEnvironment('SUPABASE_URL');
const String supabaseKey = String.fromEnvironment('SUPABASE_KEY');
const Color warnaUtama = Color(0xFF0F766E);

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const PosyanduApp());
}

class _AppBootstrap {
  final KunjunganRepository repo;
  _AppBootstrap(this.repo);
}

class PosyanduApp extends StatefulWidget {
  const PosyanduApp({super.key});

  @override
  State<PosyanduApp> createState() => _PosyanduAppState();
}

class _PosyanduAppState extends State<PosyanduApp> {
  late final Future<_AppBootstrap> _initFuture;
  final _prefs = SharedPreferencesAsync();
  bool _isDark = false;

  @override
  void initState() {
    super.initState();
    _initFuture = _initializeApp();
  }

  Future<_AppBootstrap> _initializeApp() async {
    if (supabaseUrl.isEmpty || supabaseKey.isEmpty) {
      throw Exception(
        'SUPABASE_URL atau SUPABASE_KEY belum diatur. Jalankan dengan '
        '--dart-define-from-file=supabase.json',
      );
    }
    final savedTheme = await _prefs.getString(themeKey);

    await Supabase.initialize(url: supabaseUrl, publishableKey: supabaseKey);
    final repo = KunjunganRepository(Supabase.instance.client);
    await repo.initDatabase();

    // Jeda singkat agar transisi dari native splash ke Flutter terasa halus
    await Future<void>.delayed(const Duration(milliseconds: 900));

    if (mounted) setState(() => _isDark = savedTheme == 'dark');
    return _AppBootstrap(repo);
  }

  Future<void> _toggleTheme(bool darkValue) async {
    setState(() => _isDark = darkValue);
    await _prefs.setString(themeKey, darkValue ? 'dark' : 'light');
  }

  @override
  Widget build(BuildContext context) {
    ThemeData buildTheme(Brightness b) => ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(seedColor: warnaUtama, brightness: b),
    );

    return MaterialApp(
      title: 'Posyandu Digital',
      debugShowCheckedModeBanner: false,
      themeMode: _isDark ? ThemeMode.dark : ThemeMode.light,
      theme: buildTheme(Brightness.light),
      darkTheme: buildTheme(Brightness.dark),
      home: FutureBuilder<_AppBootstrap>(
        future: _initFuture,
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const SplashPage();
          }
          if (snap.hasError || !snap.hasData) {
            return SplashPage(errorMessage: snap.error.toString());
          }
          final boot = snap.data!;
          return StreamBuilder<AuthState>(
            stream: Supabase.instance.client.auth.onAuthStateChange,
            builder: (context, _) {
              final session = Supabase.instance.client.auth.currentSession;
              if (session == null) {
                return const AuthPage();
              }
              // ValueKey memaksa MainShell dibuat ulang saat kader berganti,
              // sehingga state milik kader sebelumnya tidak terbawa.
              return MainShell(
                key: ValueKey(session.user.id),
                repo: boot.repo,
                user: session.user,
                isDark: _isDark,
                onThemeChanged: _toggleTheme,
              );
            },
          );
        },
      ),
    );
  }
}
