import 'package:flutter/material.dart';
import 'package:shift_planner/core/theme/app_tokens.dart';
import 'package:shift_planner/core/theme/location_color.dart';

// Colors come from the Foundations board of the design.
// Design token → Flutter role:
//   --bg           surface
//   --side         surfaceContainer          (sidebar)
//   --raised       surfaceContainerLow       (panels, cards)
//   --pop          surfaceContainerHigh      (dialogs, menus)
//   --well         surfaceContainerHighest   (inputs, wells)
//   --line         outlineVariant
//   --line-strong  outline
//   --text / --muted   onSurface / onSurfaceVariant
//   --ink / --ink-on   primary / onPrimary
//   --err          error
//   --warn, --warn-text, --faint, --focus, location colors → AppTokens

/// Light theme colors.
const lightScheme = ColorScheme(
  brightness: Brightness.light,
  primary: Color(0xFF191918),
  onPrimary: Color(0xFFFFFFFF),
  secondary: Color(0xFF191918),
  onSecondary: Color(0xFFFFFFFF),
  error: Color(0xFFC4320A),
  onError: Color(0xFFFFFFFF),
  surface: Color(0xFFFBFBFA),
  onSurface: Color(0xFF191918),
  onSurfaceVariant: Color(0xFF5F5E5A),
  surfaceContainer: Color(0xFFF6F6F4),
  surfaceContainerLow: Color(0xFFFFFFFF),
  surfaceContainerHigh: Color(0xFFFFFFFF),
  surfaceContainerHighest: Color(0xFFF2F2EF),
  outline: Color(0xFFCFCDC7),
  outlineVariant: Color(0xFFE7E6E2),
  scrim: Color(0x2E191918),
  surfaceTint: Colors.transparent,
);

/// Dark theme colors.
const darkScheme = ColorScheme(
  brightness: Brightness.dark,
  primary: Color(0xFFEDEDEA),
  onPrimary: Color(0xFF111110),
  secondary: Color(0xFFEDEDEA),
  onSecondary: Color(0xFF111110),
  error: Color(0xFFF2795A),
  onError: Color(0xFF111110),
  surface: Color(0xFF0F0F0E),
  onSurface: Color(0xFFEDEDEA),
  onSurfaceVariant: Color(0xFFA3A29C),
  surfaceContainer: Color(0xFF131312),
  surfaceContainerLow: Color(0xFF1A1A19),
  surfaceContainerHigh: Color(0xFF1C1C1B),
  surfaceContainerHighest: Color(0xFF181817),
  outline: Color(0xFF3A3A37),
  outlineVariant: Color(0xFF262624),
  scrim: Color(0x73000000),
  surfaceTint: Colors.transparent,
);

/// Light theme tokens.
const lightTokens = AppTokens(
  warn: Color(0xFFD9730D),
  warnText: Color(0xFF9A4A06),
  faint: Color(0xFF6E6D68),
  focus: Color(0xFF2F6FEB),
  locationColors: _lightLocations,
  popShadow: [
    BoxShadow(color: Color(0x38000000), offset: Offset(0, 24), blurRadius: 64),
    BoxShadow(color: Color(0x0F000000), offset: Offset(0, 2), blurRadius: 6),
  ],
);

/// Dark theme tokens.
const darkTokens = AppTokens(
  warn: Color(0xFFF0913A),
  warnText: Color(0xFFF6B57A),
  faint: Color(0xFF86857E),
  focus: Color(0xFF6E9BF5),
  locationColors: _darkLocations,
  popShadow: [
    BoxShadow(color: Color(0x73000000), offset: Offset(0, 30), blurRadius: 80),
  ],
);

// Blue, green, purple and amber come from the design.
// Red, teal, pink and slate are new: check them on the Foundations board.
const Map<LocationColor, ChipColors> _lightLocations = {
  LocationColor.blue: ChipColors(
    dot: Color(0xFF3E6FD8),
    background: Color(0xFFE4EBFB),
    foreground: Color(0xFF1F3F86),
  ),
  LocationColor.green: ChipColors(
    dot: Color(0xFF178A70),
    background: Color(0xFFDCF1EA),
    foreground: Color(0xFF0D4D3E),
  ),
  LocationColor.purple: ChipColors(
    dot: Color(0xFF7A55C9),
    background: Color(0xFFECE6FA),
    foreground: Color(0xFF41257A),
  ),
  LocationColor.amber: ChipColors(
    dot: Color(0xFFB9781A),
    background: Color(0xFFF7EBD3),
    foreground: Color(0xFF5F3707),
  ),
  LocationColor.red: ChipColors(
    dot: Color(0xFFD0443A),
    background: Color(0xFFFBE5E2),
    foreground: Color(0xFF7A1F17),
  ),
  LocationColor.teal: ChipColors(
    dot: Color(0xFF1C8FA6),
    background: Color(0xFFDDF0F4),
    foreground: Color(0xFF0B4A57),
  ),
  LocationColor.pink: ChipColors(
    dot: Color(0xFFC24A8C),
    background: Color(0xFFF9E3EF),
    foreground: Color(0xFF6B1D49),
  ),
  LocationColor.slate: ChipColors(
    dot: Color(0xFF6B7280),
    background: Color(0xFFECEDEF),
    foreground: Color(0xFF33373F),
  ),
};

const Map<LocationColor, ChipColors> _darkLocations = {
  LocationColor.blue: ChipColors(
    dot: Color(0xFF3E6FD8),
    background: Color(0x425A87EB),
    foreground: Color(0xFFD3DEFA),
  ),
  LocationColor.green: ChipColors(
    dot: Color(0xFF178A70),
    background: Color(0x4228AA87),
    foreground: Color(0xFFC6EEE1),
  ),
  LocationColor.purple: ChipColors(
    dot: Color(0xFF7A55C9),
    background: Color(0x478C69DC),
    foreground: Color(0xFFE1D6FA),
  ),
  LocationColor.amber: ChipColors(
    dot: Color(0xFFB9781A),
    background: Color(0x42D79632),
    foreground: Color(0xFFF6E1BC),
  ),
  LocationColor.red: ChipColors(
    dot: Color(0xFFD0443A),
    background: Color(0x42E15A4B),
    foreground: Color(0xFFF8D3CD),
  ),
  LocationColor.teal: ChipColors(
    dot: Color(0xFF1C8FA6),
    background: Color(0x422DAAC3),
    foreground: Color(0xFFC7EBF2),
  ),
  LocationColor.pink: ChipColors(
    dot: Color(0xFFC24A8C),
    background: Color(0x42D764A5),
    foreground: Color(0xFFF6D3E6),
  ),
  LocationColor.slate: ChipColors(
    dot: Color(0xFF6B7280),
    background: Color(0x42969BA5),
    foreground: Color(0xFFE0E2E6),
  ),
};
