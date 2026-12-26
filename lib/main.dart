import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'core/database/app_database.dart';
import 'core/database/demo_data.dart';
import 'core/database/demo_photos.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'core/providers/preferences_provider.dart';

import 'app/app.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final preferences = await SharedPreferences.getInstance();
  if (kDebugMode && preferences.getBool('demo_photos_v1') != true) {
    final database = AppDatabase();
    try {
      await seedDemoData(database);
      await attachDemoPhotos(database);
      await preferences.setBool('demo_data_v1', true);
      await preferences.setBool('demo_photos_v1', true);
    } finally {
      await database.close();
    }
  }
  if (kDebugMode && preferences.getBool('demo_data_v1') != true) {
    final database = AppDatabase();
    try {
      await seedDemoData(database);
      await preferences.setBool('demo_data_v1', true);
    } finally {
      await database.close();
    }
  }
  runApp(ProviderScope(
    overrides: [preferencesProvider.overrideWithValue(preferences)],
    child: const HayThiStudioApp(),
  ));
}
