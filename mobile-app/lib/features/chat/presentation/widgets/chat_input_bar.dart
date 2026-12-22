import 'dart:ui';

import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/l10n/app_strings.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/storage/session_provider.dart';
import '../../../billing/presentation/billing_provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';

class ChatInputBar extends ConsumerStatefulWidget {
  final void Function(String text, List<Uint8List> images) onSend;
  final bool isGenerating;
  final bool isQuotaBlocked;
  final VoidCallback? onBlockedTap;

  const ChatInputBar({
    super.key,
    required this.onSend,
    this.isGenerating = false,
    this.isQuotaBlocked = false,
    this.onBlockedTap,
  });

  @override
  ConsumerState<ChatInputBar> createState() => _ChatInputBarState();
}

class _ChatInputBarState extends ConsumerState<ChatInputBar> {
  static const int _maxImages = 5;

  final TextEditingController _controller = TextEditingController();
  final ImagePicker _picker = ImagePicker();
  final List<Uint8List> _attachedImages = [];
  bool _canSend = false;
  bool _isPicking = false;

  @override
  void initState() {
    super.initState();
    _controller.addListener(_syncCanSend);
  }

  void _syncCanSend() {
    final next =
        _controller.text.trim().isNotEmpty || _attachedImages.isNotEmpty;
    if (next != _canSend) {
      setState(() => _canSend = next);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _handleSend() {
    if (widget.isGenerating) return;
    if (widget.isQuotaBlocked) {
      HapticFeedback.selectionClick();
      widget.onBlockedTap?.call();
      return;
    }
    final text = _controller.text.trim();
    if (text.isEmpty && _attachedImages.isEmpty) return;

    HapticFeedback.lightImpact();
    final images = List<Uint8List>.unmodifiable(_attachedImages);
    _controller.clear();
    setState(() {
      _attachedImages.clear();
      _canSend = false;
    });
    widget.onSend(text, images);
  }

  void _removeImageAt(int index) {
    HapticFeedback.selectionClick();
    setState(() {
      _attachedImages.removeAt(index);
      _canSend =
          _controller.text.trim().isNotEmpty || _attachedImages.isNotEmpty;
    });
  }

  Future<void> _openAttachmentOverflow() async {
    HapticFeedback.selectionClick();
    final canUseImages = ref.read(billingProvider).canUseImages;
    final bottomOffset = MediaQuery.of(context).padding.bottom +
        (_attachedImages.isNotEmpty ? 156 : 74);

    final choice = await showGeneralDialog<String>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Attachment options',
      barrierColor: CupertinoColors.black.withValues(alpha: 0.14),
      transitionDuration: const Duration(milliseconds: 220),
      pageBuilder: (dialogContext, animation, secondaryAnimation) {
        return DefaultTextStyle(
          style: AppTypography.body(dialogContext).copyWith(
            decoration: TextDecoration.none,
          ),
          child: Stack(
            children: [
              Positioned(
                left: AppSpacing.s12,
                bottom: bottomOffset,
                child: _AttachmentOverflowCard(
                  count: _attachedImages.length,
                  maxCount: _maxImages,
                  isLocked: !canUseImages,
                  onSelectCamera: () =>
                      Navigator.of(dialogContext).pop('camera'),
                  onSelectPhotos: () =>
                      Navigator.of(dialogContext).pop('photos'),
                ),
              ),
            ],
          ),
        );
      },
      transitionBuilder: (context, animation, secondaryAnimation, child) {
        final curved = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutCubic,
          reverseCurve: Curves.easeInCubic,
        );
        return FadeTransition(
          opacity: curved,
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.90, end: 1.0).animate(curved),
            alignment: Alignment.bottomLeft,
            child: child,
          ),
        );
      },
    );

    if (!mounted || choice == null) return;
    if (!canUseImages) {
      _showImagesLockedDialog();
      return;
    }
    if (_attachedImages.length >= _maxImages) {
      _showLimitReachedAlert();
      return;
    }

    if (choice == 'camera') {
      await _pickFromCamera();
    } else if (choice == 'photos') {
      await _pickFromGallery();
    }
  }

  Future<void> _pickFromCamera() async {
    if (_isPicking) return;
    setState(() => _isPicking = true);
    try {
      final file = await _picker.pickImage(
        source: ImageSource.camera,
        imageQuality: 85,
        maxWidth: 1600,
      );
      if (file == null) return;
      final bytes = await file.readAsBytes();
      if (!mounted) return;
      setState(() {
        if (_attachedImages.length < _maxImages) {
          _attachedImages.add(bytes);
        }
        _canSend =
            _controller.text.trim().isNotEmpty || _attachedImages.isNotEmpty;
      });
    } on UnimplementedError {
      if (mounted) _showCameraUnavailableDialog();
    } on PlatformException {
      if (mounted) _showCameraUnavailableDialog();
    } finally {
      if (mounted) setState(() => _isPicking = false);
    }
  }

  Future<void> _pickFromGallery() async {
    if (_isPicking) return;
    final remaining = _maxImages - _attachedImages.length;
    if (remaining <= 0) {
      _showLimitReachedAlert();
      return;
    }

    setState(() => _isPicking = true);
    try {
      final files = await _picker.pickMultiImage(
        imageQuality: 85,
        maxWidth: 1600,
        limit: remaining,
      );
      if (files.isEmpty) return;

      final selected = files.take(remaining);
      final loaded = <Uint8List>[];
      for (final file in selected) {
        loaded.add(await file.readAsBytes());
      }
      if (!mounted || loaded.isEmpty) return;

      setState(() {
        _attachedImages.addAll(loaded);
        _canSend =
            _controller.text.trim().isNotEmpty || _attachedImages.isNotEmpty;
      });

      if (files.length > remaining && mounted) {
        _showLimitReachedAlert();
      }
    } finally {
      if (mounted) setState(() => _isPicking = false);
    }
  }

  void _showImagesLockedDialog() {
    showCupertinoDialog<void>(
      context: context,
      builder: (ctx) => CupertinoAlertDialog(
        title: const Text('Dirista Sawirrada'),
        content: const Text(
          'Qorshaha bilaashka ah waxaa loogu talagalay su’aalaha qoraalka ah. Dirista sawirradu waxay kuu furmaan marka aad furato qorshaha Starter (\$0.50) ama kuwa ka sarreeya.',
        ),
        actions: [
          CupertinoDialogAction(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Haye'),
          ),
          CupertinoDialogAction(
            isDefaultAction: true,
            onPressed: () {
              Navigator.of(ctx).pop();
              context.push(AppRoutes.billing);
            },
            child: const Text('Fur Qorshe'),
          ),
        ],
      ),
    );
  }

  void _showLimitReachedAlert() {
    showCupertinoDialog<void>(
      context: context,
      builder: (ctx) => CupertinoAlertDialog(
        title: const Text('Maximum 5 Photos'),
        content: const Text(
          'You can attach up to 5 images at once. Remove one to add another.',
        ),
        actions: [
          CupertinoDialogAction(
            isDefaultAction: true,
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  void _showCameraUnavailableDialog() {
    showCupertinoDialog<void>(
      context: context,
      builder: (ctx) => CupertinoAlertDialog(
        title: const Text('Camera Unavailable'),
        content: const Text(
          'Camera capture is not supported on this device. Would you like to choose photos instead?',
        ),
        actions: [
          CupertinoDialogAction(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          CupertinoDialogAction(
            isDefaultAction: true,
            onPressed: () {
              Navigator.of(ctx).pop();
              _pickFromGallery();
            },
            child: const Text('Choose Photos'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final lang = ref.watch(studentProvider.select((s) => s.language));
    final strings = AppStrings(lang);
    final hasImages = _attachedImages.isNotEmpty;
    final radius = hasImages ? 24.0 : 28.0;

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.s12,
          AppSpacing.s4,
          AppSpacing.s12,
          AppSpacing.s12,
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(radius),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOutCubic,
              padding: EdgeInsets.fromLTRB(6, hasImages ? 8 : 5, 6, 5),
              decoration: BoxDecoration(
                color: AppColors.glassFill(context),
                borderRadius: BorderRadius.circular(radius),
                border: Border.all(
                  color: AppColors.glassBorder(context),
                  width: 0.6,
                ),
                boxShadow: [
                  BoxShadow(
                    color: CupertinoColors.black.withValues(
                      alpha: AppColors.isDark(context) ? 0.36 : 0.08,
                    ),
                    blurRadius: 16,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: AnimatedSize(
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeOutCubic,
                alignment: Alignment.bottomCenter,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (hasImages) ...[
                      SizedBox(
                        height: 78,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          padding: const EdgeInsets.symmetric(horizontal: 6),
                          itemCount: _attachedImages.length,
                          separatorBuilder: (context, index) =>
                              const SizedBox(width: 8),
                          itemBuilder: (context, index) {
                            return _AttachedThumbTile(
                              bytes: _attachedImages[index],
                              onRemove: () => _removeImageAt(index),
                            );
                          },
                        ),
                      ),
                      const SizedBox(height: 6),
                    ],
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        CupertinoButton(
                          padding: EdgeInsets.zero,
                          minimumSize: const Size(38, 38),
                          onPressed: _openAttachmentOverflow,
                          child: Semantics(
                            label: 'Add image',
                            button: true,
                            child: Container(
                              width: 34,
                              height: 34,
                              decoration: BoxDecoration(
                                color: AppColors.label(context)
                                    .withValues(alpha: 0.07),
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                CupertinoIcons.plus,
                                size: 19,
                                color: AppColors.label(context),
                              ),
                            ),
                          ),
                        ),
                        Expanded(
                          child: CupertinoTextField(
                            controller: _controller,
                            placeholder: strings.messagePlaceholder,
                            placeholderStyle: TextStyle(
                              color: AppColors.secondaryLabel(context),
                              fontSize: 16,
                            ),
                            style: TextStyle(
                              color: AppColors.label(context),
                              fontSize: 16,
                            ),
                            maxLines: 5,
                            minLines: 1,
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.s12,
                              vertical: 9,
                            ),
                            decoration: null,
                            textInputAction: TextInputAction.send,
                            onSubmitted: (_) => _handleSend(),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.s4),
                        Builder(
                          builder: (context) {
                            final canTapSend = _canSend &&
                                !widget.isGenerating &&
                                !widget.isQuotaBlocked;
                            final isBlockedTap =
                                widget.isQuotaBlocked && !widget.isGenerating;
                            return AnimatedScale(
                              scale: canTapSend ? 1.0 : 0.92,
                              duration: const Duration(milliseconds: 160),
                              curve: Curves.easeOut,
                              child: CupertinoButton(
                                padding: EdgeInsets.zero,
                                minimumSize: const Size(38, 38),
                                borderRadius: BorderRadius.circular(
                                    AppSpacing.radiusPill),
                                color: canTapSend
                                    ? AppColors.primary(context)
                                    : AppColors.separator(context),
                                onPressed: canTapSend
                                    ? _handleSend
                                    : (isBlockedTap
                                        ? () {
                                            HapticFeedback.selectionClick();
                                            widget.onBlockedTap?.call();
                                          }
                                        : null),
                                child: widget.isGenerating
                                    ? const CupertinoActivityIndicator(
                                        radius: 8,
                                      )
                                    : Icon(
                                        isBlockedTap
                                            ? CupertinoIcons.lock_fill
                                            : CupertinoIcons.arrow_up,
                                        size: isBlockedTap ? 16 : 19,
                                        color: canTapSend
                                            ? CupertinoColors.white
                                            : AppColors.secondaryLabel(context),
                                      ),
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _AttachmentOverflowCard extends StatelessWidget {
  final int count;
  final int maxCount;
  final bool isLocked;
  final VoidCallback onSelectCamera;
  final VoidCallback onSelectPhotos;

  const _AttachmentOverflowCard({
    required this.count,
    required this.maxCount,
    this.isLocked = false,
    required this.onSelectCamera,
    required this.onSelectPhotos,
  });

  @override
  Widget build(BuildContext context) {
    final dark = AppColors.isDark(context);

    return ClipRRect(
      borderRadius: BorderRadius.circular(22),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 28, sigmaY: 28),
        child: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: AppColors.glassFill(context),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              color: AppColors.glassBorder(context),
              width: 0.7,
            ),
            boxShadow: [
              BoxShadow(
                color:
                    CupertinoColors.black.withValues(alpha: dark ? 0.44 : 0.14),
                blurRadius: 24,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: IntrinsicHeight(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _AttachmentSourceBox(
                  icon: CupertinoIcons.camera_fill,
                  label: 'Camera',
                  subtitle: isLocked ? 'Starter+' : 'Take photo',
                  isLocked: isLocked,
                  onTap: onSelectCamera,
                ),
                const SizedBox(width: 10),
                _AttachmentSourceBox(
                  icon: CupertinoIcons.photo_on_rectangle,
                  label: 'Photos',
                  subtitle: isLocked
                      ? 'Starter+'
                      : (count > 0 ? '$count/$maxCount' : 'Up to $maxCount'),
                  isLocked: isLocked,
                  onTap: onSelectPhotos,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _AttachmentSourceBox extends StatefulWidget {
  final IconData icon;
  final String label;
  final String? subtitle;
  final bool isLocked;
  final VoidCallback onTap;

  const _AttachmentSourceBox({
    required this.icon,
    required this.label,
    this.subtitle,
    this.isLocked = false,
    required this.onTap,
  });

  @override
  State<_AttachmentSourceBox> createState() => _AttachmentSourceBoxState();
}

class _AttachmentSourceBoxState extends State<_AttachmentSourceBox> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final accent = AppColors.primary(context);

    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) => setState(() => _pressed = false),
      onTapCancel: () => setState(() => _pressed = false),
      onTap: () {
        HapticFeedback.selectionClick();
        widget.onTap();
      },
      child: AnimatedScale(
        scale: _pressed ? 0.94 : 1.0,
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeOutCubic,
        child: Container(
          width: 108,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
          decoration: ShapeDecoration(
            color: AppColors.cardBackground(context).withValues(alpha: 0.72),
            shape: AppSpacing.continuousShape(
              16,
              side: BorderSide(
                color: AppColors.separator(context),
                width: 0.6,
              ),
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: 0.14),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      widget.icon,
                      size: 19,
                      color: accent,
                    ),
                  ),
                  if (widget.isLocked)
                    Positioned(
                      right: -4,
                      bottom: -2,
                      child: Container(
                        width: 18,
                        height: 18,
                        decoration: BoxDecoration(
                          color: accent,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          CupertinoIcons.lock_fill,
                          size: 10,
                          color: CupertinoColors.white,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                widget.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppColors.label(context),
                ),
              ),
              if (widget.subtitle != null) ...[
                const SizedBox(height: 2),
                Text(
                  widget.subtitle!,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                    color: AppColors.secondaryLabel(context),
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

class _AttachedThumbTile extends StatelessWidget {
  final Uint8List bytes;
  final VoidCallback onRemove;

  const _AttachedThumbTile({
    required this.bytes,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 74,
      height: 74,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Container(
            decoration: ShapeDecoration(
              shape: AppSpacing.continuousShape(
                14,
                side: BorderSide(
                  color: AppColors.glassBorder(context),
                  width: 0.7,
                ),
              ),
            ),
            clipBehavior: Clip.antiAlias,
            child: Image.memory(
              bytes,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) => Center(
                child: Icon(
                  CupertinoIcons.photo,
                  color: AppColors.secondaryLabel(context),
                ),
              ),
            ),
          ),
          Positioned(
            top: 4,
            right: 4,
            child: GestureDetector(
              onTap: onRemove,
              child: Container(
                width: 22,
                height: 22,
                decoration: BoxDecoration(
                  color: CupertinoColors.black.withValues(alpha: 0.68),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: CupertinoColors.white.withValues(alpha: 0.25),
                    width: 0.6,
                  ),
                ),
                child: const Icon(
                  CupertinoIcons.xmark,
                  size: 12,
                  color: CupertinoColors.white,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
