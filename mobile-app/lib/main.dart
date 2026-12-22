import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'core/network/auth_api_service.dart';
import 'core/router/app_router.dart';
import 'core/storage/session_provider.dart';
import 'core/theme/app_theme.dart';
import 'shared/widgets/app_lock_overlay.dart';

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

class AqoonleApp extends ConsumerStatefulWidget {
  final GoRouter? router;

  const AqoonleApp({super.key, this.router});

  @override
  ConsumerState<AqoonleApp> createState() => _AqoonleAppState();
}

class _AqoonleAppState extends ConsumerState<AqoonleApp>
    with WidgetsBindingObserver {
  bool _isLocked = false;
  DateTime? _backgroundedAt;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final s = ref.read(studentProvider);
    if (s.isLoggedIn && s.appLockEnabled && (s.appLockPin?.length == 4)) {
      _isLocked = true;
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final s = ref.read(studentProvider);
    if (!s.isLoggedIn || !s.appLockEnabled || s.appLockPin?.length != 4) {
      if (_isLocked) setState(() => _isLocked = false);
      return;
    }

    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden) {
      _backgroundedAt ??= DateTime.now();
      // If "Immediately" (0s) is selected, lock immediately upon leaving!
      if (s.appLockTimeoutSeconds == 0 && !_isLocked) {
        setState(() => _isLocked = true);
      }
    } else if (state == AppLifecycleState.resumed) {
      final leftAt = _backgroundedAt;
      _backgroundedAt = null;
      if (leftAt != null) {
        final elapsed = DateTime.now().difference(leftAt).inSeconds;
        if (elapsed >= s.appLockTimeoutSeconds && !_isLocked) {
          setState(() => _isLocked = true);
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final brightnessOverride = ref.watch(
      studentProvider.select((s) => s.brightnessOverride),
    );
    final student = ref.watch(studentProvider);

    return CupertinoApp.router(
      title: 'Aqoonle',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      scrollBehavior: const _NoScrollbarBehavior(),
      routerConfig: widget.router ?? appRouter,
      builder: (context, child) {
        final brightness =
            brightnessOverride ?? MediaQuery.of(context).platformBrightness;
        return CupertinoTheme(
          data: brightness == Brightness.dark
              ? AppTheme.darkTheme
              : AppTheme.lightTheme,
          child: SelectionContainer.disabled(
            child: Stack(
              fit: StackFit.expand,
              children: [
                child ?? const SizedBox.shrink(),
                if (_isLocked &&
                    student.isLoggedIn &&
                    student.appLockEnabled &&
                    student.appLockPin != null)
                  LiquidGlassPinScreen(
                    title: 'Aqoonle Waa Xidhan Yahay',
                    subtitle: 'Geli 4-ta lambar ee PIN-kaaga',
                    expectedPin: student.appLockPin,
                    onUnlocked: () {
                      setState(() => _isLocked = false);
                    },
                  ),
              ],
            ),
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
