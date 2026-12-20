import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/network/auth_api_service.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/storage/session_provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../shared/widgets/ios_buttons.dart';
import '../../../../shared/widgets/ios_glass_pill.dart';
import '../../../../shared/widgets/ios_grouped_card.dart';
import '../../billing/data/billing_api_service.dart';
import '../../billing/domain/billing_models.dart';
import '../../billing/presentation/billing_provider.dart';
import '../../billing/presentation/widgets/mastercard_plan_card.dart';
import '../../billing/presentation/widgets/payment_checkout_sheet.dart';
import '../../chat/data/chat_api_service.dart';

/// Shared scaffold wrapper for Settings sub-pages using Aqoonle's floating iOS header.
class _SettingsSubScaffold extends StatelessWidget {
  final String title;
  final List<Widget> children;

  const _SettingsSubScaffold({
    required this.title,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
      backgroundColor: AppColors.background(context),
      child: Stack(
        children: [
          SafeArea(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.s16,
                72,
                AppSpacing.s16,
                AppSpacing.s40,
              ),
              children: children,
            ),
          ),
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: IosFloatingHeader(
              leading: IosGlassCircleButton(
                icon: CupertinoIcons.back,
                semanticLabel: 'Back',
                onPressed: () => Navigator.of(context).pop(),
              ),
              title: title,
            ),
          ),
        ],
      ),
    );
  }
}

/// 1. General Settings (App Language, Appearance, Haptic Feedback)
class GeneralSettingsScreen extends ConsumerWidget {
  const GeneralSettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final student = ref.watch(studentProvider);
    final notifier = ref.read(studentProvider.notifier);
    final accent = AppColors.primary(context);

    final themeModeLabel = student.brightnessOverride == null
        ? 'System'
        : (student.brightnessOverride == Brightness.dark ? 'Dark' : 'Light');

    return _SettingsSubScaffold(
      title: 'General',
      children: [
        IosGroupedSection(
          header: 'LANGUAGE & APPEARANCE',
          children: [
            _ChoiceRow(
              label: 'App Language',
              value: student.language == 'so' ? 'Af-Soomaali' : 'English',
              onTap: () {
                showCupertinoModalPopup<void>(
                  context: context,
                  builder: (ctx) => CupertinoActionSheet(
                    title: const Text('App Language'),
                    actions: [
                      CupertinoActionSheetAction(
                        onPressed: () {
                          notifier.setLanguage('en');
                          Navigator.of(ctx).pop();
                        },
                        child: const Text('English (Default)'),
                      ),
                      CupertinoActionSheetAction(
                        onPressed: () {
                          notifier.setLanguage('so');
                          Navigator.of(ctx).pop();
                        },
                        child: const Text('Af-Soomaali'),
                      ),
                    ],
                    cancelButton: CupertinoActionSheetAction(
                      isDefaultAction: true,
                      onPressed: () => Navigator.of(ctx).pop(),
                      child: const Text('Cancel'),
                    ),
                  ),
                );
              },
            ),
            _ChoiceRow(
              label: 'Appearance',
              value: themeModeLabel,
              onTap: () {
                showCupertinoModalPopup<void>(
                  context: context,
                  builder: (ctx) => CupertinoActionSheet(
                    title: const Text('Appearance'),
                    actions: [
                      CupertinoActionSheetAction(
                        onPressed: () {
                          notifier.setSystemTheme();
                          Navigator.of(ctx).pop();
                        },
                        child: const Text('System Default'),
                      ),
                      CupertinoActionSheetAction(
                        onPressed: () {
                          notifier.setDarkMode(false);
                          Navigator.of(ctx).pop();
                        },
                        child: const Text('Light Mode'),
                      ),
                      CupertinoActionSheetAction(
                        onPressed: () {
                          notifier.setDarkMode(true);
                          Navigator.of(ctx).pop();
                        },
                        child: const Text('Dark Mode'),
                      ),
                    ],
                    cancelButton: CupertinoActionSheetAction(
                      isDefaultAction: true,
                      onPressed: () => Navigator.of(ctx).pop(),
                      child: const Text('Cancel'),
                    ),
                  ),
                );
              },
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.s24),
        IosGroupedSection(
          header: 'INTERACTION',
          children: [
            _SwitchRow(
              label: 'Haptic Feedback',
              value: student.hapticsEnabled,
              accent: accent,
              onChanged: notifier.setHapticsEnabled,
            ),
            _SwitchRow(
              label: 'Textbooks Only by Default',
              value: student.textbooksOnly,
              accent: accent,
              onChanged: notifier.toggleTextbooksOnly,
            ),
          ],
        ),
      ],
    );
  }
}

/// 2. Billing & Plan Screen
class BillingScreen extends ConsumerStatefulWidget {
  const BillingScreen({super.key});

