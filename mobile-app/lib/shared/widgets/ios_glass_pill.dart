import 'dart:ui';

import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';

/// Circular iOS frosted-glass button (matching iOS floating navigation pills).
class IosGlassCircleButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onPressed;
  final Color? iconColor;
  final double size;
  final String? semanticLabel;

  const IosGlassCircleButton({
    super.key,
    required this.icon,
    required this.onPressed,
    this.iconColor,
    this.size = 44,
    this.semanticLabel,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: semanticLabel,
      child: ClipOval(
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
          child: Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              color: AppColors.glassFill(context),
              shape: BoxShape.circle,
              border: Border.all(
                color: AppColors.glassBorder(context),
                width: 0.6,
              ),
              boxShadow: [
                BoxShadow(
                  color: CupertinoColors.black.withValues(
                      alpha: AppColors.isDark(context) ? 0.32 : 0.08),
                  blurRadius: 14,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: CupertinoButton(
              padding: EdgeInsets.zero,
              minimumSize: Size(size, size),
              onPressed: () {
                HapticFeedback.selectionClick();
                onPressed();
              },
              child: Icon(
                icon,
                size: 20,
                color: iconColor ?? AppColors.label(context),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class IosPillAction {
  final IconData icon;
  final VoidCallback onPressed;
  final Color? color;
  final String? semanticLabel;

  const IosPillAction({
    required this.icon,
    required this.onPressed,
    this.color,
    this.semanticLabel,
  });
}

/// Grouped iOS frosted-glass capsule pill holding multiple icon actions side-by-side.
class IosGlassActionPill extends StatelessWidget {
  final List<IosPillAction> actions;
  final double height;

  const IosGlassActionPill({
    super.key,
    required this.actions,
    this.height = 44,
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
        child: Container(
          height: height,
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s4),
          decoration: BoxDecoration(
            color: AppColors.glassFill(context),
            borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
            border: Border.all(
              color: AppColors.glassBorder(context),
              width: 0.6,
            ),
            boxShadow: [
              BoxShadow(
                color: CupertinoColors.black
                    .withValues(alpha: AppColors.isDark(context) ? 0.32 : 0.08),
                blurRadius: 14,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (int i = 0; i < actions.length; i++) ...[
                if (i > 0)
                  Container(
                    width: 0.6,
                    height: 18,
                    color: AppColors.separator(context),
                  ),
                Semantics(
                  button: true,
                  label: actions[i].semanticLabel,
                  child: CupertinoButton(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    minimumSize: Size(40, height),
                    onPressed: () {
                      HapticFeedback.selectionClick();
                      actions[i].onPressed();
                    },
                    child: Icon(
                      actions[i].icon,
                      size: 20,
                      color: actions[i].color ?? AppColors.label(context),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Floating iOS Liquid-Glass Header Bar used consistently across Aqoonle pages.
class IosFloatingHeader extends StatelessWidget {
  final Widget? leading;
  final Widget? middle;
  final String? title;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback? onMiddleTap;

  const IosFloatingHeader({
    super.key,
    this.leading,
    this.middle,
    this.title,
    this.subtitle,
    this.trailing,
    this.onMiddleTap,
  });

  @override
  Widget build(BuildContext context) {
    final centerWidget = middle ??
        (title != null
            ? _TitleGlassPill(
                title: title!,
                subtitle: subtitle,
                onTap: onMiddleTap,
              )
            : null);

    return SafeArea(
      bottom: false,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.s12,
          vertical: AppSpacing.s8,
        ),
        child: Row(
          children: [
            if (leading != null) leading! else const SizedBox(width: 44),
            const SizedBox(width: AppSpacing.s8),
            Expanded(
              child: centerWidget != null
                  ? Align(alignment: Alignment.center, child: centerWidget)
                  : const SizedBox.shrink(),
            ),
            const SizedBox(width: AppSpacing.s8),
            if (trailing != null) trailing! else const SizedBox(width: 44),
          ],
        ),
      ),
    );
  }
}

class _TitleGlassPill extends StatelessWidget {
  final String title;
  final String? subtitle;
  final VoidCallback? onTap;

  const _TitleGlassPill({
    required this.title,
    this.subtitle,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final content = ClipRRect(
      borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
        child: Container(
          height: 44,
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s16),
          decoration: BoxDecoration(
            color: AppColors.glassFill(context),
            borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
            border: Border.all(
              color: AppColors.glassBorder(context),
              width: 0.6,
            ),
            boxShadow: [
              BoxShadow(
                color: CupertinoColors.black
                    .withValues(alpha: AppColors.isDark(context) ? 0.28 : 0.06),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.headline(context).copyWith(fontSize: 15),
              ),
              if (subtitle != null)
                Text(
                  subtitle!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    color: AppColors.secondaryLabel(context),
                    fontWeight: FontWeight.w500,
                  ),
                ),
            ],
          ),
        ),
      ),
    );

    if (onTap == null) return content;
    return GestureDetector(onTap: onTap, child: content);
  }
}
