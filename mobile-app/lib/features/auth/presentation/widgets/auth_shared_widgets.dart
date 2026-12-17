import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../shared/widgets/aqoonle_logo.dart';
import '../../../../shared/widgets/ios_grouped_card.dart';

enum AuthMethod { phone, email }

/// Calm iOS-native brand header shared by Login & Sign Up.
class AuthBrandHeader extends StatelessWidget {
  final String title;
  final String subtitle;

  const AuthBrandHeader({
    super.key,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const AqoonleLogo(size: 56, radius: 16),
        const SizedBox(height: AppSpacing.s20),
        Text(
          title,
          style: AppTypography.largeTitle(context).copyWith(fontSize: 30),
        ),
        const SizedBox(height: 6),
        Text(
          subtitle,
          style: AppTypography.subhead(context),
        ),
      ],
    );
  }
}

/// Native iOS sliding switcher allowing Phone Number or Email authentication.
class AuthMethodSwitcher extends StatelessWidget {
  final AuthMethod method;
  final ValueChanged<AuthMethod> onChanged;

  const AuthMethodSwitcher({
    super.key,
    required this.method,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: CupertinoSlidingSegmentedControl<AuthMethod>(
        groupValue: method,
        backgroundColor: AppColors.cardBackground(context),
        thumbColor: AppColors.isDark(context)
            ? const Color(0xFF2C2C2E)
            : AppColors.background(context),
        padding: const EdgeInsets.all(4),
        children: {
          AuthMethod.phone: Padding(
            padding: const EdgeInsets.symmetric(vertical: 9),
            child: Text(
              'Phone Number',
              style: TextStyle(
                fontSize: 14,
                fontWeight: method == AuthMethod.phone
                    ? FontWeight.w600
                    : FontWeight.w500,
                color: method == AuthMethod.phone
                    ? AppColors.label(context)
                    : AppColors.secondaryLabel(context),
              ),
            ),
          ),
          AuthMethod.email: Padding(
            padding: const EdgeInsets.symmetric(vertical: 9),
            child: Text(
              'Email',
              style: TextStyle(
                fontSize: 14,
                fontWeight: method == AuthMethod.email
                    ? FontWeight.w600
                    : FontWeight.w500,
                color: method == AuthMethod.email
                    ? AppColors.label(context)
                    : AppColors.secondaryLabel(context),
              ),
            ),
          ),
        },
        onValueChanged: (value) {
          if (value != null && value != method) {
            HapticFeedback.selectionClick();
            onChanged(value);
          }
        },
      ),
    );
  }
}

/// Clean inset-grouped iOS credential fields container (Name?, Phone|Email, Password).
class AuthGroupedFieldsCard extends StatefulWidget {
  final AuthMethod method;
  final TextEditingController? nameController;
  final TextEditingController phoneController;
  final TextEditingController emailController;
  final TextEditingController passwordController;
  final String passwordPlaceholder;
  final VoidCallback? onSubmit;

  const AuthGroupedFieldsCard({
    super.key,
    required this.method,
    this.nameController,
    required this.phoneController,
    required this.emailController,
    required this.passwordController,
    this.passwordPlaceholder = 'Password',
    this.onSubmit,
  });

  @override
  State<AuthGroupedFieldsCard> createState() => _AuthGroupedFieldsCardState();
}

class _AuthGroupedFieldsCardState extends State<AuthGroupedFieldsCard> {
  bool _obscurePassword = true;

