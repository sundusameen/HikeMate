import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'firebase_options.dart';
import 'screens/main_navigation_screen.dart';
import 'state/hike_state.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  } catch (e) {
    if (kDebugMode) {
      debugPrint('Firebase initialization skipped (running with local fallback): $e');
    }
  }
  runApp(const HikeMateApp());
}

class HikeMateApp extends StatefulWidget {
  const HikeMateApp({super.key});

  @override
  State<HikeMateApp> createState() => _HikeMateAppState();
}

class _HikeMateAppState extends State<HikeMateApp> {
  late final HikeState _hikeState;

  @override
  void initState() {
    super.initState();
    _hikeState = HikeState();
    _hikeState.initializeCloudSync();
  }

  @override
  void dispose() {
    _hikeState.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return HikeScope(
      state: _hikeState,
      child: MaterialApp(
        title: 'HikeMate',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        home: const MainNavigationScreen(),
      ),
    );
  }
}
