import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'core/network/auth_api_service.dart';
import 'core/router/app_router.dart';
import 'core/storage/session_provider.dart';
import 'core/theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final persisted = await StudentNotifier.loadPersistedState();
  final initialLocation = !persisted.isLoggedIn
      ? AppRoutes.onboarding
      : (persisted.acceptedTerms
          ? AppRoutes.chat
          : AppRoutes.onboardingCurriculum);
  final router = createAppRouter(initialLocation: initialLocation);
  final container = ProviderContainer(
    overrides: [
      studentProvider.overrideWith((_) => StudentNotifier(persisted)),
    ],
  );

  if (persisted.isLoggedIn && AuthApiService.isConfigured) {
    unawaited(() async {
      try {
        final me = await AuthApiService.instance.getMe();
        if (me == null) {
          container.read(studentProvider.notifier).logout();
          router.go(AppRoutes.login);
        } else {
          container.read(studentProvider.notifier).completeAuth(
                name: me.name,
                phone: me.phone,
                email: me.email,
                acceptedTerms: me.acceptedTerms,
              );
        }
      } catch (_) {
        // Keep cached offline session intact if server is unreachable.
      }
    }());
  }

  runApp(
    UncontrolledProviderScope(
      container: container,
      child: AqoonleApp(router: router),
    ),
  );
}

class AqoonleApp extends ConsumerWidget {
  final GoRouter? router;

  const AqoonleApp({super.key, this.router});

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
      routerConfig: router ?? appRouter,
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
