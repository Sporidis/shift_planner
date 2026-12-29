import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shift_planner/core/theme/app_constants.dart';
import 'package:shift_planner/core/theme/app_theme.dart';
import 'package:shift_planner/core/theme/app_tokens.dart';
import 'package:shift_planner/core/theme/theme_provider.dart';
import 'package:shift_planner/core/widgets/pill_switch.dart';
import 'package:shift_planner/features/auth/presentation/providers/signed_in_name_provider.dart';
import 'package:shift_planner/features/auth/presentation/widgets/sign_out_button.dart';
import 'package:shift_planner/features/schedule/presentation/widgets/person_avatar.dart';

/// One place the sidebar and the bottom bar lead to.
typedef AppDestination = ({
  IconData icon,
  IconData selectedIcon,
  String label,

  /// A small grey word after the label, like "V2"; `null` for none.
  String? note,
});

/// The design's sidebar, 216 wide: the bakery's name, the pages, and at
/// the bottom the theme switch and who is signed in.
class AppSidebar extends ConsumerWidget {
  const new({
    required this.destinations,
    required this.selectedIndex,
    required this.onSelected,
    super.key,
  });

  static const width = 216.0;

  final List<AppDestination> destinations;
  final int selectedIndex;
  final void Function(int index) onSelected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = Theme.of(context).colorScheme;

    return Container(
      width: width,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 14),
      decoration: BoxDecoration(
        color: colors.surfaceContainer,
        border: Border(right: BorderSide(color: colors.outlineVariant)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 2,
        children: [
          const _Brand(),
          for (final (index, destination) in destinations.indexed)
            _NavRow(
              destination: destination,
              isSelected: index == selectedIndex,
              onTap: () => onSelected(index),
            ),
          const Spacer(),
          PillSwitch<AppTheme>(
            fillWidth: true,
            semanticLabel: 'Theme',
            // Glass joins once that theme exists.
            options: const [(AppTheme.light, 'Light'), (AppTheme.dark, 'Dark')],
            selected: ref.watch(appThemeProvider),
            onSelected: ref.read(appThemeProvider.notifier).select,
          ),
          _SignedIn(name: ref.watch(signedInNameProvider)),
        ],
      ),
    );
  }
}

/// The square "K" and "De Korenaar".
class _Brand extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 6, 8, 16),
      child: Row(
        spacing: 9,
        children: [
          Container(
            width: 22,
            height: 22,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: colors.primary,
              borderRadius: BorderRadius.circular(AppRadius.md),
            ),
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
      ),
    );
  }
}

/// One page in the sidebar: icon, label and note, the current one on a
/// light fill.
class _NavRow extends StatelessWidget {
  const new({
    required this.destination,
    required this.isSelected,
    required this.onTap,
  });

  final AppDestination destination;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final foreground = isSelected ? colors.onSurface : colors.onSurfaceVariant;
    final note = destination.note;
    final shape = BorderRadius.circular(AppRadius.md);

    return Semantics(
      selected: isSelected,
      button: true,
      child: Material(
        // The design's "active": the text color, faintly.
        color: isSelected ? _activeFill(context) : Colors.transparent,
        borderRadius: shape,
        child: InkWell(
          onTap: onTap,
          borderRadius: shape,
          child: Container(
            height: 32,
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Row(
              spacing: 9,
              children: [
                Icon(
                  isSelected ? destination.selectedIcon : destination.icon,
                  size: 16,
                  color: foreground,
                ),
                Expanded(
                  child: Text(
                    destination.label,
                    style: text.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w500,
                      color: foreground,
                    ),
                  ),
                ),
                if (note != null)
                  Text(
                    note,
                    style: text.labelSmall?.copyWith(
                      color: AppTokens.of(context).faint,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// 6% of the text color in light, 8% in dark, as in the design.
  Color _activeFill(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final isDark = colors.brightness == Brightness.dark;
    return colors.onSurface.withValues(alpha: isDark ? 0.08 : 0.06);
  }
}

/// Who is signed in: initials and name, and the way out.
class _SignedIn extends StatelessWidget {
  const new({required this.name});

  /// `null` when the name is not known.
  final String? name;

  @override
  Widget build(BuildContext context) {
    final name = this.name;

    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 12, 0, 2),
      child: Row(
        spacing: 9,
        children: [
          if (name != null) PersonAvatar(name: name, size: 22),
          Expanded(
            child: Text(
              name ?? 'Signed in',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ),
          const SignOutButton(),
        ],
      ),
    );
  }
}
