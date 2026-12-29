import 'package:flutter/material.dart';
import 'package:shift_planner/core/theme/app_constants.dart';

/// The bakery's name with its dark "K" square: on the sign-in screen and
/// at the top of the sidebar.
class BrandMark extends StatelessWidget {
  const new({this.size = 24, super.key});

  /// Of the square: 24 on the sign-in screen, 22 in the sidebar.
  final double size;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    return Row(
      spacing: 9,
      children: [
        Container(
          width: size,
          height: size,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: colors.primary,
            borderRadius: BorderRadius.circular(AppRadius.md),
          ),
          // The name beside it says it all: the letter is decoration.
          child: ExcludeSemantics(
            child: Text(
              'K',
              style: text.labelMedium?.copyWith(
                color: colors.onPrimary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
        // Shortens rather than overflows, for a longer name or a larger
        // text size.
        Flexible(
          child: Text(
            'De Korenaar',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: text.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
          ),
        ),
      ],
    );
  }
}
