import 'dart:io' show Platform;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:voter_pro_flutter/core/env_config.dart';
import 'package:voter_pro_flutter/core/router.dart';
import 'package:voter_pro_flutter/core/theme.dart';
import 'package:voter_pro_flutter/l10n/app_localizations.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:voter_pro_flutter/providers/language_provider.dart';
import 'package:voter_pro_flutter/providers/theme_provider.dart';
import 'package:voter_pro_flutter/services/sqlite_init_stub.dart'
    if (dart.library.io) 'package:voter_pro_flutter/services/sqlite_init_io.dart'
    if (dart.library.js_interop) 'package:voter_pro_flutter/services/sqlite_init_web.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await ensureSqlitePlatformInitialized();

  // Lock to portrait mode only on mobile platforms; desktop/web resize freely
  if (!kIsWeb && (Platform.isAndroid || Platform.isIOS)) {
    await SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
    ]);
  }

  // Load .env configuration and initialize Supabase
  await EnvConfig.load();
  await Supabase.initialize(
    url: EnvConfig.supabaseUrl,
    anonKey: EnvConfig.supabaseAnonKey,
  );

  runApp(const ProviderScope(child: VoterProApp()));
}

class VoterProApp extends ConsumerWidget {
  const VoterProApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final locale = ref.watch(languageProvider);
    final router = ref.watch(routerProvider);

    return MaterialApp.router(
      onGenerateTitle: (context) =>
          AppLocalizations.of(context)?.appName ?? 'Votors Pro',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: ref.watch(themeProvider),
      locale: locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      routerConfig: router);
  }
}
