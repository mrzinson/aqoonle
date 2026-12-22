import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/router/app_router.dart';
import '../../../../core/storage/session_provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../shared/widgets/ios_glass_pill.dart';
import '../../../../shared/widgets/ios_grouped_card.dart';
import '../../billing/presentation/billing_provider.dart';
import 'settings_detail_screens.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(billingProvider.notifier).refresh();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _openSubPage(Widget page) {
    Navigator.of(context).push(
      CupertinoPageRoute<void>(builder: (_) => page),
    );
  }

  bool _matches(String title, [String keywords = '']) {
    final q = _query.trim().toLowerCase();
    if (q.isEmpty) return true;
    return title.toLowerCase().contains(q) ||
        keywords.toLowerCase().contains(q);
  }

  @override
  Widget build(BuildContext context) {
    final student = ref.watch(studentProvider);
    final billing = ref.watch(billingProvider);
    final accent = AppColors.primary(context);

    final curriculumName =
        student.curriculum == 'somaliland' ? 'Somaliland' : 'Somalia Federal';

    final accountRows = <Widget>[
      if (_matches('General', 'language appearance dark light haptics'))
        _SettingsRow(
          icon: CupertinoIcons.gear_alt_fill,
          title: 'General',
          subtitle: student.language == 'so' ? 'Af-Soomaali' : 'English',
          onTap: () => _openSubPage(const GeneralSettingsScreen()),
        ),
      if (_matches('Billing & Plan', 'subscription upgrade evc zaad payment'))
        _SettingsRow(
          icon: CupertinoIcons.creditcard_fill,
          title: 'Billing & Plan',
          subtitle: billing.planName,
          onTap: () => _openSubPage(const BillingScreen()),
        ),
      if (_matches('Usage & Limits', 'quota questions daily limit'))
        _SettingsRow(
          icon: CupertinoIcons.chart_bar_fill,
          title: 'Usage & Limits',
          subtitle: '${billing.remainingPercent}% left',
          onTap: () => _openSubPage(const UsageLimitsScreen()),
        ),
    ];

    final securityRows = <Widget>[
      if (_matches('Notifications', 'alerts reminders exam'))
        _SettingsRow(
          icon: CupertinoIcons.bell_fill,
          title: 'Notifications',
          subtitle: student.notificationsEnabled ? 'On' : 'Off',
          onTap: () => _openSubPage(const NotificationsScreen()),
        ),
      if (_matches('Security & Login',
          'whatsapp google password app lock pin auto lock'))
        _SettingsRow(
          icon: CupertinoIcons.lock_shield_fill,
          title: 'Security & Login',
          subtitle: student.appLockEnabled ? 'App Lock On' : null,
          onTap: () => _openSubPage(const SecurityScreen()),
        ),
      if (_matches('Safety', 'guardrails curriculum safe textbooks'))
        _SettingsRow(
          icon: CupertinoIcons.checkmark_shield_fill,
          title: 'Safety',
          onTap: () => _openSubPage(const SafetyScreen()),
        ),
    ];

    final dataRows = <Widget>[
      if (_matches(
          'History & Data', 'improve clear chat delete account privacy'))
        _SettingsRow(
          icon: CupertinoIcons.tray_full_fill,
          title: 'History & Data',
          onTap: () => _openSubPage(const HistoryDataScreen()),
        ),
      if (_matches('Storage', 'cache offline books downloads mb'))
        _SettingsRow(
          icon: CupertinoIcons.folder_fill,
          title: 'Storage',
          subtitle: '${student.cachedMb.toStringAsFixed(1)} MB',
          onTap: () => _openSubPage(const StorageScreen()),
        ),
    ];

    final legalRows = <Widget>[
      if (_matches('Terms of Use', 'legal terms agreement'))
        _SettingsRow(
          icon: CupertinoIcons.doc_plaintext,
          title: 'Terms of Use',
          onTap: () => _openSubPage(const TermsOfUseScreen()),
        ),
      if (_matches('Privacy Policy', 'legal data privacy'))
        _SettingsRow(
          icon: CupertinoIcons.lock_shield,
          title: 'Privacy Policy',
          onTap: () => _openSubPage(const PrivacyPolicyScreen()),
        ),
      if (_matches('About Aqoonle', 'version info about'))
        _SettingsRow(
          icon: CupertinoIcons.info_circle_fill,
          title: 'About Aqoonle',
          subtitle: 'v1.0.0',
          onTap: () => _openSubPage(const AboutAqoonleScreen()),
        ),
    ];

    final communityRows = <Widget>[
      if (_matches('Share Aqoonle', 'invite friends classmates'))
        _SettingsRow(
          icon: CupertinoIcons.share,
          title: 'Share Aqoonle',
          onTap: () async {
            HapticFeedback.selectionClick();
            const shareText =
                'Baro manhajka, buugaagta iyo imtixaanaadka adigoo la kaashanaya Aqoonle AI: https://play.google.com/store/apps/details?id=com.zinson.aqoonle';
            await Clipboard.setData(const ClipboardData(text: shareText));
            if (!context.mounted) return;
            showCupertinoDialog<void>(
              context: context,
              builder: (ctx) => CupertinoAlertDialog(
                title: const Text('Link-ga Waa La Koobiyeeyay'),
                content: const Text(
                  'Link-ga Aqoonle waa la koobiyeeyay — hadda WhatsApp ama saaxiibadaa u dir!',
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
      if (_matches('Rate Aqoonle', 'review app store'))
        _SettingsRow(
          icon: CupertinoIcons.star_fill,
          title: 'Rate Aqoonle',
          onTap: () async {
            HapticFeedback.selectionClick();
            final uri = Uri.parse(
              'https://play.google.com/store/apps/details?id=com.zinson.aqoonle',
            );
            await launchUrl(uri, mode: LaunchMode.externalApplication);
          },
        ),
    ];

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
              children: [
                CupertinoSearchTextField(
                  controller: _searchController,
                  placeholder: 'Search settings...',
                  borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
                  backgroundColor: AppColors.cardBackground(context),
                  style: TextStyle(color: AppColors.label(context)),
                  onChanged: (val) => setState(() => _query = val),
                ),
                const SizedBox(height: AppSpacing.s16),
                if (_query.isEmpty) ...[
                  IosCard(
                    onTap: () {
                      HapticFeedback.selectionClick();
                      context.push(AppRoutes.profile);
                    },
                    child: Row(
                      children: [
                        Container(
                          width: 54,
                          height: 54,
                          padding: const EdgeInsets.all(3),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: accent.withValues(alpha: 0.14),
                          ),
                          child: Container(
                            decoration: BoxDecoration(
                              color: accent,
                              shape: BoxShape.circle,
                            ),
                            child: Center(
                              child: Text(
                                (student.name?.isNotEmpty ?? false)
                                    ? student.name![0].toUpperCase()
                                    : 'A',
                                style: const TextStyle(
                                  fontSize: 22,
                                  fontWeight: FontWeight.bold,
                                  color: CupertinoColors.white,
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.s12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                student.name ?? 'Student',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTypography.title2(context),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '$curriculumName · ${student.gradeLabel}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTypography.footnote(context),
                              ),
                            ],
                          ),
                        ),
                        Icon(
                          CupertinoIcons.chevron_forward,
                          size: 16,
                          color: AppColors.secondaryLabel(context),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.s24),
                ],
                if (accountRows.isNotEmpty) ...[
                  IosGroupedSection(header: 'ACCOUNT', children: accountRows),
                  const SizedBox(height: AppSpacing.s20),
                ],
                if (securityRows.isNotEmpty) ...[
                  IosGroupedSection(
                    header: 'PREFERENCES & SECURITY',
                    children: securityRows,
                  ),
                  const SizedBox(height: AppSpacing.s20),
                ],
                if (dataRows.isNotEmpty) ...[
                  IosGroupedSection(
                      header: 'DATA & STORAGE', children: dataRows),
                  const SizedBox(height: AppSpacing.s20),
                ],
                if (legalRows.isNotEmpty) ...[
                  IosGroupedSection(
                      header: 'ABOUT & LEGAL', children: legalRows),
                  const SizedBox(height: AppSpacing.s20),
                ],
                if (communityRows.isNotEmpty) ...[
                  IosGroupedSection(
                      header: 'COMMUNITY', children: communityRows),
                ],
                if (accountRows.isEmpty &&
                    securityRows.isEmpty &&
                    dataRows.isEmpty &&
                    legalRows.isEmpty &&
                    communityRows.isEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: AppSpacing.s40),
                    child: Center(
                      child: Text(
                        'No settings found for "$_query"',
                        style: AppTypography.subhead(context),
                      ),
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
                onPressed: () => context.pop(),
              ),
              title: 'Settings',
              trailing: IosGlassCircleButton(
                icon: CupertinoIcons.question_circle,
                iconColor: accent,
                semanticLabel: 'Help',
                onPressed: () => showHelpOverflowMenu(context),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SettingsRow extends StatefulWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback onTap;

  const _SettingsRow({
    required this.icon,
    required this.title,
    this.subtitle,
    required this.onTap,
  });

  @override
  State<_SettingsRow> createState() => _SettingsRowState();
}

class _SettingsRowState extends State<_SettingsRow> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final accent = AppColors.primary(context);

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) => setState(() => _pressed = false),
      onTapCancel: () => setState(() => _pressed = false),
      onTap: () {
        HapticFeedback.selectionClick();
        widget.onTap();
      },
      child: AnimatedOpacity(
        opacity: _pressed ? 0.55 : 1.0,
        duration: const Duration(milliseconds: 100),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.s16,
            vertical: 13,
          ),
          child: Row(
            children: [
              Icon(widget.icon, size: 20, color: accent),
              const SizedBox(width: AppSpacing.s12),
              Expanded(
                child: Text(
                  widget.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 16,
                    color: AppColors.label(context),
                  ),
                ),
              ),
              if (widget.subtitle != null) ...[
                const SizedBox(width: AppSpacing.s8),
                Text(
                  widget.subtitle!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.end,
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
      ),
    );
  }
}
