import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';

/// Primary iOS pill button with subtle press-scale animation and haptic feedback.
class IosPrimaryButton extends StatefulWidget {
  final String label;
  final IconData? icon;
  final VoidCallback? onPressed;
  final bool isLoading;

  const IosPrimaryButton({
    super.key,
    required this.label,
    this.icon,
    this.onPressed,
    this.isLoading = false,
  });

  @override
  State<IosPrimaryButton> createState() => _IosPrimaryButtonState();
}

class _IosPrimaryButtonState extends State<IosPrimaryButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onPressed != null && !widget.isLoading;

    return GestureDetector(
      onTapDown: enabled ? (_) => setState(() => _pressed = true) : null,
      onTapUp: enabled ? (_) => setState(() => _pressed = false) : null,
      onTapCancel: () => setState(() => _pressed = false),
      child: AnimatedScale(
        scale: _pressed ? 0.97 : 1.0,
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeOut,
        child: CupertinoButton(
          padding: const EdgeInsets.symmetric(
              vertical: 16, horizontal: AppSpacing.s20),
          color: AppColors.primary(context),
          disabledColor: AppColors.primary(context).withValues(alpha: 0.4),
          borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
          minimumSize: const Size(44, 52),
          onPressed: enabled
              ? () {
                  HapticFeedback.lightImpact();
                  widget.onPressed!();
                }
              : null,
          child: widget.isLoading
              ? const CupertinoActivityIndicator(color: CupertinoColors.white)
              : Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (widget.icon != null) ...[
                      Icon(widget.icon, color: CupertinoColors.white, size: 19),
                      const SizedBox(width: AppSpacing.s8),
                    ],
                    Flexible(
                      child: Text(
                        widget.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w600,
                          letterSpacing: -0.3,
                          color: CupertinoColors.white,
                        ),
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}

/// Secondary iOS pill button with card background and hairline border.
class IosSecondaryButton extends StatelessWidget {
  final String label;
  final IconData? icon;
  final VoidCallback? onPressed;
  final Color? textColor;

  const IosSecondaryButton({
    super.key,
    required this.label,
    this.icon,
    this.onPressed,
    this.textColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.cardBackground(context),
        borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
        border: Border.all(color: AppColors.separator(context), width: 0.6),
      ),
      child: CupertinoButton(
        padding: const EdgeInsets.symmetric(
            vertical: 15, horizontal: AppSpacing.s20),
        borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
        minimumSize: const Size(44, 50),
        onPressed: onPressed == null
            ? null
            : () {
                HapticFeedback.selectionClick();
                onPressed!();
              },
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon,
                  color: textColor ?? AppColors.label(context), size: 19),
              const SizedBox(width: AppSpacing.s8),
            ],
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  letterSpacing: -0.25,
                  color: textColor ?? AppColors.label(context),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