  @override
  ConsumerState<BillingScreen> createState() => _BillingScreenState();
}

class _BillingScreenState extends ConsumerState<BillingScreen> {
  bool _refreshing = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(billingProvider.notifier).refresh();
    });
  }

  Future<void> _refreshStatus() async {
    setState(() => _refreshing = true);
    await ref.read(billingProvider.notifier).refresh();
    if (mounted) setState(() => _refreshing = false);
  }

  Future<void> _openSupportWhatsApp(String phone) async {
    final clean = phone.replaceAll(RegExp(r'[^0-9]'), '');
    final uri = Uri.parse(
      'https://wa.me/$clean?text=${Uri.encodeComponent("Asc, waxaan u baahanahay caawimo ku saabsan lacag-bixinta Aqoonle.")}',
    );
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  int _planRank(String plan) {
    switch (plan) {
      case 'starter':
        return 1;
      case 'plus':
        return 2;
      case 'pro':
        return 3;
      default:
        return 0;
    }
  }

  @override
  Widget build(BuildContext context) {
    final billing = ref.watch(billingProvider);
    final accent = AppColors.primary(context);
    final latest = billing.latestPayment;
    final currentRank = _planRank(billing.plan);

    return _SettingsSubScaffold(
      title: 'Billing & Plan',
      children: [
        // Live Payment Request Status Banner
        if (latest != null) ...[
          _PaymentStatusBanner(
            payment: latest,
            refreshing: _refreshing,
            onRefresh: _refreshStatus,
            onContactSupport: () =>
                _openSupportWhatsApp(billing.supportWhatsapp),
          ),
          const SizedBox(height: AppSpacing.s16),
        ],

        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: AppSpacing.s8),
          child: Text(
            'DOORO QORSHAYAASHA AQOONLE',
            style: AppTypography.caption(context),
          ),
        ),

        for (final plan in BillingApiService.plans) ...[
          _PlanOptionCard(
            plan: plan,
            isCurrent: billing.plan == plan.id && billing.isActive,
            isDowngradeLocked:
                billing.isActive && _planRank(plan.id) < currentRank,
            activePlanName: billing.planName,
            accent: accent,
            onSelect: () async {
              final created = await showPaymentCheckoutSheet(
                context: context,
                plan: plan,
              );
              if (created != null && mounted) {
                await _refreshStatus();
              }
            },
          ),
          const SizedBox(height: AppSpacing.s12),
        ],

        const SizedBox(height: AppSpacing.s8),
        const IosGroupedSection(
          header: 'ACCEPTED MOBILE MONEY',
          children: [
            _StaticInfoRow(label: 'Zaad (USD & SL.Sh)', value: '637930329'),
            _StaticInfoRow(label: 'eDahab (USD & SL.Sh)', value: '659119779'),
            _StaticInfoRow(label: 'EVC Plus (USD)', value: '637930329'),
          ],
        ),
      ],
    );
  }
}

class _PaymentStatusBanner extends StatelessWidget {
  final PaymentRequestModel payment;
  final bool refreshing;
  final VoidCallback onRefresh;
  final VoidCallback onContactSupport;

  const _PaymentStatusBanner({
    required this.payment,
    required this.refreshing,
    required this.onRefresh,
    required this.onContactSupport,
  });

