import 'dart:convert';
import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/network/auth_api_service.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/storage/session_provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../shared/widgets/app_lock_overlay.dart';
import '../../../../shared/widgets/aqoonle_logo.dart';
import '../../../../shared/widgets/ios_buttons.dart';
import '../../../../shared/widgets/ios_glass_pill.dart';
import '../../../../shared/widgets/ios_grouped_card.dart';
import '../../billing/data/billing_api_service.dart';
import '../../billing/domain/billing_models.dart';
import '../../billing/presentation/billing_provider.dart';
import '../../billing/presentation/checkout_screen.dart';
import '../../billing/presentation/widgets/mastercard_plan_card.dart';
import '../../catalog/data/catalog_api_service.dart';
import '../../catalog/data/download_manager.dart';
import '../../chat/data/chat_api_service.dart';
import 'legal_documents.dart';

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
  late final PageController _pageController;
  int _activeCardIndex = 1; // Default highlight on Plus (index 1)

  @override
  void initState() {
    super.initState();
    _pageController = PageController(viewportFraction: 0.76, initialPage: 1);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(billingProvider.notifier).refresh();
    });
  }

  void _jumpToPlan(int index) {
    if (index == _activeCardIndex) return;
    HapticFeedback.selectionClick();
    _pageController.animateToPage(
      index,
      duration: const Duration(milliseconds: 360),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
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

  List<_PlanFeatureItem> _featuresForPlan(String planId) {
    switch (planId) {
      case 'starter':
        return const [
          _PlanFeatureItem('AI Study Chat', true),
          _PlanFeatureItem('Sawirro (Camera / Photos)', true),
          _PlanFeatureItem('Study Coach (Basic)', true),
          _PlanFeatureItem('Xayaysiin La’aan (Ad-Free)', false),
          _PlanFeatureItem('Books Reader (Offline)', false),
          _PlanFeatureItem('Ask Aqoonle Visual Search', false),
          _PlanFeatureItem('Past Exams (2021–2025)', false),
          _PlanFeatureItem('AI Exam Generator', false),
          _PlanFeatureItem('Model-ka AI Ugu Sareeya', false),
          _PlanFeatureItem('Adaptive Coach & Poster', false),
        ];
      case 'plus':
        return const [
          _PlanFeatureItem('Xayaysiin La’aan (Ad-Free)', true),
          _PlanFeatureItem('AI Study Chat + Sawirro', true),
          _PlanFeatureItem('Books Reader (Offline)', true),
          _PlanFeatureItem('Ask Aqoonle Visual Search', true),
          _PlanFeatureItem('Past Exams (2021–2025)', true),
          _PlanFeatureItem('Study Coach (Jadwal & Dashboard)', true),
          _PlanFeatureItem('AI Exam Generator (Standard)', true),
          _PlanFeatureItem('Model-ka AI Ugu Sareeya', false),
          _PlanFeatureItem('Multi-Templates & Adaptive', false),
          _PlanFeatureItem('Priority Speed & Poster', false),
        ];
      default: // pro
        return const [
          _PlanFeatureItem('Xayaysiin La’aan (Ad-Free)', true),
          _PlanFeatureItem('AI Study Chat + Sawirro (Sare)', true),
          _PlanFeatureItem('Books Reader (Offline)', true),
          _PlanFeatureItem('Ask Aqoonle Visual Search', true),
          _PlanFeatureItem('Past Exams (2021–2025)', true),
          _PlanFeatureItem('Study Coach (Multi-Templates)', true),
          _PlanFeatureItem('AI Exam Generator (Xad Sare)', true),
          _PlanFeatureItem('Model-ka AI Ugu Sareeya', true),
          _PlanFeatureItem('Adaptive Coach & Analytics', true),
          _PlanFeatureItem('Priority Speed & Poster Card', true),
        ];
    }
  }

  @override
  Widget build(BuildContext context) {
    final billing = ref.watch(billingProvider);
    final accent = AppColors.primary(context);
    final latest = billing.latestPayment;
    final currentRank = _planRank(billing.plan);

    return CupertinoPageScaffold(
      backgroundColor: AppColors.background(context),
      child: Stack(
        children: [
          SafeArea(
            child: ListView(
              padding: const EdgeInsets.only(top: 72, bottom: AppSpacing.s40),
              children: [
                // Live Payment Request Status Banner (padded)
                if (latest != null) ...[
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.s16,
                    ),
                    child: _PaymentStatusBanner(
                      payment: latest,
                      refreshing: _refreshing,
                      onRefresh: _refreshStatus,
                      onContactSupport: () =>
                          _openSupportWhatsApp(billing.supportWhatsapp),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.s20),
                ],

                // Editorial Slogan Headline in Instrument Serif
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.s24,
                  ),
                  child: Column(
                    children: [
                      RichText(
                        textAlign: TextAlign.center,
                        text: TextSpan(
                          style: GoogleFonts.instrumentSerif(
                            fontSize: 42,
                            fontWeight: FontWeight.w400,
                            height: 1.02,
                            letterSpacing: -0.6,
                            color: AppColors.label(context),
                          ),
                          children: [
                            const TextSpan(text: 'Baro '),
                            TextSpan(
                              text: 'faham',
                              style: TextStyle(
                                fontStyle: FontStyle.italic,
                                color: accent,
                              ),
                            ),
                            const TextSpan(text: ',\nha baran xafid.'),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSpacing.s8),
                      Text(
                        'Dooro mid ka mid ah 3-da qorshe: Starter, Plus, ama Pro.',
                        textAlign: TextAlign.center,
                        style: AppTypography.subhead(context).copyWith(
                          height: 1.38,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.s16),

                // Top 3-Plan Segmented Switcher Pill (makes all 3 prices immediately obvious)
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.s16,
                  ),
                  child: _PlanSwitcherPill(
                    plans: BillingApiService.plans,
                    activeIndex: _activeCardIndex,
                    activePlanId: billing.isActive ? billing.plan : null,
                    accent: accent,
                    onSelect: _jumpToPlan,
                  ),
                ),
                const SizedBox(height: AppSpacing.s16),

                // Smooth Liquid-Glass Horizontal Carousel with ambient aura & 3D swipe motion
                SizedBox(
                  height: 492,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      // Soft ambient Liquid-Glass glow behind the focused card
                      Positioned.fill(
                        child: IgnorePointer(
                          child: AnimatedContainer(
                            duration: MediaQuery.disableAnimationsOf(context)
                                ? Duration.zero
                                : const Duration(milliseconds: 350),
                            curve: Curves.easeOutCubic,
                            decoration: BoxDecoration(
                              gradient: RadialGradient(
                                center: Alignment.center,
                                radius: 0.72,
                                colors: [
                                  accent.withValues(
                                    alpha: AppColors.isDark(context)
                                        ? (_activeCardIndex == 2
                                            ? 0.16
                                            : _activeCardIndex == 1
                                                ? 0.12
                                                : 0.08)
                                        : (_activeCardIndex == 2
                                            ? 0.09
                                            : _activeCardIndex == 1
                                                ? 0.07
                                                : 0.045),
                                  ),
                                  CupertinoColors.transparent,
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                      AnimatedBuilder(
                        animation: _pageController,
                        builder: (context, _) {
                          final reduceMotion =
                              MediaQuery.disableAnimationsOf(context);
                          return PageView.builder(
                            controller: _pageController,
                            physics: const BouncingScrollPhysics(),
                            itemCount: BillingApiService.plans.length,
                            clipBehavior: Clip.none,
                            onPageChanged: (idx) {
                              HapticFeedback.selectionClick();
                              setState(() => _activeCardIndex = idx);
                            },
                            itemBuilder: (ctx, index) {
                              final plan = BillingApiService.plans[index];
                              double page = _activeCardIndex.toDouble();
                              if (_pageController.hasClients &&
                                  _pageController.position.haveDimensions) {
                                page = _pageController.page ?? page;
                              }
                              final delta = (page - index).clamp(-1.0, 1.0);
                              final dist = delta.abs();
                              final eased = Curves.easeOutCubic.transform(dist);
                              final scale =
                                  reduceMotion ? 1.0 : 1.0 - (eased * 0.07);
                              final liftY = reduceMotion ? 0.0 : eased * 10.0;
                              final tiltY = reduceMotion ? 0.0 : delta * 0.055;
                              final opacity = 1.0 - (eased * 0.14);

                              return Transform.translate(
                                offset: Offset(0, liftY),
                                child: Transform.scale(
                                  scale: scale,
                                  alignment: Alignment.center,
                                  child: Transform(
                                    alignment: Alignment.center,
                                    transform: Matrix4.identity()
                                      ..setEntry(3, 2, 0.001)
                                      ..rotateY(tiltY),
                                    child: Opacity(
                                      opacity: opacity,
                                      child: Padding(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 6,
                                        ),
                                        child: GestureDetector(
                                          behavior: HitTestBehavior.translucent,
                                          onTap: index == _activeCardIndex
                                              ? null
                                              : () =>
                                                  _pageController.animateToPage(
                                                    index,
                                                    duration: const Duration(
                                                      milliseconds: 360,
                                                    ),
                                                    curve: Curves.easeOutCubic,
                                                  ),
                                          child: _PlanOptionCard(
                                            plan: plan,
                                            features: _featuresForPlan(plan.id),
                                            isActiveCenter:
                                                index == _activeCardIndex,
                                            isCurrent:
                                                billing.plan == plan.id &&
                                                    billing.isActive,
                                            isDowngradeLocked:
                                                billing.isActive &&
                                                    _planRank(plan.id) <
                                                        currentRank,
                                            activePlanName: billing.planName,
                                            accent: accent,
                                            onSelect: () async {
                                              HapticFeedback.lightImpact();
                                              final created = await Navigator
                                                      .of(context)
                                                  .push<PaymentRequestModel>(
                                                CupertinoPageRoute(
                                                  builder: (_) =>
                                                      CheckoutScreen(
                                                    plan: plan,
                                                    slshRate: billing.slshRate,
                                                  ),
                                                ),
                                              );
                                              if (created != null && mounted) {
                                                await _refreshStatus();
                                              }
                                            },
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            },
                          );
                        },
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: AppSpacing.s16),
                // Clean page indicator dots
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(BillingApiService.plans.length, (i) {
                    final active = i == _activeCardIndex;
                    return AnimatedContainer(
                      duration: const Duration(milliseconds: 220),
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                      width: active ? 24 : 7,
                      height: 7,
                      decoration: BoxDecoration(
                        color: active ? accent : AppColors.separator(context),
                        borderRadius: BorderRadius.circular(4),
                      ),
                    );
                  }),
                ),
                const SizedBox(height: AppSpacing.s16),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.s24,
                  ),
                  child: Text(
                    'Zaad · eDahab · EVC Plus · Visa / Mastercard (Coming Soon)',
                    textAlign: TextAlign.center,
                    style: AppTypography.caption(context),
                  ),
                ),
              ],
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
              title: 'Billing & Plan',
            ),
          ),
        ],
      ),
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

class _PlanSwitcherPill extends StatelessWidget {
  final List<BillingPlanSpec> plans;
  final int activeIndex;
  final String? activePlanId;
  final Color accent;
  final ValueChanged<int> onSelect;

  const _PlanSwitcherPill({
    required this.plans,
    required this.activeIndex,
    required this.activePlanId,
    required this.accent,
    required this.onSelect,
  });

  String _formatShortPrice(double price) {
    return price == price.roundToDouble()
        ? '\$${price.toInt()}'
        : '\$${price.toStringAsFixed(2)}';
  }

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
        child: Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: AppColors.glassFill(context),
            borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
            border: Border.all(
              color: isDark
                  ? CupertinoColors.white.withValues(alpha: 0.16)
                  : CupertinoColors.black.withValues(alpha: 0.08),
              width: 0.7,
            ),
            boxShadow: [
              BoxShadow(
                color: CupertinoColors.black
                    .withValues(alpha: isDark ? 0.24 : 0.06),
                blurRadius: 16,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            children: List.generate(plans.length, (i) {
              final plan = plans[i];
              final selected = i == activeIndex;
              final isCurrent = activePlanId == plan.id;
              return Expanded(
                child: Semantics(
                  button: true,
                  selected: selected,
                  label: '${plan.name} ${_formatShortPrice(plan.priceUsd)}',
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => onSelect(i),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 220),
                      curve: Curves.easeOutCubic,
                      constraints: const BoxConstraints(minHeight: 44),
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.s8,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: selected
                            ? (isDark
                                ? accent.withValues(alpha: 0.22)
                                : CupertinoColors.white)
                            : CupertinoColors.transparent,
                        borderRadius:
                            BorderRadius.circular(AppSpacing.radiusPill),
                        border: selected
                            ? Border.all(
                                color: accent.withValues(
                                    alpha: isDark ? 0.55 : 0.42),
                                width: 0.8,
                              )
                            : null,
                        boxShadow: selected && !isDark
                            ? [
                                BoxShadow(
                                  color: CupertinoColors.black
                                      .withValues(alpha: 0.08),
                                  blurRadius: 8,
                                  offset: const Offset(0, 2),
                                ),
                              ]
                            : null,
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                plan.name,
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: selected
                                      ? FontWeight.w700
                                      : FontWeight.w600,
                                  color: selected
                                      ? (isDark
                                          ? CupertinoColors.white
                                          : AppColors.label(context))
                                      : AppColors.secondaryLabel(context),
                                ),
                              ),
                              if (isCurrent) ...[
                                const SizedBox(width: 4),
                                Container(
                                  width: 6,
                                  height: 6,
                                  decoration: BoxDecoration(
                                    color: accent,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                              ],
                            ],
                          ),
                          const SizedBox(height: 1),
                          Text(
                            _formatShortPrice(plan.priceUsd),
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight:
                                  selected ? FontWeight.w800 : FontWeight.w600,
                              color: selected
                                  ? accent
                                  : AppColors.tertiaryLabel(context),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}

class _PlanFeatureItem {
  final String label;
  final bool included;

  const _PlanFeatureItem(this.label, this.included);
}

class _PlanOptionCard extends StatelessWidget {
  final BillingPlanSpec plan;
  final List<_PlanFeatureItem> features;
  final bool isActiveCenter;
  final bool isCurrent;
  final bool isDowngradeLocked;
  final String activePlanName;
  final Color accent;
  final VoidCallback onSelect;

  const _PlanOptionCard({
    required this.plan,
    required this.features,
    required this.isActiveCenter,
    required this.isCurrent,
    this.isDowngradeLocked = false,
    this.activePlanName = '',
    required this.accent,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final animDuration =
        reduceMotion ? Duration.zero : const Duration(milliseconds: 280);
    final isPlus = plan.id == 'plus';
    final isPro = plan.id == 'pro';
    final badgeText = isCurrent
        ? 'Active'
        : (isPro ? 'Save 20%' : (isPlus ? 'Popular' : '7-Day Pass'));
    final originalPrice = isPro ? '\$7.50' : null;

    final borderColor = isCurrent
        ? accent.withValues(alpha: 0.78)
        : isActiveCenter
            ? accent.withValues(alpha: isDark ? 0.48 : 0.28)
            : (isDark
                ? CupertinoColors.white.withValues(alpha: 0.14)
                : CupertinoColors.black.withValues(alpha: 0.06));

    final periodLines = plan.id == 'starter'
        ? 'per 7 days\none-time pass'
        : plan.id == 'plus'
            ? 'per 30 days\n100% ad-free'
            : 'per 45 days\n100% ad-free';

    return AnimatedContainer(
      duration: animDuration,
      curve: Curves.easeOutCubic,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
            color: CupertinoColors.black.withValues(
              alpha: isActiveCenter
                  ? (isDark ? 0.34 : 0.08)
                  : (isDark ? 0.18 : 0.03),
            ),
            blurRadius: isActiveCenter ? 28 : 12,
            offset: Offset(0, isActiveCenter ? 14 : 5),
          ),
          if (isActiveCenter)
            BoxShadow(
              color: accent.withValues(
                alpha: isDark
                    ? (isPlus || isPro ? 0.16 : 0.09)
                    : (isPlus || isPro ? 0.12 : 0.06),
              ),
              blurRadius: 32,
              spreadRadius: -4,
              offset: const Offset(0, 12),
            ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(28),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
          child: AnimatedContainer(
            duration: animDuration,
            curve: Curves.easeOutCubic,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: isDark
                    ? [
                        isActiveCenter
                            ? Color.lerp(
                                const Color(0xFF22222A),
                                accent,
                                0.08,
                              )!
                                .withValues(alpha: 0.90)
                            : const Color(0xFF1D1D23).withValues(alpha: 0.86),
                        const Color(0xFF121216).withValues(alpha: 0.95),
                      ]
                    : [
                        CupertinoColors.white.withValues(alpha: 0.96),
                        isActiveCenter
                            ? Color.lerp(
                                const Color(0xFFFAF8F6),
                                accent,
                                0.045,
                              )!
                                .withValues(alpha: 0.92)
                            : const Color(0xFFF6F4F2).withValues(alpha: 0.88),
                      ],
              ),
              borderRadius: BorderRadius.circular(28),
              border: Border.all(
                color: borderColor,
                width: isCurrent ? 1.4 : (isActiveCenter ? 1.0 : 0.7),
              ),
            ),
            child: Stack(
              fit: StackFit.expand,
              children: [
                // Top Liquid Glass specular sheen highlight
                Positioned(
                  top: 0,
                  left: 24,
                  right: 24,
                  child: Container(
                    height: 1.0,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          CupertinoColors.transparent,
                          CupertinoColors.white.withValues(
                            alpha: isDark ? 0.24 : 0.95,
                          ),
                          CupertinoColors.transparent,
                        ],
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 18, 18, 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Header: Plan Name + unified Aqoonle accent pill badge
                      Row(
                        children: [
                          Text(
                            plan.name,
                            style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.4,
                              color: AppColors.label(context),
                            ),
                          ),
                          const Spacer(),
                          AnimatedContainer(
                            duration: animDuration,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: (isActiveCenter ||
                                      isCurrent ||
                                      isPlus ||
                                      isPro)
                                  ? accent.withValues(
                                      alpha: isActiveCenter ? 0.14 : 0.08,
                                    )
                                  : AppColors.background(context),
                              borderRadius: BorderRadius.circular(
                                AppSpacing.radiusPill,
                              ),
                              border: Border.all(
                                color: (isActiveCenter ||
                                        isCurrent ||
                                        isPlus ||
                                        isPro)
                                    ? accent.withValues(
                                        alpha: isActiveCenter ? 0.36 : 0.18,
                                      )
                                    : AppColors.separator(context),
                                width: 0.7,
                              ),
                            ),
                            child: Text(
                              badgeText,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: (isActiveCenter ||
                                        isCurrent ||
                                        isPlus ||
                                        isPro)
                                    ? accent
                                    : AppColors.secondaryLabel(context),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        plan.id == 'starter'
                            ? 'Ardayda bilowga ah ee chat-ka u baahan'
                            : plan.id == 'plus'
                                ? 'Qorshaha dhammaystiran ee waxbarashada'
                                : '45 maalmood · Awoodda ugu sareysa',
                        style: AppTypography.footnote(context).copyWith(
                          color: AppColors.secondaryLabel(context),
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 12),

                      // Animated editorial price + optional strikethrough + stacked period
                      AnimatedScale(
                        scale:
                            reduceMotion ? 1.0 : (isActiveCenter ? 1.0 : 0.96),
                        alignment: Alignment.centerLeft,
                        duration: animDuration,
                        curve: Curves.easeOutCubic,
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            if (originalPrice != null) ...[
                              Text(
                                originalPrice,
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.tertiaryLabel(context),
                                  decoration: TextDecoration.lineThrough,
                                ),
                              ),
                              const SizedBox(width: 7),
                            ],
                            Text(
                              '\$${plan.priceUsd.toStringAsFixed(2)}',
                              style: TextStyle(
                                fontSize: 38,
                                fontWeight: FontWeight.w800,
                                height: 1.0,
                                letterSpacing: -1.2,
                                color: AppColors.label(context),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Text(
                              periodLines,
                              style: TextStyle(
                                fontSize: 11.5,
                                height: 1.3,
                                fontWeight: FontWeight.w500,
                                color: AppColors.secondaryLabel(context),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),

                      // Smoothly animated Pill CTA button
                      SizedBox(
                        width: double.infinity,
                        child: AnimatedSwitcher(
                          duration: reduceMotion
                              ? Duration.zero
                              : const Duration(milliseconds: 220),
                          switchInCurve: Curves.easeOut,
                          switchOutCurve: Curves.easeIn,
                          child: isDowngradeLocked
                              ? IosSecondaryButton(
                                  key: const ValueKey('locked'),
                                  label: 'Waxaad ku jirtaa $activePlanName',
                                  onPressed: null,
                                )
                              : isActiveCenter
                                  ? IosPrimaryButton(
                                      key: ValueKey('primary_${plan.id}'),
                                      label: isCurrent
                                          ? 'Cusboonaysii ${plan.name}'
                                          : 'Get ${plan.name}',
                                      onPressed: onSelect,
                                    )
                                  : IosSecondaryButton(
                                      key: ValueKey('secondary_${plan.id}'),
                                      label: isCurrent
                                          ? 'Cusboonaysii ${plan.name}'
                                          : 'Get ${plan.name}',
                                      onPressed: onSelect,
                                    ),
                        ),
                      ),
                      const SizedBox(height: 7),
                      Center(
                        child: Text(
                          'Hal arday oo keliya · Wax is-cusboonaysiin ah malaha',
                          style: TextStyle(
                            fontSize: 10.5,
                            color: AppColors.tertiaryLabel(context),
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Container(
                        height: 0.7,
                        color: AppColors.separator(context)
                            .withValues(alpha: 0.45),
                      ),
                      const SizedBox(height: 10),

                      // Clean unified Aqoonle-colored checklist (no stray green, no heavy strikethrough)
                      Expanded(
                        child: AnimatedOpacity(
                          duration: animDuration,
                          opacity: isActiveCenter ? 1.0 : 0.72,
                          child: SingleChildScrollView(
                            physics: const BouncingScrollPhysics(),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                for (var i = 0; i < features.length; i++)
                                  _AnimatedPlanFeatureRow(
                                    item: features[i],
                                    accent: accent,
                                    isActiveCenter: isActiveCenter,
                                    index: i,
                                    reduceMotion: reduceMotion,
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _AnimatedPlanFeatureRow extends StatelessWidget {
  final _PlanFeatureItem item;
  final Color accent;
  final bool isActiveCenter;
  final int index;
  final bool reduceMotion;

  const _AnimatedPlanFeatureRow({
    required this.item,
    required this.accent,
    required this.isActiveCenter,
    required this.index,
    required this.reduceMotion,
  });

  @override
  Widget build(BuildContext context) {
    final duration = reduceMotion
        ? Duration.zero
        : Duration(milliseconds: 220 + (index * 22).clamp(0, 180));

    return Padding(
      padding: const EdgeInsets.only(bottom: 7.5),
      child: AnimatedOpacity(
        duration: duration,
        curve: Curves.easeOut,
        opacity: item.included ? 1.0 : (isActiveCenter ? 0.62 : 0.46),
        child: Row(
          children: [
            AnimatedContainer(
              duration: duration,
              curve: Curves.easeOutCubic,
              width: 18,
              height: 18,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: item.included
                    ? accent.withValues(alpha: isActiveCenter ? 0.16 : 0.10)
                    : AppColors.tertiaryLabel(context).withValues(alpha: 0.10),
              ),
              child: Center(
                child: Icon(
                  item.included
                      ? CupertinoIcons.checkmark_alt
                      : CupertinoIcons.minus,
                  size: 11.5,
                  color: item.included
                      ? accent
                      : AppColors.tertiaryLabel(context)
                          .withValues(alpha: 0.65),
                ),
              ),
            ),
            const SizedBox(width: 9),
            Expanded(
              child: Text(
                item.label,
                style: TextStyle(
                  fontSize: 12.8,
                  fontWeight: item.included ? FontWeight.w500 : FontWeight.w400,
                  color: item.included
                      ? AppColors.label(context)
                      : AppColors.tertiaryLabel(context),
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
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
            _SwitchRow(
              label: 'Exam Countdown',
              value: student.examCountdownEnabled,
              accent: accent,
              onChanged: notifier.setExamCountdownEnabled,
            ),
            _SwitchRow(
              label: 'New Curriculum Books',
              value: student.newBooksAlertEnabled,
              accent: accent,
              onChanged: notifier.setNewBooksAlertEnabled,
            ),
          ],
        ),
      ],
    );
  }
}

/// 5. Security & Login (includes Liquid-Glass 4-Digit App Lock & Change Password)
class SecurityScreen extends ConsumerWidget {
  const SecurityScreen({super.key});

  String _timeoutLabel(int seconds) {
    switch (seconds) {
      case 60:
        return 'After 1 minute';
      case 300:
        return 'After 5 minutes';
      default:
        return 'Immediately';
    }
  }

  Future<void> _showChangePasswordDialog(BuildContext context) async {
    final currentCtrl = TextEditingController();
    final newCtrl = TextEditingController();
    var saving = false;
    String? err;

    await showCupertinoDialog<void>(
      context: context,
      builder: (dialogCtx) => StatefulBuilder(
        builder: (ctx, setDialogState) => CupertinoAlertDialog(
          title: const Text('Change Password'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 10),
              CupertinoTextField(
                controller: currentCtrl,
                obscureText: true,
                placeholder: 'Current password',
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              ),
              const SizedBox(height: 8),
              CupertinoTextField(
                controller: newCtrl,
                obscureText: true,
                placeholder: 'New password (min 6 chars)',
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              ),
              if (err != null) ...[
                const SizedBox(height: 8),
                Text(
                  err!,
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: AppColors.destructive,
                  ),
                ),
              ],
            ],
          ),
          actions: [
            CupertinoDialogAction(
              onPressed: saving ? null : () => Navigator.of(dialogCtx).pop(),
              child: const Text('Cancel'),
            ),
            CupertinoDialogAction(
              isDefaultAction: true,
              onPressed: saving
                  ? null
                  : () async {
                      if (newCtrl.text.trim().length < 6) {
                        setDialogState(
                          () => err = 'Password cusub ha ahaado 6+ xaraf.',
                        );
                        return;
                      }
                      setDialogState(() {
                        saving = true;
                        err = null;
                      });
                      try {
                        await AuthApiService.instance.changePassword(
                          currentPassword: currentCtrl.text,
                          newPassword: newCtrl.text.trim(),
                        );
                        if (dialogCtx.mounted) Navigator.of(dialogCtx).pop();
                        if (context.mounted) {
                          showCupertinoDialog<void>(
                            context: context,
                            builder: (okCtx) => CupertinoAlertDialog(
                              title: const Text('Password Updated'),
                              content: const Text(
                                'Password-kaaga si guul leh ayaa loo beddelay.',
                              ),
                              actions: [
                                CupertinoDialogAction(
                                  onPressed: () => Navigator.of(okCtx).pop(),
                                  child: const Text('OK'),
                                ),
                              ],
                            ),
                          );
                        }
                      } on ApiFailure catch (e) {
                        setDialogState(() {
                          saving = false;
                          err = e.message;
                        });
                      }
                    },
              child: saving
                  ? const CupertinoActivityIndicator(radius: 8)
                  : const Text('Save'),
            ),
          ],
        ),
      ),
    );
    currentCtrl.dispose();
    newCtrl.dispose();
  }

  void _showTimeoutPicker(
    BuildContext context,
    StudentNotifier notifier,
  ) {
    showCupertinoModalPopup<void>(
      context: context,
      builder: (ctx) => CupertinoActionSheet(
        title: const Text('Auto-Lock Timer'),
        message: const Text(
          'Dooro wakhtiga app-ku is xidhayo marka aad ka baxdo:',
        ),
        actions: [
          CupertinoActionSheetAction(
            onPressed: () {
              notifier.setAppLockTimeout(0);
              Navigator.of(ctx).pop();
            },
            child: const Text('Immediately (Degdeg)'),
          ),
          CupertinoActionSheetAction(
            onPressed: () {
              notifier.setAppLockTimeout(60);
              Navigator.of(ctx).pop();
            },
            child: const Text('After 1 minute'),
          ),
          CupertinoActionSheetAction(
            onPressed: () {
              notifier.setAppLockTimeout(300);
              Navigator.of(ctx).pop();
            },
            child: const Text('After 5 minutes'),
          ),
        ],
        cancelButton: CupertinoActionSheetAction(
          isDefaultAction: true,
          onPressed: () => Navigator.of(ctx).pop(),
          child: const Text('Cancel'),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final student = ref.watch(studentProvider);
    final notifier = ref.read(studentProvider.notifier);
    final accent = AppColors.primary(context);
    final hasPhone = student.phone != null && student.phone!.isNotEmpty;
    final hasEmail = student.email != null && student.email!.isNotEmpty;

    return _SettingsSubScaffold(
      title: 'Security & Login',
      children: [
        IosGroupedSection(
          header: 'SIGN-IN METHODS',
          children: [
            _StaticInfoRow(
              label: 'Phone / WhatsApp',
              value: hasPhone ? student.phone! : 'Not linked',
            ),
            _StaticInfoRow(
              label: 'Email / Google',
              value: hasEmail ? student.email! : 'Not linked',
            ),
            if (AuthApiService.isConfigured)
              _ChoiceRow(
                label: 'Change Password',
                value: 'Update',
                onTap: () => _showChangePasswordDialog(context),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.s24),
        IosGroupedSection(
          header: 'APP LOCK (4-DIGIT PIN)',
          children: [
            _SwitchRow(
              label: 'Enable 4-Digit PIN Lock',
              value: student.appLockEnabled,
              accent: accent,
              onChanged: (val) async {
                if (val) {
                  if (student.appLockPin == null ||
                      student.appLockPin!.length != 4) {
                    final pin = await showSetupPinModal(context);
                    if (pin != null && pin.length == 4) {
                      notifier.setAppLockPin(pin);
                    }
                  } else {
                    notifier.setAppLockEnabled(true);
                  }
                } else {
                  notifier.setAppLockEnabled(false);
                }
              },
            ),
            if (student.appLockEnabled) ...[
              _ChoiceRow(
                label: 'Auto-Lock Timer',
                value: _timeoutLabel(student.appLockTimeoutSeconds),
                onTap: () => _showTimeoutPicker(context, notifier),
              ),
              _ChoiceRow(
                label: 'Change 4-Digit PIN',
                value: '••••',
                onTap: () async {
                  final pin = await showSetupPinModal(context);
                  if (pin != null && pin.length == 4) {
                    notifier.setAppLockPin(pin);
                  }
                },
              ),
            ],
            const _StaticInfoRow(
                label: 'Active Sessions', value: 'This device'),
          ],
        ),
      ],
    );
  }
}

/// 6. Safety Screen
class SafetyScreen extends ConsumerWidget {
  const SafetyScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final student = ref.watch(studentProvider);
    final notifier = ref.read(studentProvider.notifier);
    final accent = AppColors.primary(context);

    return _SettingsSubScaffold(
      title: 'Safety',
      children: [
        IosGroupedSection(
          header: 'STUDY GUARDRAILS',
          children: [
            _SwitchRow(
              label: 'Strict Textbook Grounding',
              value: student.textbooksOnly,
              accent: accent,
              onChanged: notifier.toggleTextbooksOnly,
            ),
            const _StaticInfoRow(label: 'Safe Study Mode', value: 'Always On'),
            const _StaticInfoRow(label: 'Past Exams', value: 'Verified Only'),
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
            _ChoiceRow(
              label: 'Export Study Data',
              value: 'Copy JSON',
              onTap: () async {
                HapticFeedback.selectionClick();
                Map<String, dynamic> payload;
                try {
                  if (AuthApiService.isConfigured) {
                    payload = await AuthApiService.instance.exportStudyData();
                  } else {
                    payload = {
                      'name': student.name,
                      'curriculum': student.curriculum,
                      'grade': student.grade,
                      'threads': student.threads
                          .map((t) => {'id': t.id, 'title': t.title})
                          .toList(),
                    };
                  }
                } catch (_) {
                  payload = {
                    'name': student.name,
                    'curriculum': student.curriculum,
                    'grade': student.grade,
                    'threads': student.threads
                        .map((t) => {'id': t.id, 'title': t.title})
                        .toList(),
                  };
                }
                final formatted =
                    const JsonEncoder.withIndent('  ').convert(payload);
                await Clipboard.setData(ClipboardData(text: formatted));
                if (!context.mounted) return;
                showCupertinoDialog<void>(
                  context: context,
                  builder: (ctx) => CupertinoAlertDialog(
                    title: const Text('Study Data Exported'),
                    content: const Text(
                      'Xogtaada waxbarasho (JSON) waa la diyaariyey waana la koobiyeeyay!',
                    ),
                    actions: [
                      CupertinoDialogAction(
                        onPressed: () => Navigator.of(ctx).pop(),
                        child: const Text('OK'),
                      ),
                    ],
                  ),
                );
              },
            ),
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
class StorageScreen extends ConsumerStatefulWidget {
  const StorageScreen({super.key});

  @override
  ConsumerState<StorageScreen> createState() => _StorageScreenState();
}

class _StorageScreenState extends ConsumerState<StorageScreen> {
  double _booksMb = 0.0;
  double _examsMb = 0.0;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadBreakdown();
  }

  Future<void> _loadBreakdown() async {
    final res = await CatalogApiService.instance.getCacheBreakdown();
    if (!mounted) return;
    setState(() {
      _booksMb = res.booksMb;
      _examsMb = res.examsMb;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final notifier = ref.read(studentProvider.notifier);

    return _SettingsSubScaffold(
      title: 'Storage',
      children: [
        IosGroupedSection(
          header: 'DEVICE STORAGE',
          children: [
            _StaticInfoRow(
              label: 'Offline Textbooks',
              value: _loading ? '...' : '${_booksMb.toStringAsFixed(1)} MB',
            ),
            _StaticInfoRow(
              label: 'Cached Past Exams',
              value: _loading ? '...' : '${_examsMb.toStringAsFixed(1)} MB',
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.s24),
        IosGroupedSection(
          children: [
            _ActionRow(
              icon: CupertinoIcons.trash,
              label: 'Clear App Cache',
              color: AppColors.destructive,
              onTap: () async {
                HapticFeedback.lightImpact();
                await CatalogApiService.instance.clearAllCachedPdfs();
                ref.invalidate(downloadManagerProvider);
                notifier.clearAppCache();
                if (!mounted) return;
                setState(() {
                  _booksMb = 0.0;
                  _examsMb = 0.0;
                });
              },
            ),
          ],
        ),
      ],
    );
  }
}

/// 9. Help Center Screen (Clickable WhatsApp & Email Support)
class HelpCenterScreen extends StatelessWidget {
  const HelpCenterScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return _SettingsSubScaffold(
      title: 'Help Center',
      children: [
        IosGroupedSection(
          header: 'CONTACT SUPPORT',
          children: [
            _ChoiceRow(
              label: 'WhatsApp Support',
              value: '+252659119779',
              onTap: () async {
                final uri = Uri.parse('https://wa.me/252659119779');
                await launchUrl(uri, mode: LaunchMode.externalApplication);
              },
            ),
            _ChoiceRow(
              label: 'Email Support',
              value: 'aqoonlea@gmail.com',
              onTap: () async {
                final uri = Uri.parse('mailto:aqoonlea@gmail.com');
                await launchUrl(uri, mode: LaunchMode.externalApplication);
              },
            ),
            const _StaticInfoRow(
                label: 'Response Time', value: 'Under 2 hours'),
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
  bool _sending = false;
  String? _errorText;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _sendReport() async {
    final msg = _controller.text.trim();
    if (msg.length < 5) {
      setState(() => _errorText = 'Fadlan faahfaahi ciladda (5+ xaraf).');
      return;
    }
    setState(() {
      _sending = true;
      _errorText = null;
    });
    try {
      if (AuthApiService.isConfigured) {
        await AuthApiService.instance.submitIssueReport(msg);
      }
      if (!mounted) return;
      await showCupertinoDialog<void>(
        context: context,
        builder: (ctx) => CupertinoAlertDialog(
          title: const Text('Warbixinta Waa La Diray'),
          content: const Text(
            'Mahadsanid! Kooxda Aqoonle way heshay fariintaada.',
          ),
          actions: [
            CupertinoDialogAction(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('OK'),
            ),
          ],
        ),
      );
      if (mounted) Navigator.of(context).pop();
    } on ApiFailure catch (e) {
      if (!mounted) return;
      setState(() {
        _sending = false;
        _errorText = e.message;
      });
    }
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
        if (_errorText != null) ...[
          const SizedBox(height: AppSpacing.s8),
          Text(
            _errorText!,
            style: const TextStyle(
              fontSize: 13,
              color: AppColors.destructive,
            ),
          ),
        ],
        const SizedBox(height: AppSpacing.s16),
        IosPrimaryButton(
          label: 'Send Report',
          isLoading: _sending,
          onPressed: _sending ? null : _sendReport,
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
    return const _SettingsSubScaffold(
      title: 'Terms of Use',
      children: [
        BilingualLegalDocumentView(
          enTitle: 'Aqoonle Terms of Use',
          soTitle: 'Shuruudaha Isticmaalka Aqoonle',
          enEffectiveDate: 'Effective date: December 20, 2026',
          soEffectiveDate: 'Taariikhda dhaqan-galka: December 20, 2026',
          enSections: termsOfUseEn,
          soSections: termsOfUseSo,
        ),
      ],
    );
  }
}

class PrivacyPolicyScreen extends StatelessWidget {
  const PrivacyPolicyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const _SettingsSubScaffold(
      title: 'Privacy Policy',
      children: [
        BilingualLegalDocumentView(
          enTitle: 'Aqoonle Privacy Policy',
          soTitle: 'Siyaasadda Asturnaanta Aqoonle',
          enEffectiveDate: 'Effective date: December 20, 2026',
          soEffectiveDate: 'Taariikhda dhaqan-galka: December 20, 2026',
          enSections: privacyPolicyEn,
          soSections: privacyPolicySo,
        ),
      ],
    );
  }
}

class AboutAqoonleScreen extends StatelessWidget {
  const AboutAqoonleScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return _SettingsSubScaffold(
      title: 'About Aqoonle',
      children: [
        IosCard(
          child: Column(
            children: [
              const AqoonleLogo(size: 64, radius: 18),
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
            _StaticInfoRow(label: 'Support Email', value: 'aqoonlea@gmail.com'),
            _StaticInfoRow(label: 'Build', value: '1.0.0 (2)'),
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
