import 'package:flutter/cupertino.dart';
import 'package:go_router/go_router.dart';

import '../../features/ai_exam/presentation/ai_exam_setup_screen.dart';
import '../../features/auth/presentation/login_screen.dart';
import '../../features/auth/presentation/signup_screen.dart';
import '../../features/auth/presentation/whatsapp_verify_screen.dart';
import '../../features/chat/presentation/chat_screen.dart';
import '../../features/exams/presentation/exams_screen.dart';
import '../../features/library/presentation/library_screen.dart';
import '../../features/onboarding/presentation/age_terms_screen.dart';
import '../../features/onboarding/presentation/curriculum_screen.dart';
import '../../features/onboarding/presentation/grade_screen.dart';
import '../../features/onboarding/presentation/onboarding_screen.dart';
import '../../features/profile/presentation/profile_screen.dart';
import '../../features/settings/presentation/settings_detail_screens.dart';
import '../../features/settings/presentation/settings_screen.dart';
import '../../features/study_coach/presentation/study_coach_screen.dart';

class AppRoutes {
  static const String onboarding = '/onboarding';
  static const String login = '/login';
  static const String signup = '/signup';
  static const String whatsappVerify = '/whatsapp-verify';
  static const String onboardingCurriculum = '/onboarding/curriculum';
  static const String onboardingGrade = '/onboarding/grade';
  static const String onboardingAgeTerms = '/onboarding/age-terms';
  static const String chat = '/chat';
  static const String library = '/library';
  static const String exams = '/exams';
  static const String profile = '/profile';
  static const String settings = '/settings';
  static const String billing = '/billing';
  static const String usage = '/usage';
  static const String aiExam = '/ai-exam';
  static const String studyCoach = '/study-coach';
}

GoRouter createAppRouter({String initialLocation = AppRoutes.onboarding}) {
  return GoRouter(
    initialLocation: initialLocation,
    routes: [
      GoRoute(
        path: AppRoutes.onboarding,
        pageBuilder: (context, state) => const CupertinoPage(
          child: OnboardingScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.chat,
        pageBuilder: (context, state) => const CupertinoPage(
          child: ChatScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.login,
        pageBuilder: (context, state) => const CupertinoPage(
          child: LoginScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.signup,
        pageBuilder: (context, state) => const CupertinoPage(
          child: SignupScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.whatsappVerify,
        pageBuilder: (context, state) {
          final extra = state.extra;
          String phone = '+252 61 000 0000';
          String nextRoute = AppRoutes.onboardingCurriculum;
          if (extra is String) {
            phone = extra;
          } else if (extra is Map<String, dynamic>) {
            phone = extra['phone'] as String? ?? phone;
            nextRoute = extra['nextRoute'] as String? ?? nextRoute;
          }
          return CupertinoPage(
            child: WhatsAppVerifyScreen(
              phone: phone,
              nextRoute: nextRoute,
            ),
          );
        },
      ),
      GoRoute(
        path: AppRoutes.onboardingCurriculum,
        pageBuilder: (context, state) => const CupertinoPage(
          child: CurriculumScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.onboardingGrade,
        pageBuilder: (context, state) => const CupertinoPage(
          child: GradeScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.onboardingAgeTerms,
        pageBuilder: (context, state) => const CupertinoPage(
          child: AgeTermsScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.library,
        pageBuilder: (context, state) => const CupertinoPage(
          child: LibraryScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.exams,
        pageBuilder: (context, state) => const CupertinoPage(
          child: ExamsScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.profile,
        pageBuilder: (context, state) => const CupertinoPage(
          child: ProfileScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.settings,
        pageBuilder: (context, state) => const CupertinoPage(
          child: SettingsScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.billing,
        pageBuilder: (context, state) => const CupertinoPage(
          child: BillingScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.usage,
        pageBuilder: (context, state) => const CupertinoPage(
          child: UsageLimitsScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.aiExam,
        pageBuilder: (context, state) => const CupertinoPage(
          child: AiExamSetupScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.studyCoach,
        pageBuilder: (context, state) => const CupertinoPage(
          child: StudyCoachScreen(),
        ),
      ),
    ],
  );
}

final GoRouter appRouter = createAppRouter();
