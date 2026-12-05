import 'dart:async';
import 'dart:math' as math;

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_spacing.dart';
import '../../models/game.dart';
import '../../models/game_category.dart';
import '../../models/game_session.dart';
import '../../models/round_outcome.dart';
import '../../models/validation_result.dart';
import '../../providers/session_provider.dart';
import '../../services/audio_service.dart';
import 'game_dialogs.dart';
import 'game_round_outcome.dart';
import 'result_screen.dart';
import 'widgets/game_analyzing_overlay.dart';
import 'widgets/game_camera_lifecycle.dart';
import 'widgets/game_camera_stage.dart';
import 'widgets/game_failure_overlay.dart';
import 'widgets/game_play_empty_view.dart';
import 'widgets/game_target_panel.dart';
import 'widgets/game_top_bar.dart';

/// Cœur du jeu : cible, chrono serveur, caméra, validation et résultat.
class GamePlayScreen extends StatefulWidget {
  const GamePlayScreen({super.key, required this.game, required this.category});

  final Game game;
  final GameCategory category;

  @override
  State<GamePlayScreen> createState() => _GamePlayScreenState();
}

class _GamePlayScreenState extends State<GamePlayScreen>
    with
        WidgetsBindingObserver,
        SingleTickerProviderStateMixin,
        GameCameraLifecycle<GamePlayScreen> {
  late final SessionProvider _session;
  late final AudioService _audio;
  late final AnimationController _shake;

  bool _isCapturing = false;
  bool _isSkipping = false;
  bool _showFailure = false;
  ValidationResult? _lastFailure;
  String? _failureMessage;
  bool _finishing = false;
  bool _dialogOpen = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _session = context.read<SessionProvider>();
    _audio = context.read<AudioService>();
    _shake = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 460),
    );
    _session.addListener(_checkSessionTimeout);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _checkSessionTimeout();
      if (!mounted || _finishing) return;
      if (_session.session != null && _session.isActive) {
        initCamera();
      }
    });
  }

  @override
  void dispose() {
    _session.removeListener(_checkSessionTimeout);
    WidgetsBinding.instance.removeObserver(this);
    unawaited(disposeCamera());
    _shake.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    handleCameraLifecycle(state);
  }

  void _checkSessionTimeout() {
    if (!mounted || _finishing || _dialogOpen) return;
    final GameSession? session = _session.session;
    if (session == null) return;
    if (!_session.isActive || _session.isValidating) return;
    if (_session.remaining > Duration.zero) return;

    unawaited(
      _finishWithFailure(
        failureOutcomeFromSession(
          game: widget.game,
          category: widget.category,
          session: session,
          remaining: _session.remaining,
          message: 'Le temps est écoulé.',
        ),
        record: true,
      ),
    );
  }

  Future<void> _confirmAbandon() async {
    if (_finishing) return;
    if (_session.isValidating) {
      _showSnack('Analyse en cours. Attends le résultat avant de quitter.');
      return;
    }
    final GameSession? session = _session.session;
    if (session == null) {
      Navigator.of(context).maybePop();
      return;
    }

    _dialogOpen = true;
    final bool? confirmed = await showAbandonGameDialog(context);
    _dialogOpen = false;

    if (!mounted) return;
    if (confirmed != true) {
      _checkSessionTimeout();
      return;
    }

    await _finishWithFailure(
      failureOutcomeFromSession(
        game: widget.game,
        category: widget.category,
        session: session,
        remaining: _session.remaining,
        message: 'Partie abandonnée.',
      ),
      record: true,
    );
  }

  Future<void> _confirmSkip() async {
    if (_session.isValidating) {
      _showSnack('Analyse en cours. Attends le résultat avant de changer.');
      return;
    }
    final GameSession? session = _session.session;
    if (session == null || _isSkipping) return;
    final int remainingSkips = _session.skipsRemaining;
    if (remainingSkips <= 0) return;

    _dialogOpen = true;
    final bool? confirmed = await showSkipTargetDialog(
      context,
      penalty: widget.game.skipPenalty,
      remainingSkips: remainingSkips,
    );
    _dialogOpen = false;

    if (!mounted) return;
    if (confirmed != true) {
      _checkSessionTimeout();
      return;
    }

    setState(() => _isSkipping = true);
    final bool skipped = await _session.skip();
    if (!mounted) return;
    setState(() => _isSkipping = false);

    if (!skipped) {
      if (_session.remaining == Duration.zero) {
        _checkSessionTimeout();
        return;
      }
      _showSnack(_session.error ?? 'Le changement d’objet a échoué. Réessaie.');
      return;
    }

    await HapticFeedback.selectionClick();
    if (!mounted) return;
    setState(() {
      _showFailure = false;
      _lastFailure = null;
      _failureMessage = null;
    });
    _checkSessionTimeout();
  }

  Future<void> _capture() async {
    final CameraController? controller = cameraController;
    if (controller == null || !controller.value.isInitialized) return;
    if (_isCapturing || _session.isValidating || _finishing) return;

    final GameSession? activeSession = _session.session;
    if (activeSession == null) return;

    setState(() {
      _isCapturing = true;
      _showFailure = false;
      _lastFailure = null;
      _failureMessage = null;
    });
    await HapticFeedback.mediumImpact();

    try {
      final XFile file = await controller.takePicture();
      final Uint8List bytes = await file.readAsBytes();
      if (!mounted) return;

      final ValidationResult? validation = await _session.validate(bytes);
      if (!mounted) return;

      if (validation == null) {
        await _audio.playError();
        if (!mounted) return;
        setState(() {
          _showFailure = true;
          _lastFailure = null;
          _failureMessage =
              _session.error ?? 'La validation a échoué. Réessaie.';
        });
        _shake.forward(from: 0);
        return;
      }

      // Les sons de réussite/échec sont joués une seule fois par le
      // SessionProvider : ne pas les rejouer ici.
      if (validation.success) {
        final RoundOutcome outcome =
            _session.outcome ??
            outcomeFromValidation(
              game: widget.game,
              category: widget.category,
              validation: validation,
              fallbackTarget: activeSession.target,
            );
        await HapticFeedback.heavyImpact();
        if (!mounted) return;
        _openResult(outcome);
        return;
      }

      await HapticFeedback.heavyImpact();
      if (!mounted) return;

      final RoundOutcome outcome = outcomeFromValidation(
        game: widget.game,
        category: widget.category,
        validation: validation,
        fallbackTarget: activeSession.target,
      );
      if (validation.sessionFinished || _session.remaining == Duration.zero) {
        await _finishWithFailure(outcome, record: true);
        return;
      }

      setState(() {
        _lastFailure = validation;
        _showFailure = true;
        _failureMessage = null;
      });
      _shake.forward(from: 0);
    } on CameraException catch (error) {
      if (!mounted) return;
      _showSnack(cameraMessageFor(error));
    } catch (_) {
      if (!mounted) return;
      _showSnack('La photo n’a pas pu être capturée. Réessaie.');
    } finally {
      if (mounted) {
        setState(() => _isCapturing = false);
      }
    }
  }

  void _openResult(RoundOutcome outcome) {
    if (_finishing) return;
    setState(() => _finishing = true);
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(builder: (_) => ResultScreen(outcome: outcome)),
    );
  }

  Future<void> _finishWithFailure(
    RoundOutcome outcome, {
    required bool record,
  }) async {
    if (_finishing) return;
    setState(() => _finishing = true);

    if (record) {
      // On attend l'enregistrement (abandon/expiration, score 0) : l'écran de
      // résultat recharge l'historique et le classement juste après.
      try {
        await _session.submitResult();
      } catch (_) {
        // Le résultat de la manche reste affichable même si l'enregistrement
        // échoue : l'erreur est déjà exposée par le provider.
      }
    }

    await _session.giveUp();
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(builder: (_) => ResultScreen(outcome: outcome)),
    );
  }

  void _showSnack(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  void _retryCamera() {
    unawaited(resumeCameraPreview());
    setState(() {
      _showFailure = false;
      _lastFailure = null;
      _failureMessage = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (bool didPop, Object? result) {
        if (!didPop) {
          unawaited(_confirmAbandon());
        }
      },
      child: Scaffold(
        appBar: GameTopBar(
          gameName: widget.game.name,
          categoryName: widget.category.name,
          onQuit: _confirmAbandon,
        ),
        body: Consumer<SessionProvider>(
          builder:
              (BuildContext context, SessionProvider session, Widget? child) {
                final GameSession? active = session.session;

                if (active == null) {
                  return GamePlayEmptyView(
                    finishing: _finishing,
                    onBack: () => Navigator.of(context).maybePop(),
                  );
                }

                return SafeArea(
                  top: false,
                  child: LayoutBuilder(
                    builder:
                        (BuildContext context, BoxConstraints constraints) {
                          final bool compact = constraints.maxHeight < 640;
                          return Column(
                            children: <Widget>[
                              GameTargetPanel(
                                remaining: session.remaining,
                                total: Duration(
                                  seconds: active.timeLimitSeconds,
                                ),
                                attempts: session.attempts,
                                target: active.target,
                                skipsRemaining: session.skipsRemaining,
                                skipPenalty: widget.game.skipPenalty,
                                onSkip: session.isValidating
                                    ? null
                                    : _confirmSkip,
                                skipping: _isSkipping,
                                compact: compact,
                              ),
                              const SizedBox(height: AppSpacing.sm),
                              Expanded(
                                child: Padding(
                                  padding: const EdgeInsets.fromLTRB(
                                    AppSpacing.md,
                                    0,
                                    AppSpacing.md,
                                    AppSpacing.sm,
                                  ),
                                  child: AnimatedBuilder(
                                    animation: _shake,
                                    builder:
                                        (BuildContext context, Widget? child) {
                                          final double t = _shake.value;
                                          final double dx =
                                              math.sin(t * math.pi * 6) *
                                              14 *
                                              (1 - t);
                                          return Transform.translate(
                                            offset: Offset(dx, 0),
                                            child: child,
                                          );
                                        },
                                    child: GameCameraStage(
                                      controller: cameraController,
                                      status: cameraGateStatus,
                                      errorMessage: cameraErrorMessage,
                                      isCapturing: _isCapturing,
                                      showCaptureUi:
                                          !_showFailure &&
                                          !session.isValidating,
                                      onCapture: _capture,
                                      onRequestPermission: () => initCamera(),
                                      onOpenSettings: () => openAppSettings(),
                                      onRetryPermission: () =>
                                          initCamera(requestPermission: false),
                                      overlay: _buildOverlay(session),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          );
                        },
                  ),
                );
              },
        ),
      ),
    );
  }

  Widget? _buildOverlay(SessionProvider session) {
    if (session.isValidating) {
      return const GameAnalyzingOverlay();
    }
    if (!cameraReady || !_showFailure) {
      return null;
    }

    return GameFailureOverlay(
      validation: _lastFailure,
      message: _failureMessage,
      canRetry: session.remaining > Duration.zero && !_session.isExpired,
      onRetry: _retryCamera,
      onClose: _retryCamera,
    );
  }
}