  @override
  Widget build(BuildContext context) {
    final sepColor = AppColors.separator(context);
    final labelColor = AppColors.label(context);
    final placeholderColor = AppColors.tertiaryLabel(context);
    final iconColor = AppColors.secondaryLabel(context);

    return IosCard(
      padding: EdgeInsets.zero,
      radius: AppSpacing.radiusCard,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (widget.nameController != null) ...[
            _FieldRow(
              leading: Icon(
                CupertinoIcons.person_fill,
                size: 18,
                color: iconColor,
              ),
              child: CupertinoTextField(
                controller: widget.nameController,
                placeholder: 'Full name',
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.next,
                placeholderStyle:
                    TextStyle(fontSize: 16, color: placeholderColor),
                style: TextStyle(fontSize: 16, color: labelColor),
                padding: const EdgeInsets.symmetric(vertical: 14),
                decoration: null,
              ),
            ),
            Container(
              height: 0.6,
              margin: const EdgeInsetsDirectional.only(start: 46),
              color: sepColor,
            ),
          ],
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 180),
            switchInCurve: Curves.easeOut,
            switchOutCurve: Curves.easeIn,
            child: widget.method == AuthMethod.phone
                ? _FieldRow(
                    key: const ValueKey('phone_row'),
                    leading: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color:
                            AppColors.primary(context).withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(7),
                      ),
                      child: Text(
                        '+252',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primary(context),
                        ),
                      ),
                    ),
                    leadingWidth: 50,
                    child: CupertinoTextField(
                      controller: widget.phoneController,
                      keyboardType: TextInputType.phone,
                      textInputAction: TextInputAction.next,
                      placeholder: '61 500 0000',
                      placeholderStyle:
                          TextStyle(fontSize: 16, color: placeholderColor),
                      style: TextStyle(fontSize: 16, color: labelColor),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      decoration: null,
                    ),
                  )
                : _FieldRow(
                    key: const ValueKey('email_row'),
                    leading: Icon(
                      CupertinoIcons.mail_solid,
                      size: 18,
                      color: iconColor,
                    ),
                    child: CupertinoTextField(
                      controller: widget.emailController,
                      keyboardType: TextInputType.emailAddress,
                      autocorrect: false,
                      textInputAction: TextInputAction.next,
                      placeholder: 'student@example.com',
                      placeholderStyle:
                          TextStyle(fontSize: 16, color: placeholderColor),
                      style: TextStyle(fontSize: 16, color: labelColor),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      decoration: null,
                    ),
                  ),
          ),
          Container(
            height: 0.6,
            margin: const EdgeInsetsDirectional.only(start: 46),
            color: sepColor,
          ),
          _FieldRow(
            leading: Icon(
              CupertinoIcons.lock_fill,
              size: 18,
              color: iconColor,
            ),
            trailing: CupertinoButton(
              padding: EdgeInsets.zero,
              minimumSize: const Size(44, 44),
              onPressed: () {
                HapticFeedback.selectionClick();
                setState(() => _obscurePassword = !_obscurePassword);
              },
              child: Icon(
                _obscurePassword
                    ? CupertinoIcons.eye_slash
                    : CupertinoIcons.eye,
                size: 19,
                color: iconColor,
              ),
            ),
            child: CupertinoTextField(
              controller: widget.passwordController,
              obscureText: _obscurePassword,
              autocorrect: false,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => widget.onSubmit?.call(),
              placeholder: widget.passwordPlaceholder,
              placeholderStyle:
                  TextStyle(fontSize: 16, color: placeholderColor),
              style: TextStyle(fontSize: 16, color: labelColor),
              padding: const EdgeInsets.symmetric(vertical: 14),
              decoration: null,
            ),
          ),
        ],
      ),
    );
  }
}

class _FieldRow extends StatelessWidget {
  final Widget leading;
  final double leadingWidth;
  final Widget child;
  final Widget? trailing;

  const _FieldRow({
    super.key,
    required this.leading,
    this.leadingWidth = 34,
    required this.child,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s12),
      child: Row(
        children: [
          SizedBox(
            width: leadingWidth,
            child: Center(child: leading),
          ),
          const SizedBox(width: AppSpacing.s8),
          Expanded(child: child),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}

/// Bottom social sign-in section: Continue with Google + Continue with WhatsApp.
class AuthSocialButtons extends StatelessWidget {
  final VoidCallback onGoogleTap;
  final VoidCallback onWhatsAppTap;
  final bool isGoogleLoading;

  const AuthSocialButtons({
    super.key,
    required this.onGoogleTap,
    required this.onWhatsAppTap,
    this.isGoogleLoading = false,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Container(
                height: 0.6,
                color: AppColors.separator(context),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s12),
              child: Text(
                'OR',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.6,
                  color: AppColors.secondaryLabel(context),
                ),
              ),
            ),
            Expanded(
              child: Container(
                height: 0.6,
                color: AppColors.separator(context),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.s16),
        _SocialPillButton(
          label: 'Continue with Google',
          isLoading: isGoogleLoading,
          leading: const SizedBox(
            width: 20,
            height: 20,
            child: CustomPaint(painter: _GoogleGLogoPainter()),
          ),
          onPressed: onGoogleTap,
        ),
        const SizedBox(height: AppSpacing.s12),
        _SocialPillButton(
          label: 'Continue with WhatsApp',
          leading: const SizedBox(
            width: 22,
            height: 22,
            child: CustomPaint(painter: _WhatsAppLogoPainter()),
          ),
          onPressed: onWhatsAppTap,
        ),
      ],
    );
  }
}

class _SocialPillButton extends StatefulWidget {
  final String label;
  final Widget leading;
  final VoidCallback onPressed;
  final bool isLoading;

  const _SocialPillButton({
    required this.label,
    required this.leading,
    required this.onPressed,
    this.isLoading = false,
  });

