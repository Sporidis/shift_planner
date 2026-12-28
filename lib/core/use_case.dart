import 'package:shift_planner/core/result.dart';

/// One thing the app can do, like saving a shift.
///
/// Every use case takes one [Input] and gives back a [Result]: the
/// [Output] when it worked, or why it failed. So they are all called the
/// same way, `await useCase(input)`, and a caller has to handle the
/// failure.
abstract interface class UseCase<Input, Output> {
  Future<Result<Output>> call(Input input);
}