  @override
  Widget build(BuildContext context) {
    final isPending = payment.status == 'pending';
    final isRejected = payment.status == 'rejected';
    final color = isPending
        ? AppColors.warning
        : (isRejected ? AppColors.destructive : AppColors.success);
    final title = isPending
        ? 'Dalabkaagu wuu sugayaa xaqiijin'
        : isRejected
            ? 'Lacagta lama xaqiijin'
            : 'Qorshahaaga waa la furay!';
    final subtitle = isPending
        ? '${payment.plan.toUpperCase()} · ${payment.senderPhone} (Admin-ka ayaa eegaya)'
        : isRejected
            ? (payment.adminNote ??
                'Lacagta lagaama hayo, fadlan soo dir ama la xidhiidh caawinta.')
            : '${payment.plan.toUpperCase()} waa diyaar!';

    return IosCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                isPending
                    ? CupertinoIcons.time
                    : isRejected
                        ? CupertinoIcons.exclamationmark_circle_fill
                        : CupertinoIcons.checkmark_seal_fill,
                color: color,
                size: 20,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: AppTypography.headline(context).copyWith(color: color),
                ),
              ),
              if (isPending)
                CupertinoButton(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  onPressed: refreshing ? null : onRefresh,
                  child: refreshing
                      ? const CupertinoActivityIndicator(radius: 8)
                      : Text(
                          'Refresh',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppColors.primary(context),
                          ),
                        ),
                ),
            ],
          ),
          const SizedBox(height: 6),
          Text(subtitle, style: AppTypography.subhead(context)),
          if (isRejected) ...[
            const SizedBox(height: AppSpacing.s12),
            SizedBox(
              width: double.infinity,
              child: CupertinoButton(
                color: AppColors.success,
                borderRadius: BorderRadius.circular(12),
                padding: const EdgeInsets.symmetric(vertical: 11),
                onPressed: onContactSupport,
                child: const Text(
                  'La xidhiidh Caawinta (WhatsApp)',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: CupertinoColors.white,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _PlanOptionCard extends StatelessWidget {
  final BillingPlanSpec plan;
  final bool isCurrent;
  final bool isDowngradeLocked;
  final String activePlanName;
  final Color accent;
  final VoidCallback onSelect;

  const _PlanOptionCard({
    required this.plan,
    required this.isCurrent,
    this.isDowngradeLocked = false,
    this.activePlanName = '',
    required this.accent,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    final isPro = plan.id == 'pro';
    return Container(
      padding: const EdgeInsets.all(AppSpacing.s16),
      decoration: BoxDecoration(
        color: AppColors.cardBackground(context),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: (isCurrent || isPro)
              ? accent.withValues(alpha: isCurrent ? 0.85 : 0.45)
              : AppColors.separator(context),
          width: isCurrent ? 1.4 : 0.7,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(plan.name, style: AppTypography.title2(context)),
              const SizedBox(width: 8),
              if (isPro)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
                  ),
                  child: Text(
                    'BEST QUALITY',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: accent,
                    ),
                  ),
                ),
              const Spacer(),
              Text(
                '\$${plan.priceUsd.toStringAsFixed(2)}',
                style: AppTypography.title2(context).copyWith(color: accent),
              ),
              Text(
                ' / ${plan.periodLabel}',
                style: AppTypography.caption(context),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(plan.summary, style: AppTypography.subhead(context)),
          const SizedBox(height: AppSpacing.s12),
          for (final feat in plan.features)
            Padding(
              padding: const EdgeInsets.only(bottom: 5),
              child: Row(
                children: [
                  Icon(
                    CupertinoIcons.checkmark_circle_fill,
                    size: 16,
                    color: accent,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(feat, style: AppTypography.footnote(context)),
                  ),
                ],
              ),
            ),
          const SizedBox(height: AppSpacing.s12),
          SizedBox(
            width: double.infinity,
            child: isDowngradeLocked
                ? CupertinoButton(
                    color: AppColors.separator(context),
                    borderRadius: BorderRadius.circular(14),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    onPressed: null,
                    child: Text(
                      'Waxaad ku jirtaa $activePlanName',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: AppColors.secondaryLabel(context),
                      ),
                    ),
                  )
                : IosPrimaryButton(
                    label: isCurrent
                        ? 'Cusboonaysii (${plan.name})'
                        : 'Dooro ${plan.name}',
                    onPressed: onSelect,
                  ),
          ),
        ],
      ),
    );
  }
}

/// 3. Usage & Limits Screen
class UsageLimitsScreen extends ConsumerStatefulWidget {
  const UsageLimitsScreen({super.key});

  @override
  ConsumerState<UsageLimitsScreen> createState() => _UsageLimitsScreenState();
}

class _UsageLimitsScreenState extends ConsumerState<UsageLimitsScreen> {
  List<PaymentRequestModel> _payments = const [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await ref.read(billingProvider.notifier).refresh();
      final list = await BillingApiService.instance.fetchPayments();
      if (mounted) setState(() => _payments = list);
    });
  }

  @override
  Widget build(BuildContext context) {
    final student = ref.watch(studentProvider);
    final billing = ref.watch(billingProvider);
    final accent = AppColors.primary(context);
    final ratio = (billing.remainingPercent / 100.0).clamp(0.0, 1.0);
    final isFree = billing.plan == 'free_trial';

    return _SettingsSubScaffold(
      title: 'Usage & Limits',
      children: [
        MastercardPlanCard(
          status: billing,
          studentName: student.name ?? 'Ardayga Aqoonle',
        ),
        const SizedBox(height: AppSpacing.s16),
        IosCard(
          child: TweenAnimationBuilder<double>(
            tween: Tween<double>(begin: 0, end: ratio),
            duration: const Duration(milliseconds: 700),
            curve: Curves.easeOutCubic,
            builder: (context, value, _) {
              return Column(
                children: [
                  SizedBox(
                    width: 118,
                    height: 118,
                    child: CustomPaint(
                      painter: _UsageCirclePainter(
                        progress: value,
                        trackColor: AppColors.separator(context),
                        progressColor: billing.remainingPercent <= 15
                            ? AppColors.warning
                            : accent,
                      ),
                      child: Center(
                        child: Text(
                          '${(value * 100).round()}%',
                          style: AppTypography.title1(context).copyWith(
                            color: accent,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.s16),
                  Text(
                    isFree
                        ? '${billing.trialMessagesUsedToday} / ${billing.trialDailyLimit} su’aalood maanta'
                        : '${billing.planName} Plan (\$${billing.planPriceUsd.toStringAsFixed(2)}) · ${billing.remainingPercent}% haray',
                    style: AppTypography.headline(context),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    isFree
                        ? 'Free Trial · Wuxuu dib u furmaa habeen barkii'
                        : billing.isExpired
                            ? 'Qorshahaagu wuu dhacay'
                            : '${billing.planName} Plan · ${billing.daysLeft} maalmood ayaa haray',
                    style: AppTypography.footnote(context),
                    textAlign: TextAlign.center,
                  ),
                ],
              );
            },
          ),
        ),
        const SizedBox(height: AppSpacing.s24),
        IosGroupedSection(
          header: 'QUOTA & ACCESS',
          children: [
            _StaticInfoRow(label: 'Active Plan', value: billing.planName),
            _StaticInfoRow(
              label: 'Total Questions Asked',
              value: '${billing.messagesUsed}',
            ),
            _StaticInfoRow(
              label: 'Ask AI (Books & Exams)',
              value: billing.canUseAskAi ? 'Furan ✓' : 'Plus / Pro',
            ),
            _StaticInfoRow(
              label: 'Images in Chat',
              value: billing.canUseImages ? 'Furan ✓' : 'Starter+',
            ),
          ],
        ),
        if (_payments.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.s24),
          IosGroupedSection(
            header: 'PAYMENT REQUESTS',
            children: [
              for (final p in _payments)
                _StaticInfoRow(
                  label:
                      '${p.plan.toUpperCase()} (${p.provider.toUpperCase()})',
                  value:
                      '${p.currency == 'SLSH' ? 'SL.Sh ${p.amountLocal.round()}' : '\$${p.amountUsd.toStringAsFixed(2)}'} · ${p.status.toUpperCase()}',
                ),
            ],
          ),
        ],
      ],
    );
  }
}

class _UsageCirclePainter extends CustomPainter {
  final double progress;
  final Color trackColor;
  final Color progressColor;

  const _UsageCirclePainter({
    required this.progress,
    required this.trackColor,
    required this.progressColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width - 10) / 2;

    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = trackColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 9,
    );

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      2 * math.pi * progress,
      false,
      Paint()
        ..color = progressColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 9
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant _UsageCirclePainter oldDelegate) =>
      oldDelegate.progress != progress;
}

/// 4. Notifications Screen
class NotificationsScreen extends ConsumerWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final student = ref.watch(studentProvider);
    final notifier = ref.read(studentProvider.notifier);
    final accent = AppColors.primary(context);

    return _SettingsSubScaffold(
      title: 'Notifications',
      children: [
        IosGroupedSection(
          header: 'ALERTS',
          children: [
            _SwitchRow(
              label: 'Study Reminders',
              value: student.notificationsEnabled,
              accent: accent,
              onChanged: notifier.setNotificationsEnabled,
            ),
            const _StaticInfoRow(label: 'Exam Countdown', value: 'Enabled'),
            const _StaticInfoRow(
                label: 'New Curriculum Books', value: 'Enabled'),
          ],
        ),
      ],
    );
  }
}

