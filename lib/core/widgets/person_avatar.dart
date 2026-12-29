import 'package:flutter/material.dart';
import 'package:shift_planner/core/theme/app_tokens.dart';
import 'package:shift_planner/core/theme/location_color.dart';

/// The round initials: filled with the location color for a lead, quiet
/// for everyone else.
///
/// Used wherever a person is shown: the timeline, the shift dialog's
/// person picker, the employees list and the sidebar.
class PersonAvatar extends StatelessWidget {
  const new({required this.name, this.leadColor, this.size = 24, super.key});

  /// The full name: the avatar shows its initials.
  final String name;

  /// The color of the location this person leads, if any.
  final LocationColor? leadColor;

  final double size;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final color = leadColor;
    final fill = color == null
        ? scheme.surfaceContainerHighest
        : AppTokens.of(context).location(color).dot;

    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: fill,
        shape: BoxShape.circle,
        border: color == null ? Border.all(color: scheme.outlineVariant) : null,
      ),
      child: Text(
        initialsOf(name),
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          fontSize: 10,
          fontWeight: FontWeight.w600,
          // The location colors are mid-tones in both themes, so white
          // reads on every one of them; the quiet avatar uses normal text.
          color: color == null ? scheme.onSurface : Colors.white,
        ),
      ),
    );
  }
}

/// "TP" for "Tom Peeters": the first letter of the first two words that
/// start with a capital ("Jonas De Smet" → "JD").
String initialsOf(String name) => name
    .split(' ')
    .where((word) => word.isNotEmpty && word[0] == word[0].toUpperCase())
    .take(2)
    .map((word) => word[0])
    .join();
