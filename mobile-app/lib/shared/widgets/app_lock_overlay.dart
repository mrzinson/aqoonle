import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';

import '../../core/theme/app_colors.dart';

/// Liquid-Glass 4-Digit PIN screen used both as an app-wide lock overlay
/// and as a modal sheet when setting or changing the PIN in Security & Login.
class LiquidGlassPinScreen extends StatefulWidget {
  final String title;
  final String? subtitle;
  final bool allowCancel;
  final String? expectedPin;
  final ValueChanged<String>? onPinEntered;
  final VoidCallback? onUnlocked;

  const LiquidGlassPinScreen({
    super.key,
    required this.title,
    this.subtitle,
    this.allowCancel = false,
    this.expectedPin,
    this.onPinEntered,
    this.onUnlocked,
  });

  @override
  State<LiquidGlassPinScreen> createState() => _LiquidGlassPinScreenState();
}

class _LiquidGlassPinScreenState extends State<LiquidGlassPinScreen>
    with TickerProviderStateMixin {
  String _pin = '';
  bool _errorShake = false;
  bool _unlockedAnim = false;
  String? _errorText;
  late final AnimationController _shakeCtrl;
  late final AnimationController _lockPulseCtrl;

  @override
  void initState() {
    super.initState();
    _shakeCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 360),
    );
    _lockPulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _shakeCtrl.dispose();
    _lockPulseCtrl.dispose();
    super.dispose();
  }

  void _onDigit(String d) {
    if (_pin.length >= 4 || _unlockedAnim) return;
    HapticFeedback.selectionClick();
    setState(() {
      _errorText = null;
      _errorShake = false;
      _pin += d;
    });
    if (_pin.length == 4) {
      _handleCompleted();
    }
  }

  void _onBackspace() {
    if (_pin.isEmpty || _unlockedAnim) return;
    HapticFeedback.lightImpact();
    setState(() {
      _pin = _pin.substring(0, _pin.length - 1);
      _errorText = null;
    });
  }

  Future<void> _triggerDoubleVibration() async {
    await HapticFeedback.heavyImpact();
    await Future<void>.delayed(const Duration(milliseconds: 95));
    await HapticFeedback.heavyImpact();
  }

  Future<void> _handleCompleted() async {
    final entered = _pin;
    if (widget.expectedPin != null) {
      if (entered == widget.expectedPin) {
        HapticFeedback.mediumImpact();
        setState(() => _unlockedAnim = true);
        await Future<void>.delayed(const Duration(milliseconds: 240));
        if (mounted) widget.onUnlocked?.call();
      } else {
        _triggerDoubleVibration();
        setState(() {
          _errorShake = true;
          _errorText = 'PIN-ku waa khalad';
          _pin = '';
        });
        await _shakeCtrl.forward(from: 0.0);
      }
      return;
    }
    widget.onPinEntered?.call(entered);
  }

  @override
  Widget build(BuildContext context) {
    final accent = AppColors.primary(context);
    final isDark = AppColors.isDark(context);
    final hasSubtitle =
        widget.subtitle != null && widget.subtitle!.trim().isNotEmpty;

    return Stack(
      fit: StackFit.expand,
      children: [
        // Single lightweight frosted backdrop for fast 60/120fps rendering
        BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 22, sigmaY: 22),
          child: Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: isDark
                    ? [
                        const Color(0xFF0B0B10).withValues(alpha: 0.84),
                        const Color(0xFF141216).withValues(alpha: 0.90),
                      ]
                    : [
                        const Color(0xFFF5F6FA).withValues(alpha: 0.82),
                        const Color(0xFFECEEF5).withValues(alpha: 0.88),
                      ],
              ),
            ),
          ),
        ),
        SafeArea(
          child: Column(
            children: [
              if (widget.allowCancel)
                Align(
                  alignment: Alignment.centerRight,
                  child: Padding(
                    padding: const EdgeInsets.only(top: 6, right: 16),
                    child: CupertinoButton(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 6,
                      ),
                      onPressed: () => Navigator.of(context).pop(),
                      child: Text(
                        'Cancel',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: accent,
                        ),
                      ),
                    ),
                  ),
                )
              else
                const SizedBox(height: 24),
              const Spacer(),
              // Animated glass padlock badge
              AnimatedBuilder(
                animation: _lockPulseCtrl,
                builder: (context, _) {
                  final pulse = _unlockedAnim
                      ? 1.12
                      : 1.0 + (_lockPulseCtrl.value * 0.04);
                  return Transform.scale(
                    scale: pulse,
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 220),
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: _unlockedAnim
                              ? [
                                  AppColors.success.withValues(alpha: 0.28),
                                  AppColors.success.withValues(alpha: 0.12),
                                ]
                              : isDark
                                  ? [
                                      CupertinoColors.white
                                          .withValues(alpha: 0.16),
                                      CupertinoColors.white
                                          .withValues(alpha: 0.05),
                                    ]
                                  : [
                                      CupertinoColors.white
                                          .withValues(alpha: 0.88),
                                      CupertinoColors.white
                                          .withValues(alpha: 0.55),
                                    ],
                        ),
                        border: Border.all(
                          color: _unlockedAnim
                              ? AppColors.success.withValues(alpha: 0.65)
                              : CupertinoColors.white.withValues(
                                  alpha: isDark ? 0.22 : 0.90,
                                ),
                          width: 1.0,
                        ),
                      ),
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 200),
                        transitionBuilder: (child, anim) => ScaleTransition(
                          scale: anim,
                          child: FadeTransition(opacity: anim, child: child),
                        ),
                        child: Icon(
                          _unlockedAnim
                              ? CupertinoIcons.lock_open_fill
                              : CupertinoIcons.lock_fill,
                          key: ValueKey<bool>(_unlockedAnim),
                          size: 22,
                          color: _unlockedAnim
                              ? AppColors.success
                              : AppColors.label(context),
                        ),
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: 14),
              Text(
                widget.title,
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w600,
                  letterSpacing: -0.3,
                  color: AppColors.label(context),
                ),
                textAlign: TextAlign.center,
              ),
              if (hasSubtitle) ...[
                const SizedBox(height: 4),
                Text(
                  widget.subtitle!,
                  style: TextStyle(
                    fontSize: 14,
                    color: AppColors.secondaryLabel(context),
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
              const SizedBox(height: 24),
              // Both PIN dots and red error text shake together on wrong PIN
              AnimatedBuilder(
                animation: _shakeCtrl,
                builder: (context, child) {
                  final dx = _errorShake
                      ? math.sin(_shakeCtrl.value * math.pi * 6) * 11
                      : 0.0;
                  return Transform.translate(
                    offset: Offset(dx, 0),
                    child: child,
                  );
                },
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: List.generate(4, (i) {
                        final filled = i < _pin.length;
                        final dotColor = _unlockedAnim
                            ? AppColors.success
                            : (_errorText != null
                                ? AppColors.destructive
                                : accent);
                        return AnimatedContainer(
                          duration: const Duration(milliseconds: 120),
                          margin: const EdgeInsets.symmetric(horizontal: 11),
                          width: filled ? 15 : 14,
                          height: filled ? 15 : 14,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color:
                                filled ? dotColor : CupertinoColors.transparent,
                            border: Border.all(
                              color: filled
                                  ? dotColor
                                  : (_errorText != null
                                      ? AppColors.destructive
                                          .withValues(alpha: 0.65)
                                      : AppColors.label(context)
                                          .withValues(alpha: 0.35)),
                              width: 1.5,
                            ),
                          ),
                        );
                      }),
                    ),
                    SizedBox(
                      height: 28,
                      child: Center(
                        child: _errorText != null
                            ? Text(
                                _errorText!,
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.destructive,
                                ),
                              )
                            : null,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              _buildKeypad(context, isDark),
              const Spacer(),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildKeypad(BuildContext context, bool isDark) {
    const rows = [
      ['1', '2', '3'],
      ['4', '5', '6'],
      ['7', '8', '9'],
      ['', '0', 'del'],
    ];
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final row in rows)
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (final key in row)
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 13,
                    vertical: 7,
                  ),
                  child: key.isEmpty
                      ? const SizedBox(width: 76, height: 76)
                      : _GlassPinKey(
                          label: key == 'del' ? null : key,
                          icon:
                              key == 'del' ? CupertinoIcons.delete_left : null,
                          isDark: isDark,
                          onTap: () =>
                              key == 'del' ? _onBackspace() : _onDigit(key),
                        ),
                ),
            ],
          ),
      ],
    );
  }
}

