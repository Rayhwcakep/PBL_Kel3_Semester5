import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'app.dart';
import 'core/config/app_config.dart';
import 'state/compare_provider.dart';
import 'state/feature_catalog_provider.dart';
import 'state/player_provider.dart';
import 'state/scouting_provider.dart';
import 'state/shortlist_provider.dart';
import 'state/tactics_provider.dart';
import 'state/theme_provider.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await AppConfig.loadSavedBaseUrl();
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => PlayerProvider()),
        ChangeNotifierProvider(create: (_) => ScoutingProvider()),
        ChangeNotifierProvider(create: (_) => FeatureCatalogProvider()),
        ChangeNotifierProvider(create: (_) => TacticsProvider()),
        ChangeNotifierProvider(create: (_) => ShortlistProvider()),
        ChangeNotifierProvider(create: (_) => CompareProvider()),
        ChangeNotifierProvider(create: (_) => ThemeProvider()),
      ],
      child: const ScoutApp(),
    ),
  );
}
