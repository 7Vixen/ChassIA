import 'dart:async';

import 'package:camera/camera.dart';
import 'package:flutter/widgets.dart';
import 'package:permission_handler/permission_handler.dart';

import 'camera_permission_view.dart';

/// Cycle de vie de la caméra de l'écran de jeu : permission, aperçu,
/// pause/reprise et libération du capteur.
mixin GameCameraLifecycle<T extends StatefulWidget> on State<T> {
  CameraController? cameraController;
  CameraGateStatus cameraGateStatus = CameraGateStatus.checking;
  String? cameraErrorMessage;

  bool get cameraReady =>
      cameraGateStatus == CameraGateStatus.ready &&
      cameraController != null &&
      cameraController!.value.isInitialized;

  /// Demande la permission puis initialise la caméra arrière.
  Future<void> initCamera({bool requestPermission = true}) async {
    if (!mounted) return;
    setState(() {
      cameraGateStatus = CameraGateStatus.checking;
      cameraErrorMessage = null;
    });

    try {
      PermissionStatus status = await Permission.camera.status;
      if (status.isDenied && requestPermission) {
        status = await Permission.camera.request();
      }
      if (!mounted) return;

      if (status.isPermanentlyDenied || status.isRestricted) {
        _updateCameraStatus(CameraGateStatus.permanentlyDenied);
        return;
      }
      if (!status.isGranted) {
        _updateCameraStatus(CameraGateStatus.denied);
        return;
      }

      final List<CameraDescription> cameras = await availableCameras();
      if (!mounted) return;
      if (cameras.isEmpty) {
        _updateCameraStatus(CameraGateStatus.unavailable);
        return;
      }

      final CameraDescription description = cameras.firstWhere(
        (CameraDescription camera) =>
            camera.lensDirection == CameraLensDirection.back,
        orElse: () => cameras.first,
      );
      final CameraController controller = CameraController(
        description,
        ResolutionPreset.high,
        enableAudio: false,
        imageFormatGroup: ImageFormatGroup.jpeg,
      );
      try {
        await controller.initialize();
      } catch (_) {
        unawaited(controller.dispose());
        rethrow;
      }
      if (!mounted) {
        await controller.dispose();
        return;
      }

      final CameraController? previous = cameraController;
      cameraController = controller;
      if (previous != null) {
        unawaited(previous.dispose());
      }
      _updateCameraStatus(CameraGateStatus.ready);
    } on CameraException catch (error) {
      _updateCameraStatus(
        CameraGateStatus.failure,
        message: cameraMessageFor(error),
      );
    } catch (_) {
      _updateCameraStatus(
        CameraGateStatus.failure,
        message: 'La caméra n’a pas pu démarrer. Réessaie dans un instant.',
      );
    }
  }

  void _updateCameraStatus(CameraGateStatus status, {String? message}) {
    if (!mounted) return;
    setState(() {
      cameraGateStatus = status;
      cameraErrorMessage = message;
    });
  }

  /// Traduit une [CameraException] en message utilisateur.
  String cameraMessageFor(CameraException error) {
    switch (error.code) {
      case 'CameraAccessDenied':
      case 'CameraAccessDeniedWithoutPrompt':
        return 'Accès à la caméra refusé. Autorise la caméra pour jouer.';
      case 'CameraAccessRestricted':
        return 'L’accès à la caméra est restreint sur cet appareil.';
      case 'AudioAccessDenied':
      case 'AudioAccessDeniedWithoutPrompt':
        return 'Le micro est bloqué, mais la caméra devrait fonctionner.';
      default:
        return error.description?.trim().isNotEmpty == true
            ? error.description!
            : 'La caméra n’a pas pu démarrer.';
    }
  }

  /// Met l'aperçu en pause ou le reprend selon l'état de l'application.
  void handleCameraLifecycle(AppLifecycleState state) {
    if (!mounted) return;
    final CameraController? controller = cameraController;

    if (state == AppLifecycleState.resumed) {
      if (controller != null && controller.value.isInitialized) {
        unawaited(_resumePreview(controller));
      } else if (cameraGateStatus == CameraGateStatus.permanentlyDenied ||
          cameraGateStatus == CameraGateStatus.denied ||
          cameraGateStatus == CameraGateStatus.failure) {
        unawaited(initCamera(requestPermission: false));
      }
      return;
    }

    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden) {
      if (controller != null && controller.value.isInitialized) {
        unawaited(_pausePreview(controller));
      }
    }
  }

  Future<void> _pausePreview(CameraController controller) async {
    try {
      if (!controller.value.isPreviewPaused) {
        await controller.pausePreview();
      }
    } catch (_) {
      // Le capteur peut être déjà libéré par le système : rien à faire.
    }
  }

  Future<void> _resumePreview(CameraController controller) async {
    try {
      if (controller.value.isPreviewPaused) {
        await controller.resumePreview();
      }
    } catch (_) {
      // Le système peut refuser la reprise : l'utilisateur peut réessayer.
    }
  }

  /// Reprend l'aperçu s'il est en pause (retour au premier plan).
  Future<void> resumeCameraPreview() async {
    final CameraController? controller = cameraController;
    if (controller != null &&
        controller.value.isInitialized &&
        controller.value.isPreviewPaused) {
      await _resumePreview(controller);
    }
  }

  /// Libère le capteur. À appeler depuis `dispose`.
  Future<void> disposeCamera() async {
    final CameraController? controller = cameraController;
    cameraController = null;
    if (controller != null) {
      await controller.dispose();
    }
  }
}