class _GlassPinKey extends StatefulWidget {
  final String? label;
  final IconData? icon;
  final bool isDark;
  final VoidCallback onTap;

  const _GlassPinKey({
    this.label,
    this.icon,
    required this.isDark,
    required this.onTap,
  });

  @override
  State<_GlassPinKey> createState() => _GlassPinKeyState();
}

class _GlassPinKeyState extends State<_GlassPinKey> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final isDark = widget.isDark;
    final accent = AppColors.primary(context);

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) {
        setState(() => _pressed = false);
        widget.onTap();
      },
      onTapCancel: () => setState(() => _pressed = false),
      child: AnimatedScale(
        scale: _pressed ? 0.92 : 1.0,
        duration: const Duration(milliseconds: 80),
        curve: Curves.easeOut,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 90),
          width: 76,
          height: 76,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: _pressed
                  ? [
                      accent.withValues(alpha: isDark ? 0.38 : 0.24),
                      accent.withValues(alpha: isDark ? 0.18 : 0.10),
                    ]
                  : isDark
                      ? [
                          CupertinoColors.white.withValues(alpha: 0.16),
                          CupertinoColors.white.withValues(alpha: 0.06),
                        ]
                      : [
                          CupertinoColors.white.withValues(alpha: 0.88),
                          CupertinoColors.white.withValues(alpha: 0.50),
                        ],
            ),
            border: Border.all(
              color: _pressed
                  ? accent.withValues(alpha: 0.55)
                  : CupertinoColors.white.withValues(
                      alpha: isDark ? 0.22 : 0.92,
                    ),
              width: 1.0,
            ),
          ),
          child: widget.icon != null
              ? Icon(
                  widget.icon,
                  size: 24,
                  color: AppColors.label(context).withValues(alpha: 0.85),
                )
              : Text(
                  widget.label ?? '',
                  style: TextStyle(
                    fontSize: 32,
                    fontWeight: FontWeight.w300,
                    height: 1.0,
                    letterSpacing: -0.5,
                    fontFeatures: const [FontFeature.tabularFigures()],
                    color: AppColors.label(context),
                  ),
                ),
        ),
      ),
    );
  }
}

/// Modal helper to create or update a 4-digit PIN (enter + confirm).
Future<String?> showSetupPinModal(BuildContext context) async {
  String? firstPin;
  return showCupertinoModalPopup<String>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setModalState) => LiquidGlassPinScreen(
        title: firstPin == null ? 'Set PIN' : 'Confirm PIN',
        allowCancel: true,
        expectedPin: firstPin,
        onPinEntered: (pin) {
          setModalState(() => firstPin = pin);
        },
        onUnlocked: () {
          Navigator.of(ctx).pop(firstPin);
        },
      ),
    ),
  );
}