/// 5. Security & Login (includes App Lock)
class SecurityScreen extends ConsumerWidget {
  const SecurityScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final student = ref.watch(studentProvider);
    final notifier = ref.read(studentProvider.notifier);
    final accent = AppColors.primary(context);

    return _SettingsSubScaffold(
      title: 'Security & Login',
      children: [
        IosGroupedSection(
          header: 'SIGN-IN METHODS',
          children: [
            _StaticInfoRow(
              label: 'WhatsApp Verification',
              value: student.phone ?? '+252 61 •••••••',
            ),
            const _StaticInfoRow(label: 'Google Account', value: 'Not linked'),
          ],
        ),
        const SizedBox(height: AppSpacing.s24),
        IosGroupedSection(
          header: 'APP LOCK',
          children: [
            _SwitchRow(
              label: 'Require Passcode / Face ID',
              value: student.appLockEnabled,
              accent: accent,
              onChanged: notifier.setAppLockEnabled,
            ),
            const _StaticInfoRow(
                label: 'Active Sessions', value: 'This device'),
          ],
        ),
      ],
    );
  }
}

/// 6. Safety Screen
class SafetyScreen extends StatelessWidget {
  const SafetyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const _SettingsSubScaffold(
      title: 'Safety',
      children: [
        IosGroupedSection(
          header: 'STUDY GUARDRAILS',
          children: [
            _StaticInfoRow(label: 'Curriculum Filtering', value: 'Strict'),
            _StaticInfoRow(label: 'Safe Study Mode', value: 'Always On'),
            _StaticInfoRow(label: 'Exam Integrity', value: 'Verified Only'),
          ],
        ),
      ],
    );
  }
}

