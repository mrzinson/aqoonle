import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/router/app_router.dart';
import 'core/storage/session_provider.dart';
import 'core/theme/app_theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(
    const ProviderScope(
      child: AqoonleApp(),
    ),
  );
}

class AqoonleApp extends ConsumerWidget {
  const AqoonleApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final brightnessOverride = ref.watch(
      studentProvider.select((s) => s.brightnessOverride),
    );

    return CupertinoApp.router(
      title: 'Aqoonle',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      scrollBehavior: const _NoScrollbarBehavior(),
      routerConfig: appRouter,
      builder: (context, child) {
        final brightness =
            brightnessOverride ?? MediaQuery.of(context).platformBrightness;
        return CupertinoTheme(
          data: brightness == Brightness.dark
              ? AppTheme.darkTheme
              : AppTheme.lightTheme,
          child: SelectionContainer.disabled(
            child: child ?? const SizedBox.shrink(),
          ),
        );
      },
    );
  }
}

class _NoScrollbarBehavior extends CupertinoScrollBehavior {
  const _NoScrollbarBehavior();

  @override
  Widget buildScrollbar(
    BuildContext context,
    Widget child,
    ScrollableDetails details,
  ) {
    return child;
  }
}
