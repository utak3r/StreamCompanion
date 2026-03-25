import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:media_kit/media_kit.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'providers/app_provider.dart';
import 'services/obs_service.dart';
import 'services/discovery_service.dart';
import 'services/storage_service.dart';
import 'ui/screens/connection_screen.dart';
import 'ui/screens/main_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  MediaKit.ensureInitialized();
  
  final prefs = await SharedPreferences.getInstance();
  final storageService = StorageService(prefs);
  final obsService = ObsService();
  final discoveryService = DiscoveryService();

  runApp(
    MultiProvider(
      providers: [
        Provider.value(value: storageService),
        Provider.value(value: obsService),
        Provider.value(value: discoveryService),
        ChangeNotifierProvider(
          create: (_) => AppProvider(
            obsService: obsService,
            discoveryService: discoveryService,
            storageService: storageService,
          ),
        ),
      ],
      child: const StreamCompanionApp(),
    ),
  );
}

class StreamCompanionApp extends StatelessWidget {
  const StreamCompanionApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'StreamCompanion',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        primaryColor: const Color(0xFF1E1E1E),
        scaffoldBackgroundColor: const Color(0xFF121212),
        cardColor: const Color(0xFF1E1E1E),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFF1E1E1E),
          elevation: 0,
        ),
        colorScheme: ColorScheme.dark(
          primary: Colors.blueAccent,
          secondary: Colors.tealAccent,
          surface: const Color(0xFF1E1E1E),
          error: Colors.redAccent,
        ),
        useMaterial3: true,
      ),
      home: Consumer<AppProvider>(
        builder: (context, provider, _) {
          return provider.isConnected ? const MainScreen() : const ConnectionScreen();
        },
      ),
    );
  }
}