/// 7. History & Data Screen (Improve App Toggle + Clear Chat History + Delete Account)
class HistoryDataScreen extends ConsumerWidget {
  const HistoryDataScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final student = ref.watch(studentProvider);
    final notifier = ref.read(studentProvider.notifier);
    final accent = AppColors.primary(context);

    return _SettingsSubScaffold(
      title: 'History & Data',
      children: [
        IosGroupedSection(
          header: 'DATA CONTROLS',
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.s16,
                vertical: AppSpacing.s12,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Improve Aqoonle for everyone',
                          style: AppTypography.callout(context),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Allow anonymized study questions to improve answer quality.',
                          style: AppTypography.footnote(context),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpacing.s12),
                  CupertinoSwitch(
                    value: student.improveModelData,
                    activeTrackColor: accent,
                    onChanged: (val) {
                      HapticFeedback.selectionClick();
                      notifier.setImproveModelData(val);
                    },
                  ),
                ],
              ),
            ),
            const _StaticInfoRow(label: 'Export Study Data', value: 'JSON'),
          ],
        ),
        const SizedBox(height: AppSpacing.s24),
        IosGroupedSection(
          header: 'DANGER ZONE',
          children: [
            _ActionRow(
              icon: CupertinoIcons.clear_thick_circled,
              label: 'Clear Chat History',
              color: AppColors.warning,
              onTap: () {
                showCupertinoDialog<void>(
                  context: context,
                  builder: (ctx) => CupertinoAlertDialog(
                    title: const Text('Clear Chat History?'),
                    content: const Text(
                      'All previous conversations in your sidebar will be permanently removed.',
                    ),
                    actions: [
                      CupertinoDialogAction(
                        child: const Text('Cancel'),
                        onPressed: () => Navigator.of(ctx).pop(),
                      ),
                      CupertinoDialogAction(
                        isDestructiveAction: true,
                        child: const Text('Clear All'),
                        onPressed: () {
                          notifier.clearAllThreads();
                          ChatApiService.instance.clearCache();
                          if (AuthApiService.isConfigured) {
                            ChatApiService.instance.clearAllThreads();
                          }
                          Navigator.of(ctx).pop();
                        },
                      ),
                    ],
                  ),
                );
              },
            ),
            _ActionRow(
              icon: CupertinoIcons.trash,
              label: 'Delete Account',
              color: AppColors.destructive,
              onTap: () {
                showCupertinoDialog<void>(
                  context: context,
                  builder: (ctx) => CupertinoAlertDialog(
                    title: const Text('Delete Account?'),
                    content: const Text(
                      'Your profile, exam attempts, and chat history will be permanently deleted.',
                    ),
                    actions: [
                      CupertinoDialogAction(
                        child: const Text('Cancel'),
                        onPressed: () => Navigator.of(ctx).pop(),
                      ),
                      CupertinoDialogAction(
                        isDestructiveAction: true,
                        child: const Text('Delete Account'),
                        onPressed: () async {
                          Navigator.of(ctx).pop();
                          try {
                            if (AuthApiService.isConfigured) {
                              await AuthApiService.instance.deleteAccount();
                            }
                            await ref
                                .read(billingProvider.notifier)
                                .resetOnLogout();
                            notifier.logout();
                            if (context.mounted) {
                              context.go(AppRoutes.login);
                            }
                          } on ApiFailure catch (e) {
                            if (!context.mounted) return;
                            showCupertinoDialog<void>(
                              context: context,
                              builder: (errCtx) => CupertinoAlertDialog(
                                title: const Text('Could Not Delete Account'),
                                content: Text(e.message),
                                actions: [
                                  CupertinoDialogAction(
                                    onPressed: () => Navigator.of(errCtx).pop(),
                                    child: const Text('OK'),
                                  ),
                                ],
                              ),
                            );
                          }
                        },
                      ),
                    ],
                  ),
                );
              },
            ),
          ],
        ),
      ],
    );
  }
}

