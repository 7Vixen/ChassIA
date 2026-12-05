import 'package:camera/camera.dart';
import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import 'camera_permission_view.dart';

/// Zone caméra : aperçu, permissions, cadre de scan et bouton de capture.
class GameCameraStage extends StatelessWidget {
  const GameCameraStage({
    super.key,
    required this.controller,
    required this.status,
    required this.errorMessage,
    required this.isCapturing,
    required this.showCaptureUi,
    required this.onCapture,
    required this.onRequestPermission,
    required this.onOpenSettings,
    required this.onRetryPermission,
    this.overlay,
  });

  final CameraController? controller;
  final CameraGateStatus status;
  final String? errorMessage;
  final bool isCapturing;
  final bool showCaptureUi;
  final VoidCallback onCapture;
  final VoidCallback onRequestPermission;
  final VoidCallback onOpenSettings;
  final VoidCallback onRetryPermission;
  final Widget? overlay;

  bool get _ready =>
      status == CameraGateStatus.ready &&
      controller != null &&
      controller!.value.isInitialized;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final bool ready = _ready;

    return ClipRRect(
      borderRadius: AppRadius.lgAll,
      child: ColoredBox(
        color: scheme.surfaceContainerHighest,
        child: Stack(
          fit: StackFit.expand,
          children: <Widget>[
            if (ready)
              _buildCameraPreview(controller!)
            else
              CameraPermissionView(
                status: status,
                message: errorMessage,
                onRequest: onRequestPermission,
                onOpenSettings: onOpenSettings,
                onRetry: onRetryPermission,
              ),
            if (ready && showCaptureUi) ...<Widget>[
              Positioned.fill(
                child: IgnorePointer(
                  child: CustomPaint(
                    painter: _ScanFramePainter(
                      color: AppColors.onDark.withValues(alpha: 0.9),
                    ),
                  ),
                ),
              ),
              Positioned(
                top: AppSpacing.md,
                left: AppSpacing.md,
                right: AppSpacing.md,
                child: Center(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                      vertical: AppSpacing.sm,
                    ),
                    decoration: BoxDecoration(
                      color: scheme.scrim.withValues(alpha: 0.55),
                      borderRadius: AppRadius.pillAll,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        const Icon(
                          Icons.center_focus_weak_rounded,
                          size: 16,
                          color: AppColors.onDark,
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        Flexible(
                          child: Text(
                            'Cadre bien l’objet puis prends la photo',
                            style: Theme.of(context).textTheme.labelMedium
                                ?.copyWith(color: AppColors.onDark),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              Positioned(
                left: 0,
                right: 0,
                bottom: AppSpacing.lg,
                child: Center(
                  child: _CaptureButton(
                    busy: isCapturing,
                    onTap: isCapturing ? null : onCapture,
                  ),
                ),
              ),
            ],
            ?overlay,
          ],
        ),
      ),
    );
  }

  Widget _buildCameraPreview(CameraController controller) {
    final Size? previewSize = controller.value.previewSize;
    if (previewSize == null) {
      return const SizedBox.expand();
    }

    // Les dimensions du capteur sont données en paysage : on les inverse pour
    // remplir l'aperçu en portrait sans déformation.
    return SizedBox.expand(
      child: FittedBox(
        fit: BoxFit.cover,
        child: SizedBox(
          width: previewSize.height,
          height: previewSize.width,
          child: CameraPreview(controller),
        ),
      ),
    );
  }
}

class _CaptureButton extends StatelessWidget {
  const _CaptureButton({required this.busy, required this.onTap});

  final bool busy;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;

    return Semantics(
      button: true,
      label: 'Prendre la photo',
      enabled: !busy,
      child: Material(
        color: AppColors.onDark,
        shape: const CircleBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: busy ? null : onTap,
          child: SizedBox(
            width: 76,
            height: 76,
            child: Center(
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                width: 58,
                height: 58,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: busy ? scheme.surfaceContainerHighest : scheme.primary,
                ),
                child: busy
                    ? Padding(
                        padding: const EdgeInsets.all(AppSpacing.md),
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: scheme.primary,
                        ),
                      )
                    : Icon(
                        Icons.photo_camera_rounded,
                        size: 28,
                        color: scheme.onPrimary,
                      ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ScanFramePainter extends CustomPainter {
  const _ScanFramePainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    const double margin = AppSpacing.lg;
    const double length = 30;
    final Paint paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;

    final double left = margin;
    final double top = margin;
    final double right = size.width - margin;
    final double bottom = size.height - margin;

    // Coins supérieurs.
    canvas.drawLine(Offset(left, top + length), Offset(left, top), paint);
    canvas.drawLine(Offset(left, top), Offset(left + length, top), paint);
    canvas.drawLine(Offset(right - length, top), Offset(right, top), paint);
    canvas.drawLine(Offset(right, top), Offset(right, top + length), paint);

    // Coins inférieurs.
    canvas.drawLine(Offset(left, bottom - length), Offset(left, bottom), paint);
    canvas.drawLine(Offset(left, bottom), Offset(left + length, bottom), paint);
    canvas.drawLine(
      Offset(right - length, bottom),
      Offset(right, bottom),
      paint,
    );
    canvas.drawLine(
      Offset(right, bottom),
      Offset(right, bottom - length),
      paint,
    );
  }

  @override
  bool shouldRepaint(_ScanFramePainter oldDelegate) {
    return oldDelegate.color != color;
  }
}
