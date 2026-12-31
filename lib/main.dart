import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'providers/theme_provider.dart';
import 'router.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Supabase.initialize(
    url: 'https://acqrgttjjotjusjbnbik.supabase.co',
    publishableKey: 'sb_publishable_6QqFscrjBGkcXJ0vMODKkw_T5jLtzSz',
  );

  final prefs = await SharedPreferences.getInstance();
  runApp(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
      ],
      child: const ExposureXApp(),
    ),
  );
}

class ExposureXApp extends ConsumerWidget {
  const ExposureXApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeModeProvider);
    final palette = ref.watch(themePaletteProvider);
    final router = ref.watch(routerProvider);

    return MaterialApp.router(
      title: 'ExposureX',
      debugShowCheckedModeBanner: false,
      themeMode: themeMode,
      theme: AppTheme.light(palette: palette),
      darkTheme: AppTheme.dark(palette: palette),
      routerConfig: router,
    );
  }
}