/// 8. Storage Screen
class StorageScreen extends ConsumerWidget {
  const StorageScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final student = ref.watch(studentProvider);
    final notifier = ref.read(studentProvider.notifier);

    return _SettingsSubScaffold(
      title: 'Storage',
      children: [
        IosGroupedSection(
          header: 'DEVICE STORAGE',
          children: [
            _StaticInfoRow(
              label: 'Offline Textbooks',
              value: '${student.cachedMb.toStringAsFixed(1)} MB',
            ),
            const _StaticInfoRow(label: 'Cached Past Exams', value: '4.2 MB'),
          ],
        ),
        const SizedBox(height: AppSpacing.s24),
        IosGroupedSection(
          children: [
            _ActionRow(
              icon: CupertinoIcons.trash,
              label: 'Clear App Cache',
              color: AppColors.destructive,
              onTap: () {
                HapticFeedback.lightImpact();
                notifier.clearAppCache();
              },
            ),
          ],
        ),
      ],
    );
  }
}

/// 9. Help Center Screen (WhatsApp & Email Support)
class HelpCenterScreen extends StatelessWidget {
  const HelpCenterScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const _SettingsSubScaffold(
      title: 'Help Center',
      children: [
        IosGroupedSection(
          header: 'CONTACT SUPPORT',
          children: [
            _StaticInfoRow(
                label: 'WhatsApp Support', value: '+252 61 000 0000'),
            _StaticInfoRow(
                label: 'Email Support', value: 'support@aqoonle.com'),
            _StaticInfoRow(label: 'Response Time', value: 'Under 2 hours'),
          ],
        ),
      ],
    );
  }
}

/// 10. Report App Issue Screen
class ReportIssueScreen extends StatefulWidget {
  const ReportIssueScreen({super.key});

  @override
  State<ReportIssueScreen> createState() => _ReportIssueScreenState();
}

