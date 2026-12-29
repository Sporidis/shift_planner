import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:shift_planner/core/theme/app_constants.dart';
import 'package:shift_planner/core/theme/app_tokens.dart';
import 'package:shift_planner/core/theme/motion.dart';

/// How a [FlashHighlight] draws attention.
enum FlashStyle {
  /// The thing itself: a glowing ring and tint, and a small pop in size.
  /// For something small with room around it, like a shift bar.
  spot,

  /// The same pop, drawn on the app's top layer, above everything: for
  /// something that fills its whole cell, like a day header or a name.
  /// Drawn in place, the next cell would cover its glow and the grid's
  /// edge would cut it off.
  lifted,

  /// A soft tint behind a whole row, so the eye finds the row first and
  /// then the spot in it.
  band,
}

/// Points [child] out once: scrolls it into view, pulses it, holds a
/// moment and fades. Used when the manager taps an issue, to show where it
/// is.
///
/// Runs when it is first built. To flash the same thing again, give it a
/// new key.
class FlashHighlight extends StatefulWidget {
  const new({
    required this.child,
    this.style = FlashStyle.spot,
    this.color,
    super.key,
  });

  /// How long the whole flash takes: pulses, hold, fade.
  static const duration = Duration(milliseconds: 2400);

  /// The ring drawn over the child, for tests.
  static const ringKey = Key('flash-ring');

  final Widget child;
  final FlashStyle style;

  /// The color it flashes in, e.g. red for a problem that must be fixed;
  /// the focus blue when not given.
  final Color? color;

  @override
  State<FlashHighlight> createState() => _FlashHighlightState();
}

class _FlashHighlightState extends State<FlashHighlight>
    with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    vsync: this,
    duration: FlashHighlight.duration,
  );

  /// For [FlashStyle.lifted]: shows the popped copy on the top layer, and
  /// keeps it on top of the child wherever the child moves.
  final _portal = OverlayPortalController();
  final _link = LayerLink();

  /// The child's size, known after its first layout: the lifted copy gets
  /// the same.
  Size? _childSize;

  @override
  void initState() {
    super.initState();
    _controller.forward();
    if (widget.style == FlashStyle.lifted) {
      _controller.addStatusListener((status) {
        if (status == AnimationStatus.completed) _portal.hide();
      });
    }
    // A band only tints: the spot inside the row does the scrolling.
    if (widget.style == FlashStyle.band) return;
    // After the first frame: only then does this widget have a size and a
    // place on screen to scroll to.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (widget.style == FlashStyle.lifted) {
        setState(() => _childSize = context.size);
        _portal.show();
      }

      Scrollable.ensureVisible(
        context,
        alignment: 0.5,
        duration: _reduceMotion ? Duration.zero : AppMotion.slow,
        curve: AppMotion.curve,
      );
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// Set in the system's accessibility settings: no pulsing or growing,
  /// only a steady highlight that fades at the end.
  bool get _reduceMotion => context.reducesMotion;

  /// How strongly it shows, from 0 to 1, over the flash: one and a half
  /// pulses (0 → 1 → 0 → 1), a hold, then a fade. Steady with less motion.
  double _strength(double progress) {
    const pulsesEnd = 0.6;
    const holdEnd = 0.85;
    if (progress >= 1) return 0;
    if (progress >= holdEnd) return 1 - (progress - holdEnd) / (1 - holdEnd);
    if (_reduceMotion || progress >= pulsesEnd) return 1;
    return (1 - math.cos(progress / pulsesEnd * 3 * math.pi)) / 2;
  }

  @override
  Widget build(BuildContext context) {
    return switch (widget.style) {
      FlashStyle.band => _animated(
        (child, color, strength) => ColoredBox(
          color: color.withValues(alpha: 0.08 * strength),
          child: child,
        ),
      ),
      FlashStyle.spot => _animated(_spot),
      FlashStyle.lifted => _lifted(),
    };
  }

  /// The child drawn by [paint], again on every frame of the flash.
  Widget _animated(
    Widget Function(Widget child, Color color, double strength) paint,
  ) {
    final color = widget.color ?? AppTokens.of(context).focus;
    return AnimatedBuilder(
      animation: _controller,
      child: widget.child,
      builder: (context, child) =>
          paint(child!, color, _strength(_controller.value)),
    );
  }

  /// The child stays where it is; a popped copy of it is drawn on the top
  /// layer, right on top of it.
  Widget _lifted() {
    return CompositedTransformTarget(
      link: _link,
      child: OverlayPortal(
        controller: _portal,
        overlayChildBuilder: (_) {
          final size = _childSize;
          if (size == null) return const SizedBox.shrink();
          return Align(
            alignment: Alignment.topLeft,
            child: CompositedTransformFollower(
              link: _link,
              showWhenUnlinked: false,
              // Only a picture: taps and screen readers use the real one.
              child: IgnorePointer(
                child: ExcludeSemantics(
                  child: SizedBox.fromSize(
                    size: size,
                    child: _animated(
                      (child, color, strength) => _spot(
                        // Opaque, in the page's own color: the copy hides
                        // the original under it. See-through, both would
                        // show, the copy growing over the original.
                        DecoratedBox(
                          decoration: BoxDecoration(
                            color: Theme.of(context).scaffoldBackgroundColor,
                            borderRadius: _shape,
                          ),
                          child: child,
                        ),
                        color,
                        strength,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
        },
        child: widget.child,
      ),
    );
  }

  /// A glow behind the ring, and a small pop in size.
  Widget _spot(Widget child, Color color, double strength) {
    return Transform.scale(
      scale: _reduceMotion ? 1 : 1 + 0.06 * strength,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: _shape,
          boxShadow: [
            BoxShadow(
              color: color.withValues(alpha: 0.45 * strength),
              blurRadius: 12,
              spreadRadius: 1,
            ),
          ],
        ),
        child: _ring(child, color, strength),
      ),
    );
  }

  static final _shape = BorderRadius.circular(AppRadius.md);

  /// A tint and a ring on top of [child], inside its edges.
  Widget _ring(Widget child, Color color, double strength) {
    return DecoratedBox(
      key: FlashHighlight.ringKey,
      position: DecorationPosition.foreground,
      decoration: BoxDecoration(
        borderRadius: _shape,
        color: color.withValues(alpha: 0.14 * strength),
        // Drawn inside the edges, which is a border's default.
        border: Border.all(
          color: color.withValues(alpha: strength),
          width: 2.5,
        ),
      ),
      child: child,
    );
  }
}
