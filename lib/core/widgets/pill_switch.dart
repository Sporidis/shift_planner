import 'package:flutter/material.dart';
import 'package:shift_planner/core/theme/app_constants.dart';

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
/// One widget for all of them, so they look alike, and a later sliding
/// version only has to change this one.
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
        child: Row(
          mainAxisSize: fillWidth ? MainAxisSize.max : MainAxisSize.min,
          children: [
            for (final (value, label) in options)
              _wrapWidth(
                _PillOption(
                  label: label,
                  isSelected: value == selected,
                  emphasis: emphasis,
                  height: height,
                  onTap: () => onSelected(value),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _wrapWidth(Widget option) =>
      fillWidth ? Expanded(child: option) : option;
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
    final shape = BorderRadius.circular(AppRadius.md);
    final (background, foreground) = switch ((isSelected, emphasis)) {
      (true, PillEmphasis.lifted) => (colors.surface, colors.onSurface),
      (true, PillEmphasis.ink) => (colors.primary, colors.onPrimary),
      (false, _) => (null, colors.onSurfaceVariant),
    };

    return Semantics(
      inMutuallyExclusiveGroup: true,
      selected: isSelected,
      button: true,
      child: AnimatedContainer(
        duration: AppMotion.fast,
        curve: AppMotion.curve,
        decoration: BoxDecoration(
          color: background,
          borderRadius: shape,
          boxShadow: isSelected && emphasis == PillEmphasis.lifted
              ? [
                  BoxShadow(
                    color: colors.shadow.withValues(alpha: 0.12),
                    blurRadius: 2,
                    offset: const Offset(0, 1),
                  ),
                ]
              : null,
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: shape,
          child: Container(
            height: height,
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Text(
              label,
              maxLines: 1,
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                fontWeight: FontWeight.w500,
                fontFeatures: const [FontFeature.tabularFigures()],
                color: foreground,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
