import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';
import 'package:shift_planner/core/theme/app_constants.dart';
import 'package:shift_planner/core/theme/motion.dart';

/// How a [PillSwitch] shows the chosen option.
enum PillEmphasis {
  /// Lifted out of a grey track: white with a soft shadow. For tabs and
  /// the sidebar's theme switch.
  lifted,

  /// Dark on a light track, for a switch that sits on its own, like the
  /// sign-in screen's theme switch.
  ink,
}

/// A small row of options, one chosen at a time: the design's switch for
/// Active / Archived and for the theme. Each option says whether it is
/// chosen to a screen reader.
///
/// The pill behind the chosen option stretches to a newly chosen one: its
/// front edge goes first, the back edge follows and springs a little past,
/// so the pill squeezes back to size. With less motion it is simply there.
class PillSwitch<T> extends StatelessWidget {
  const new({
    required this.options,
    required this.selected,
    required this.onSelected,
    this.emphasis = PillEmphasis.lifted,
    this.height = 26,
    this.fillWidth = false,
    this.semanticLabel,
    super.key,
  });

  /// On the sliding pill, for tests.
  static const pillKey = Key('pill-switch-pill');

  /// Room on each side of a label.
  static const _labelPadding = 10.0;

  /// Each option's value and label, in order.
  final List<(T value, String label)> options;
  final T selected;
  final void Function(T value) onSelected;
  final PillEmphasis emphasis;

  /// Of each option: 24 for tabs, 26 for the theme switches.
  final double height;

  /// Spread the options over the whole width, each as wide as the others,
  /// instead of each as wide as its label.
  final bool fillWidth;

  /// What the whole switch is about, e.g. "Theme".
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Semantics(
      label: semanticLabel,
      container: true,
      child: Container(
        padding: const EdgeInsets.all(2),
        decoration: BoxDecoration(
          color: switch (emphasis) {
            PillEmphasis.lifted => colors.surfaceContainerHighest,
            PillEmphasis.ink => colors.surfaceContainerLow,
          },
          borderRadius: BorderRadius.circular(AppRadius.lg),
          border: Border.all(color: colors.outlineVariant),
        ),
        child: fillWidth
            ? LayoutBuilder(
                builder: (context, constraints) => _options(context, [
                  for (final _ in options)
                    constraints.maxWidth / options.length,
                ]),
              )
            : _options(context, _labelWidths(context)),
      ),
    );
  }

  /// The pill behind the chosen option, and the options over it, each
  /// [widths] wide. The widths are known up front, so the pill knows where
  /// to go without measuring the options after they are laid out.
  Widget _options(BuildContext context, List<double> widths) {
    final selectedIndex = options.indexWhere((option) => option.$1 == selected);
    final pillLeft = widths
        .take(selectedIndex)
        .fold<double>(0, (left, width) => left + width);

    return Stack(
      // The spring goes a little past the option: let it show.
      clipBehavior: Clip.none,
      children: [
        if (selectedIndex >= 0)
          _JellyPill(
            key: pillKey,
            index: selectedIndex,
            left: pillLeft,
            width: widths[selectedIndex],
            child: _Pill(emphasis),
          ),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final (index, (value, label)) in options.indexed)
              SizedBox(
                width: widths[index],
                child: _PillOption(
                  label: label,
                  isSelected: value == selected,
                  emphasis: emphasis,
                  height: height,
                  onTap: () => onSelected(value),
                ),
              ),
          ],
        ),
      ],
    );
  }

  /// Each label's width, with its padding, at the user's text size.
  List<double> _labelWidths(BuildContext context) {
    final style = _labelStyle(context);
    final textScaler = MediaQuery.textScalerOf(context);
    final textDirection = Directionality.of(context);

    return [
      for (final (_, label) in options)
        () {
          final painter = TextPainter(
            text: TextSpan(text: label, style: style),
            textDirection: textDirection,
            textScaler: textScaler,
            maxLines: 1,
          )..layout();
          final width = painter.width.ceilToDouble() + 2 * _labelPadding;
          painter.dispose();
          return width;
        }(),
    ];
  }
}

/// The labels' style: one place, so measuring and showing them agree.
TextStyle? _labelStyle(BuildContext context) => Theme.of(context)
    .textTheme
    .labelMedium
    ?.copyWith(
      fontWeight: FontWeight.w500,
      fontFeatures: const [FontFeature.tabularFigures()],
    );