class _ReportIssueScreenState extends State<ReportIssueScreen> {
  final TextEditingController _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return _SettingsSubScaffold(
      title: 'Report App Issue',
      children: [
        IosCard(
          child: CupertinoTextField(
            controller: _controller,
            placeholder: 'Describe what happened...',
            maxLines: 5,
            minLines: 4,
            decoration: null,
            style: TextStyle(color: AppColors.label(context), fontSize: 16),
            placeholderStyle: TextStyle(
              color: AppColors.secondaryLabel(context),
              fontSize: 16,
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.s16),
        IosPrimaryButton(
          label: 'Send Report',
          onPressed: () => Navigator.of(context).pop(),
        ),
      ],
    );
  }
}

/// 11. Legal & About Screens (Terms of Use, Privacy Policy, About Aqoonle)
class TermsOfUseScreen extends StatelessWidget {
  const TermsOfUseScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return _SettingsSubScaffold(
      title: 'Terms of Use',
      children: [
        IosCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Aqoonle Terms of Use',
                  style: AppTypography.headline(context)),
              const SizedBox(height: AppSpacing.s8),
              Text(
                'Aqoonle provides curriculum-aligned textbook reading, national exam practice, and AI-assisted study explanations for Somali students. Content is intended strictly for educational study support.',
                style: AppTypography.body(context),
              ),
              const SizedBox(height: AppSpacing.s12),
              Text(
                'Students must use the platform responsibly and verify examination answers against official ministry guidelines.',
                style: AppTypography.subhead(context),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class PrivacyPolicyScreen extends StatelessWidget {
  const PrivacyPolicyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return _SettingsSubScaffold(
      title: 'Privacy Policy',
      children: [
        IosCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Aqoonle Privacy Policy',
                  style: AppTypography.headline(context)),
              const SizedBox(height: AppSpacing.s8),
              Text(
                'We collect only the information required to personalize your curriculum, grade level, and study history. Your phone number or email is used solely for authentication.',
                style: AppTypography.body(context),
              ),
              const SizedBox(height: AppSpacing.s12),
              Text(
                'You can clear your chat history or permanently delete your account at any time from Settings → History & Data.',
                style: AppTypography.subhead(context),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class AboutAqoonleScreen extends StatelessWidget {
  const AboutAqoonleScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final accent = AppColors.primary(context);

    return _SettingsSubScaffold(
      title: 'About Aqoonle',
      children: [
        IosCard(
          child: Column(
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: ShapeDecoration(
                  color: accent,
                  shape: AppSpacing.continuousShape(18),
                ),
                child: const Icon(
                  CupertinoIcons.book_fill,
                  color: CupertinoColors.white,
                  size: 32,
                ),
              ),
              const SizedBox(height: AppSpacing.s12),
              Text('Aqoonle', style: AppTypography.title2(context)),
              const SizedBox(height: 4),
              Text(
                'Version 1.0.0',
                style: AppTypography.footnote(context),
              ),
              const SizedBox(height: AppSpacing.s12),
              Text(
                'Built for Somali students across Somaliland and Somalia Federal curricula — combining official textbooks, national past exams, and curriculum-grounded AI tutoring.',
                style: AppTypography.subhead(context),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.s24),
        const IosGroupedSection(
          header: 'APP INFO',
          children: [
            _StaticInfoRow(
                label: 'Support Email', value: 'support@aqoonle.com'),
            _StaticInfoRow(label: 'Build', value: '1.0.0 (MVP)'),
          ],
        ),
      ],
    );
  }
}

/// Top-right Animated Frosted Help Dropdown Menu (matching Chat Overflow Menu design).
Future<void> showHelpOverflowMenu(BuildContext context) {
  return showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Close Help',
    barrierColor: CupertinoColors.black.withValues(alpha: 0.18),
    transitionDuration: const Duration(milliseconds: 230),
    pageBuilder: (dialogCtx, animation, _) {
      final isDark = AppColors.isDark(context);
      final topOffset = MediaQuery.of(context).padding.top + 60;
      final curved = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutCubic,
        reverseCurve: Curves.easeInCubic,
      );

      void openPage(Widget page) {
        Navigator.of(dialogCtx).pop();
        Navigator.of(context).push(
          CupertinoPageRoute<void>(builder: (_) => page),
        );
      }

      return Stack(
        children: [
          Positioned.fill(
            child: GestureDetector(
              onTap: () => Navigator.of(dialogCtx).pop(),
              behavior: HitTestBehavior.translucent,
            ),
          ),
          Positioned(
            top: topOffset,
            right: AppSpacing.s12,
            child: FadeTransition(
              opacity: curved,
              child: ScaleTransition(
                scale: Tween<double>(begin: 0.86, end: 1.0).animate(curved),
                alignment: Alignment.topRight,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
                    child: Container(
                      width: 248,
                      decoration: BoxDecoration(
                        color: AppColors.glassFill(context),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: AppColors.glassBorder(context),
                          width: 0.7,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: CupertinoColors.black.withValues(
                              alpha: isDark ? 0.48 : 0.14,
                            ),
                            blurRadius: 28,
                            offset: const Offset(0, 12),
                          ),
                        ],
                      ),
                      child: DefaultTextStyle(
                        style: AppTypography.body(context).copyWith(
                          decoration: TextDecoration.none,
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            _HelpMenuRow(
                              icon: CupertinoIcons.chat_bubble_2,
                              label: 'Help Center',
                              onTap: () => openPage(const HelpCenterScreen()),
                            ),
                            _HelpMenuRow(
                              icon: CupertinoIcons.exclamationmark_bubble,
                              label: 'Report App Issue',
                              onTap: () => openPage(const ReportIssueScreen()),
                            ),
                            Container(
                              height: 0.5,
                              color: AppColors.separator(context),
                            ),
                            _HelpMenuRow(
                              icon: CupertinoIcons.doc_plaintext,
                              label: 'Terms of Use',
                              onTap: () => openPage(const TermsOfUseScreen()),
                            ),
                            _HelpMenuRow(
                              icon: CupertinoIcons.lock_shield,
                              label: 'Privacy Policy',
                              onTap: () =>
                                  openPage(const PrivacyPolicyScreen()),
                            ),
                            _HelpMenuRow(
                              icon: CupertinoIcons.info_circle,
                              label: 'About Aqoonle',
                              onTap: () => openPage(const AboutAqoonleScreen()),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      );
    },
  );
}

class _HelpMenuRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _HelpMenuRow({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.s16,
          vertical: 12,
        ),
        child: Row(
          children: [
            Icon(icon, size: 19, color: AppColors.label(context)),
            const SizedBox(width: AppSpacing.s12),
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w500,
                  color: AppColors.label(context),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ChoiceRow extends StatelessWidget {
  final String label;
  final String value;
  final VoidCallback onTap;

  const _ChoiceRow({
    required this.label,
    required this.value,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.s16,
          vertical: 13,
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.callout(context),
              ),
            ),
            if (value.isNotEmpty) ...[
              const SizedBox(width: AppSpacing.s8),
              Text(
                value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.footnote(context),
              ),
            ],
            const SizedBox(width: AppSpacing.s4),
            Icon(
              CupertinoIcons.chevron_forward,
              size: 14,
              color: AppColors.secondaryLabel(context),
            ),
          ],
        ),
      ),
    );
  }
}

class _SwitchRow extends StatelessWidget {
  final String label;
  final bool value;
  final Color accent;
  final ValueChanged<bool> onChanged;

  const _SwitchRow({
    required this.label,
    required this.value,
    required this.accent,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.s16,
        vertical: 10,
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.callout(context),
            ),
          ),
          CupertinoSwitch(
            value: value,
            activeTrackColor: accent,
            onChanged: (v) {
              HapticFeedback.selectionClick();
              onChanged(v);
            },
          ),
        ],
      ),
    );
  }
}

class _ActionRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _ActionRow({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.s16,
          vertical: 13,
        ),
        child: Row(
          children: [
            Icon(icon, size: 20, color: color),
            const SizedBox(width: AppSpacing.s12),
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 16,
                  color: color,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StaticInfoRow extends StatelessWidget {
  final String label;
  final String value;

  const _StaticInfoRow({
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.s16,
        vertical: 14,
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.callout(context),
            ),
          ),
          const SizedBox(width: AppSpacing.s8),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.end,
            style: AppTypography.footnote(context),
          ),
        ],
      ),
    );
  }
}
