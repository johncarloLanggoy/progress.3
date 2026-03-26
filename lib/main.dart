import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'services/theme_manager.dart';
import 'services/app_state.dart';
import 'services/firebase_service.dart';
import 'screens/auth/auth_gate.dart';
import 'screens/main_screen.dart';
import 'utils/colors.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  const firebaseOptions = FirebaseOptions(
    apiKey: "AIzaSyCcpmlOkKBfyb_wtL4WDS9YXzLbbMNpKuk",
    appId: "1:834006094629:web:6ce2d588d56dbb3e1f80cc",
    messagingSenderId: "834006094629",
    projectId: "blynk-social-app",
    authDomain: "blynk-social-app.firebaseapp.com",
    storageBucket: "blynk-social-app.firebasestorage.app",
  );

  try {
    await Firebase.initializeApp(options: firebaseOptions);
    print('Firebase initialized successfully');
  } catch (e) {
    print('Error initializing Firebase: $e');
  }

  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
  ));

  runApp(const BlynkApp());
}

class BlynkApp extends StatefulWidget {
  const BlynkApp({super.key});
  @override
  State<BlynkApp> createState() => _BlynkAppState();
}

class _BlynkAppState extends State<BlynkApp> {
  bool _isLoggedIn = false;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _checkAuthState();
    ThemeManager().addListener(_rebuild);
  }

  void _rebuild() => setState(() {});

  void _checkAuthState() {
    // Listen to auth state changes
    FirebaseAuth.instance.authStateChanges().listen((User? user) async {
      if (user != null) {
        // User is logged in
        try {
          final userData = await FirebaseService.getUserData(user.uid);
          if (userData != null) {
            AppState.setCurrentUser(userData);
            AppState.initializeListeners(user.uid);
          }
          setState(() {
            _isLoggedIn = true;
            _isLoading = false;
          });
        } catch (e) {
          print('Error loading user data: $e');
          setState(() {
            _isLoggedIn = false;
            _isLoading = false;
          });
        }
      } else {
        // User is logged out
        AppState.clearAll(); // Clear app state
        setState(() {
          _isLoggedIn = false;
          _isLoading = false;
        });
      }
    });
  }

  void _onAuthChanged() {
    setState(() {
      _isLoggedIn = FirebaseAuth.instance.currentUser != null;
    });
  }

  @override
  void dispose() {
    ThemeManager().removeListener(_rebuild);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'BLYNK',
      theme: _buildMaterialTheme(),
      home: _isLoading
          ? const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      )
          : _isLoggedIn
          ? MainScreen(
        onLogout: _onAuthChanged,
      )
          : AuthGate(onAuthChanged: _onAuthChanged),
    );
  }

  ThemeData _buildMaterialTheme() {
    final isDark = ThemeManager().mode != BlynkThemeMode.light;
    return (isDark ? ThemeData.dark() : ThemeData.light()).copyWith(
      scaffoldBackgroundColor: BK.bg,
      colorScheme: (isDark ? const ColorScheme.dark() : const ColorScheme.light())
          .copyWith(primary: BK.accent),
      dialogBackgroundColor: BK.card,
    );
  }
}