  @override
  State<_SocialPillButton> createState() => _SocialPillButtonState();
}

class _SocialPillButtonState extends State<_SocialPillButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown:
          widget.isLoading ? null : (_) => setState(() => _pressed = true),
      onTapUp:
          widget.isLoading ? null : (_) => setState(() => _pressed = false),
      onTapCancel: () => setState(() => _pressed = false),
      child: AnimatedScale(
        scale: _pressed ? 0.97 : 1.0,
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeOut,
        child: Container(
          decoration: BoxDecoration(
            color: AppColors.cardBackground(context),
            borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
            border: Border.all(
              color: AppColors.separator(context),
              width: 0.6,
            ),
          ),
          child: CupertinoButton(
            padding: const EdgeInsets.symmetric(
              vertical: 14,
              horizontal: AppSpacing.s20,
            ),
            borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
            minimumSize: const Size(44, 50),
            onPressed: widget.isLoading
                ? null
                : () {
                    HapticFeedback.selectionClick();
                    widget.onPressed();
                  },
            child: widget.isLoading
                ? const CupertinoActivityIndicator()
                : Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      widget.leading,
                      const SizedBox(width: AppSpacing.s12),
                      Flexible(
                        child: Text(
                          widget.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            letterSpacing: -0.25,
                            color: AppColors.label(context),
                          ),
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

/// Crisp custom-drawn Google 'G' mark so no extra asset dependency is needed.
class _GoogleGLogoPainter extends CustomPainter {
  const _GoogleGLogoPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width * 0.40;
    final stroke = size.width * 0.18;
    final rect = Rect.fromCircle(center: center, radius: radius);

    Paint arcPaint(Color color) => Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.butt;

    // Red (top-left to top-right)
    canvas.drawArc(rect, -2.55, 1.95, false, arcPaint(const Color(0xFFEA4335)));
    // Yellow (left)
    canvas.drawArc(rect, 2.55, 1.18, false, arcPaint(const Color(0xFFFBBC05)));
    // Green (bottom)
    canvas.drawArc(rect, 0.55, 2.0, false, arcPaint(const Color(0xFF34A853)));
    // Blue (right bottom)
    canvas.drawArc(rect, -0.05, 0.68, false, arcPaint(const Color(0xFF4285F4)));

    // Blue horizontal bar of the G
    final barPaint = Paint()
      ..color = const Color(0xFF4285F4)
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.square;
    canvas.drawLine(
      Offset(center.dx, center.dy),
      Offset(center.dx + radius, center.dy),
      barPaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Crisp custom-drawn official WhatsApp speech-bubble + phone handset mark.
class _WhatsAppLogoPainter extends CustomPainter {
  const _WhatsAppLogoPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final center = Offset(w * 0.52, h * 0.48);
    final outerR = w * 0.46;

    // Green circular badge
    final bgPaint = Paint()..color = const Color(0xFF25D366);
    canvas.drawCircle(Offset(w / 2, h / 2), w * 0.48, bgPaint);

    // White speech-bubble outline + bottom-left tail
    final bubblePaint = Paint()
      ..color = CupertinoColors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.085
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final rect = Rect.fromCircle(center: center, radius: outerR * 0.62);
    // Draw almost full circle leaving gap at bottom-left for the tail
    canvas.drawArc(rect, 2.55, 5.45, false, bubblePaint);

    final tailPath = Path()
      ..moveTo(center.dx - outerR * 0.50, center.dy + outerR * 0.36)
      ..lineTo(center.dx - outerR * 0.66, center.dy + outerR * 0.66)
      ..lineTo(center.dx - outerR * 0.28, center.dy + outerR * 0.54);
    canvas.drawPath(tailPath, bubblePaint);

    // Crisp phone handset inside the bubble
    final phonePaint = Paint()
      ..color = CupertinoColors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.105
      ..strokeCap = StrokeCap.round;

    final phonePath = Path()
      ..moveTo(center.dx - outerR * 0.24, center.dy - outerR * 0.24)
      ..quadraticBezierTo(
        center.dx - outerR * 0.26,
        center.dy + outerR * 0.22,
        center.dx + outerR * 0.24,
        center.dy + outerR * 0.24,
      );
    canvas.drawPath(phonePath, phonePaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Prompts for a WhatsApp phone number when the user taps Continue with WhatsApp
/// without having entered a valid phone number yet.
Future<String?> promptWhatsAppPhoneDialog(
  BuildContext context, {
  String initialDigits = '',
}) async {
  final controller = TextEditingController(
    text: initialDigits.trim().isEmpty ? '+252 ' : initialDigits.trim(),
  );
  final result = await showCupertinoDialog<String>(
    context: context,
    builder: (ctx) => CupertinoAlertDialog(
      title: const Text('Continue with WhatsApp'),
      content: Padding(
        padding: const EdgeInsets.only(top: AppSpacing.s12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Enter your WhatsApp phone number to receive a one-tap verification code.',
            ),
            const SizedBox(height: AppSpacing.s12),
            CupertinoTextField(
              controller: controller,
              autofocus: true,
              keyboardType: TextInputType.phone,
              placeholder: '+252 61 500 0000',
            ),
          ],
        ),
      ),
      actions: [
        CupertinoDialogAction(
          onPressed: () => Navigator.of(ctx).pop(),
          child: const Text('Cancel'),
        ),
        CupertinoDialogAction(
          isDefaultAction: true,
          onPressed: () {
            final value = controller.text.trim();
            if (value.replaceAll(RegExp(r'\D'), '').length >= 7) {
              Navigator.of(ctx).pop(value);
            }
          },
          child: const Text('Continue'),
        ),
      ],
    ),
  );
  controller.dispose();
  return result;
}
