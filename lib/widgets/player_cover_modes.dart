import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mornye/providers/music_player_provider.dart';
import 'package:mornye/routes/now_playing_route.dart';

/// Renders the full-player cover artwork in Card (`default`), `vinyl`, or
/// `pulse` mode while keeping Mornye's transition hero and shadow aesthetics.
class PlayerCoverModeFrame extends ConsumerWidget {
  const PlayerCoverModeFrame({
    super.key,
    required this.coverStyle,
    required this.colorScheme,
    required this.child,
  });

  final String coverStyle;
  final ColorScheme colorScheme;
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (coverStyle == 'vinyl') {
      final playing = ref.watch(playbackPlayingProvider);
      return VinylArtworkView(
        playing: playing,
        accentColor: colorScheme.primary,
        child: child,
      );
    }
    if (coverStyle == 'pulse') {
      final playing = ref.watch(playbackPlayingProvider);
      return PulseArtworkView(
        playing: playing,
        accentColor: colorScheme.primary,
        child: child,
      );
    }
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        boxShadow: const [NowPlayingRoute.coverShadow],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: child,
      ),
    );
  }
}

/// BitChord-inspired rotating vinyl record view with concentric grooves,
/// specular highlight sheen, center album label, and spindle hole.
class VinylArtworkView extends StatefulWidget {
  const VinylArtworkView({
    super.key,
    required this.playing,
    required this.accentColor,
    required this.child,
  });

  final bool playing;
  final Color accentColor;
  final Widget child;

  @override
  State<VinylArtworkView> createState() => _VinylArtworkViewState();
}

class _VinylArtworkViewState extends State<VinylArtworkView>
    with SingleTickerProviderStateMixin {
  late final AnimationController _spin = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 14),
  );

  @override
  void initState() {
    super.initState();
    if (widget.playing) _spin.repeat();
  }

  @override
  void didUpdateWidget(VinylArtworkView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.playing != oldWidget.playing) {
      if (widget.playing) {
        _spin.repeat();
      } else {
        _spin.stop();
      }
    }
  }

  @override
  void dispose() {
    _spin.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    if (reduceMotion && _spin.isAnimating) {
      _spin.stop();
    }
    return AspectRatio(
      aspectRatio: 1,
      child: AnimatedBuilder(
        animation: _spin,
        builder: (context, label) => Transform.rotate(
          angle: reduceMotion ? 0 : _spin.value * 2 * math.pi,
          child: label,
        ),
        child: DecoratedBox(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            boxShadow: [
              NowPlayingRoute.coverShadow,
              BoxShadow(
                color: widget.accentColor.withValues(alpha: 0.22),
                blurRadius: 28,
                spreadRadius: 2,
              ),
            ],
          ),
          child: CustomPaint(
            foregroundPainter: _VinylGroovesPainter(
              accentColor: widget.accentColor,
            ),
            child: ClipOval(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  const ColoredBox(color: Color(0xFF101114)),
                  Center(
                    child: FractionallySizedBox(
                      widthFactor: 0.56,
                      heightFactor: 0.56,
                      child: ClipOval(child: widget.child),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _VinylGroovesPainter extends CustomPainter {
  const _VinylGroovesPainter({required this.accentColor});

  final Color accentColor;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.shortestSide / 2;

    // Subtle concentric vinyl grooves between outer edge and center label.
    final groovePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8;
    for (var r = radius * 0.62; r < radius * 0.96; r += radius * 0.045) {
      groovePaint.color = Colors.white.withValues(alpha: 0.075);
      canvas.drawCircle(center, r, groovePaint);
    }

    // Specular light sheen across the dark vinyl surface.
    final sheenPaint = Paint()
      ..shader = SweepGradient(
        colors: [
          Colors.white.withValues(alpha: 0.0),
          Colors.white.withValues(alpha: 0.14),
          Colors.white.withValues(alpha: 0.0),
          accentColor.withValues(alpha: 0.12),
          Colors.white.withValues(alpha: 0.0),
        ],
        stops: const [0.0, 0.18, 0.36, 0.68, 1.0],
      ).createShader(Rect.fromCircle(center: center, radius: radius))
      ..style = PaintingStyle.stroke
      ..strokeWidth = radius * 0.36;
    canvas.drawCircle(center, radius * 0.78, sheenPaint);

    // Outer rim ring.
    canvas.drawCircle(
      center,
      radius - 1,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..color = Colors.white.withValues(alpha: 0.16),
    );

    // Center spindle hole + metallic collar.
    canvas.drawCircle(
      center,
      radius * 0.085,
      Paint()..color = const Color(0xFF1A1B1F),
    );
    canvas.drawCircle(
      center,
      radius * 0.085,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = Colors.white.withValues(alpha: 0.35),
    );
    canvas.drawCircle(
      center,
      radius * 0.04,
      Paint()..color = Colors.black.withValues(alpha: 0.85),
    );
  }

  @override
  bool shouldRepaint(_VinylGroovesPainter oldDelegate) =>
      oldDelegate.accentColor != accentColor;
}

/// BitChord-inspired ambient breathing cover art with dynamic cover-palette
/// halo rings while playback is active.
class PulseArtworkView extends StatefulWidget {
  const PulseArtworkView({
    super.key,
    required this.playing,
    required this.accentColor,
    required this.child,
  });

  final bool playing;
  final Color accentColor;
  final Widget child;

  @override
  State<PulseArtworkView> createState() => _PulseArtworkViewState();
}

class _PulseArtworkViewState extends State<PulseArtworkView>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2200),
  );

  @override
  void initState() {
    super.initState();
    if (widget.playing) _pulse.repeat(reverse: true);
  }

  @override
  void didUpdateWidget(PulseArtworkView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.playing != oldWidget.playing) {
      if (widget.playing) {
        _pulse.repeat(reverse: true);
      } else {
        _pulse.animateTo(
          0,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return AnimatedBuilder(
      animation: _pulse,
      builder: (context, cover) {
        final t = reduceMotion ? 0.0 : Curves.easeInOutSine.transform(_pulse.value);
        final scale = 0.96 + 0.04 * t;
        return Stack(
          alignment: Alignment.center,
          clipBehavior: Clip.none,
          children: [
            Positioned.fill(
              child: Transform.scale(
                scale: 1.03 + 0.09 * t,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(28),
                    border: Border.all(
                      color: widget.accentColor.withValues(
                        alpha: (0.28 * (1 - t * 0.45)).clamp(0.0, 1.0),
                      ),
                      width: 2,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: widget.accentColor.withValues(
                          alpha: 0.24 + 0.16 * t,
                        ),
                        blurRadius: 28 + 18 * t,
                        spreadRadius: 2 + 6 * t,
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Transform.scale(scale: scale, child: cover),
          ],
        );
      },
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          boxShadow: const [NowPlayingRoute.coverShadow],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(22),
          child: widget.child,
        ),
      ),
    );
  }
}
