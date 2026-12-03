import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(
    const ProviderScope(
      child: AqoonleApp(),
    ),
  );
}

class AqoonleApp extends StatelessWidget {
  const AqoonleApp({super.key});

  @override
  Widget build(BuildContext context) {
    return CupertinoApp.router(
      title: 'Aqoonle',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      routerConfig: appRouter,
      builder: (context, child) {
        // Automatically match system brightness for Cupertino
        final brightness = MediaQuery.of(context).platformBrightness;
        return CupertinoTheme(
          data: brightness == Brightness.dark
              ? AppTheme.darkTheme
              : AppTheme.lightTheme,
          child: child ?? const SizedBox.shrink(),
        );
      },
    );
  }
}