/// Puts [child] at [left], [width] wide. When [index] changes, it
/// stretches there: the front edge leaves first and quickly, the back edge
/// a moment later with [AppMotion.spring], so it ends past the new spot and
/// settles back.
class _JellyPill extends StatefulWidget {
  const new({
    required this.index,
    required this.left,
    required this.width,
    required this.child,
    super.key,
  });

  /// Which option it is behind.
  final int index;
  final double left;
  final double width;
  final Widget child;

  @override
  State<_JellyPill> createState() => _JellyPillState();
}

class _JellyPillState extends State<_JellyPill>
    with SingleTickerProviderStateMixin {
  /// The front edge: on its way at once, there by 60 %.
  static const _front = Interval(0, 0.6, curve: AppMotion.curve);

  /// The back edge: leaves at 20 %, overshoots, settles at the end.
  static const _back = Interval(0.2, 1, curve: AppMotion.spring);

  /// Starts at the end: the first frame shows the pill where it belongs.
  late final _controller = AnimationController(vsync: this, value: 1);

  late double _fromLeft = widget.left;
  late double _fromRight = widget.left + widget.width;
  late double _toLeft = _fromLeft;
  late double _toRight = _fromRight;
  bool _movesRight = true;

  @override
  void didUpdateWidget(_JellyPill oldWidget) {
    super.didUpdateWidget(oldWidget);
    final left = widget.left;
    final right = widget.left + widget.width;
    if (left == _toLeft && right == _toRight) return;

    // The same option, only wider or narrower, as when the window is
    // resized: no stretch, it is just there.
    if (widget.index == oldWidget.index) {
      _fromLeft = _toLeft = left;
      _fromRight = _toRight = right;
      _controller.value = 1;
      return;
    }

    // From where it is now, so a tap halfway through doesn't make it jump.
    final (currentLeft, currentRight) = _edges();
    _fromLeft = currentLeft;
    _fromRight = currentRight;
    _toLeft = left;
    _toRight = right;
    _movesRight = _toLeft > _fromLeft;

    // Long enough for both edges, one after the other.
    _controller.duration = context.motion(AppMotion.page);
    if (_controller.duration == Duration.zero) {
      _controller.value = 1;
    } else {
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// Where the left and right edges are at this point of the stretch.
  (double, double) _edges() {
    final progress = _controller.value;
    final front = _front.transform(progress);
    final back = _back.transform(progress);
    return (
      lerpDouble(_fromLeft, _toLeft, _movesRight ? back : front)!,
      lerpDouble(_fromRight, _toRight, _movesRight ? front : back)!,
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      child: widget.child,
      builder: (context, child) {
        final (left, right) = _edges();
        return Positioned(
          left: left,
          top: 0,
          bottom: 0,
          // Never inside out, however far the back edge springs.
          width: (right - left).clamp(0, double.infinity),
          child: child!,
        );
      },
    );
  }
}

/// The chosen option's background: white and lifted, or dark.
class _Pill extends StatelessWidget {
  const new(this.emphasis);

  final PillEmphasis emphasis;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: switch (emphasis) {
          PillEmphasis.lifted => colors.surface,
          PillEmphasis.ink => colors.primary,
        },
        borderRadius: BorderRadius.circular(AppRadius.md),
        boxShadow: emphasis == PillEmphasis.lifted
            ? [
                BoxShadow(
                  color: colors.shadow.withValues(alpha: 0.12),
                  blurRadius: 2,
                  offset: const Offset(0, 1),
                ),
              ]
            : null,
      ),
    );
  }
}

class _PillOption extends StatelessWidget {
  const new({
    required this.label,
    required this.isSelected,
    required this.emphasis,
    required this.height,
    required this.onTap,
  });

  final String label;
  final bool isSelected;
  final PillEmphasis emphasis;
  final double height;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final foreground = switch ((isSelected, emphasis)) {
      (true, PillEmphasis.lifted) => colors.onSurface,
      (true, PillEmphasis.ink) => colors.onPrimary,
      (false, _) => colors.onSurfaceVariant,
    };

    return Semantics(
      inMutuallyExclusiveGroup: true,
      selected: isSelected,
      button: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.md),
        child: Container(
          height: height,
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(
            horizontal: PillSwitch._labelPadding,
          ),
          // The label's color follows the pill, not ahead of it.
          child: AnimatedDefaultTextStyle(
            duration: context.motion(AppMotion.medium),
            curve: AppMotion.curve,
            style:
                _labelStyle(context)?.copyWith(color: foreground) ??
                TextStyle(color: foreground),
            child: Text(label, maxLines: 1),
          ),
        ),
      ),
    );
  }
}
