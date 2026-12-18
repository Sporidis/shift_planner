import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shift_planner/features/schedule/domain/rules/rule_violation.dart';
import 'package:shift_planner/features/schedule/domain/rules/rules_engine.dart';
import 'package:shift_planner/features/schedule/presentation/providers/schedule_context_provider.dart';

/// The planning rules. A provider, so the shift dialog and the issues panel
/// share one engine, and a test can swap it for fake rules.
final rulesEngineProvider = Provider<RulesEngine>(
  (ref) => const RulesEngine.standard(),
);

/// Everything wrong in the selected week, for the issues panel.
final weekIssuesProvider = FutureProvider<List<RuleViolation>>((ref) async {
  final engine = ref.watch(rulesEngineProvider);
  final context = await ref.watch(scheduleContextProvider.future);
  return engine.checkWeek(context);
});
