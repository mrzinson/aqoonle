import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import 'aqoonle_logo.dart';

/// Liquid-Glass 4-Digit PIN screen used both as an app-wide lock overlay
/// and as a modal sheet when setting or changing the PIN in Security & Login.
class LiquidGlassPinScreen extends StatefulWidget {
  final String title;
  final String subtitle;
  final bool allowCancel;
  final String? expectedPin;
  final ValueChanged<String>? onPinEntered;
  final VoidCallback? onUnlocked;

  const LiquidGlassPinScreen({
    super.key,
    required this.title,
    required this.subtitle,
    this.allowCancel = false,
    this.expectedPin,
    this.onPinEntered,
    this.onUnlocked,
  });

  @override
  State<LiquidGlassPinScreen> createState() => _LiquidGlassPinScreenState();
}

class _LiquidGlassPinScreenState extends State<LiquidGlassPinScreen>
    with SingleTickerProviderStateMixin {
  String _pin = '';
  bool _errorShake = false;
  String? _errorText;
  late final AnimationController _shakeCtrl;

  @override
  void initState() {
    super.initState();
    _shakeCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 380),
    );
  }

  @override
  void dispose() {
    _shakeCtrl.dispose();
    super.dispose();
  }

  void _onDigit(String d) {
    if (_pin.length >= 4) return;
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
    if (_pin.isEmpty) return;
    HapticFeedback.lightImpact();
    setState(() {
      _pin = _pin.substring(0, _pin.length - 1);
      _errorText = null;
    });
  }

  Future<void> _handleCompleted() async {
    final entered = _pin;
    if (widget.expectedPin != null) {
      if (entered == widget.expectedPin) {
        HapticFeedback.mediumImpact();
        widget.onUnlocked?.call();
      } else {
        HapticFeedback.heavyImpact();
        setState(() {
          _errorShake = true;
          _errorText = 'PIN-ku waa khalad. Dib iskugu day.';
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

    return Stack(
      fit: StackFit.expand,
      children: [
        BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 38, sigmaY: 38),
          child: Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: isDark
                    ? [
                        const Color(0xFF0A0A0E).withValues(alpha: 0.84),
                        const Color(0xFF171112).withValues(alpha: 0.88),
                      ]
                    : [
                        const Color(0xFFF6F6F9).withValues(alpha: 0.86),
                        const Color(0xFFFFF2EC).withValues(alpha: 0.86),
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
                    padding: const EdgeInsets.only(top: 8, right: 16),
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
                const SizedBox(height: 28),
              const Spacer(),
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: accent.withValues(alpha: 0.30),
                      blurRadius: 28,
                      spreadRadius: 2,
                    ),
                  ],
                ),
                child: const AqoonleLogo(size: 62, radius: 18),
              ),
              const SizedBox(height: 18),
              Text(
                widget.title,
                style: AppTypography.title2(context),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 6),
              Text(
                widget.subtitle,
                style: AppTypography.subhead(context),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 28),
              AnimatedBuilder(
                animation: _shakeCtrl,
                builder: (context, child) {
                  final dx = _errorShake
                      ? math.sin(_shakeCtrl.value * math.pi * 5) * 10
                      : 0.0;
                  return Transform.translate(
                    offset: Offset(dx, 0),
                    child: child,
                  );
                },
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(4, (i) {
                    final filled = i < _pin.length;
                    return AnimatedContainer(
                      duration: const Duration(milliseconds: 160),
                      margin: const EdgeInsets.symmetric(horizontal: 10),
                      width: filled ? 18 : 16,
                      height: filled ? 18 : 16,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: filled
                            ? accent
                            : AppColors.label(context).withValues(alpha: 0.14),
                        border: Border.all(
                          color: filled
                              ? accent
                              : AppColors.label(context)
                                  .withValues(alpha: 0.30),
                          width: 1.2,
                        ),
                        boxShadow: filled
                            ? [
                                BoxShadow(
                                  color: accent.withValues(alpha: 0.45),
                                  blurRadius: 12,
                                ),
                              ]
                            : null,
                      ),
                    );
                  }),
                ),
              ),
              SizedBox(
                height: 28,
                child: Center(
                  child: _errorText != null
                      ? Text(
                          _errorText!,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                            color: AppColors.destructive,
                          ),
                        )
                      : null,
                ),
              ),
              const SizedBox(height: 12),
              _buildKeypad(context, isDark, accent),
              const Spacer(),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildKeypad(BuildContext context, bool isDark, Color accent) {
    final rows = [
      ['1', '2', '3'],
      ['4', '5', '6'],
      ['7', '8', '9'],
      ['', '0', 'del'],
    ];
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final row in rows) ...[
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (final key in row)
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 7,
                  ),
                  child: key.isEmpty
                      ? const SizedBox(width: 74, height: 74)
                      : _GlassPinKey(
                          label: key == 'del' ? null : key,
                          icon: key == 'del'
                              ? CupertinoIcons.delete_left_fill
                              : null,
                          isDark: isDark,
                          onTap: () =>
                              key == 'del' ? _onBackspace() : _onDigit(key),
                        ),
                ),
            ],
          ),
        ],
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
    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) {
        setState(() => _pressed = false);
        widget.onTap();
      },
      onTapCancel: () => setState(() => _pressed = false),
      child: AnimatedScale(
        scale: _pressed ? 0.90 : 1.0,
        duration: const Duration(milliseconds: 110),
        child: ClipOval(
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 120),
              width: 74,
              height: 74,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: _pressed
                    ? AppColors.primary(context).withValues(alpha: 0.28)
                    : (widget.isDark
                        ? CupertinoColors.white.withValues(alpha: 0.11)
                        : CupertinoColors.white.withValues(alpha: 0.72)),
                border: Border.all(
                  color: CupertinoColors.white.withValues(
                    alpha: widget.isDark ? 0.20 : 0.85,
                  ),
                  width: 0.9,
                ),
                boxShadow: [
                  BoxShadow(
                    color: CupertinoColors.black.withValues(
                      alpha: widget.isDark ? 0.24 : 0.06,
                    ),
                    blurRadius: 14,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: widget.icon != null
                  ? Icon(
                      widget.icon,
                      size: 24,
                      color: AppColors.label(context),
                    )
                  : Text(
                      widget.label ?? '',
                      style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.w500,
                        color: AppColors.label(context),
                      ),
                    ),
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
        title: firstPin == null ? 'Samee 4-Digit PIN' : 'Xaqiiji PIN-kaaga',
        subtitle: firstPin == null
            ? 'Geli 4 lambar oo aad app-ka ku xidho'
            : 'Mar kale geli isla 4-ta lambar',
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
