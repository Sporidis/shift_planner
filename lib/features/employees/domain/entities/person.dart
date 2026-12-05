import 'package:meta/meta.dart';

/// What a person does.
enum JobFunction { baker, seller }

/// Someone who can be scheduled.
@immutable
final class Person {
  const new({
    required this.id,
    required this.firstName,
    required this.lastName,
    required this.jobFunction,
    required this.contractHours,
    required this.homeLocationId,
    this.isStudent = false,
    this.archivedAt,
  });

  final String id;
  final String firstName;
  final String lastName;
  final JobFunction jobFunction;

  /// Hours per week in the contract.
  final double contractHours;
  final String homeLocationId;
  final bool isStudent;

  /// When the person was archived. `null` means active.
  final DateTime? archivedAt;

  String get fullName => '$firstName $lastName';

  bool get isActive => archivedAt == null;

  Person copyWith({
    String? id,
    String? firstName,
    String? lastName,
    JobFunction? jobFunction,
    double? contractHours,
    String? homeLocationId,
    bool? isStudent,
  }) {
    return Person(
      id: id ?? this.id,
      firstName: firstName ?? this.firstName,
      lastName: lastName ?? this.lastName,
      jobFunction: jobFunction ?? this.jobFunction,
      contractHours: contractHours ?? this.contractHours,
      homeLocationId: homeLocationId ?? this.homeLocationId,
      isStudent: isStudent ?? this.isStudent,
      archivedAt: archivedAt,
    );
  }

  /// A copy marked as archived at [at].
  Person archive(DateTime at) => _withArchivedAt(at);

  /// A copy that is active again.
  Person restore() => _withArchivedAt(null);

  Person _withArchivedAt(DateTime? value) => Person(
    id: id,
    firstName: firstName,
    lastName: lastName,
    jobFunction: jobFunction,
    contractHours: contractHours,
    homeLocationId: homeLocationId,
    isStudent: isStudent,
    archivedAt: value,
  );

  @override
  bool operator ==(Object other) =>
      other is Person &&
      other.id == id &&
      other.firstName == firstName &&
      other.lastName == lastName &&
      other.jobFunction == jobFunction &&
      other.contractHours == contractHours &&
      other.homeLocationId == homeLocationId &&
      other.isStudent == isStudent &&
      other.archivedAt == archivedAt;

  @override
  int get hashCode => Object.hash(
    id,
    firstName,
    lastName,
    jobFunction,
    contractHours,
    homeLocationId,
    isStudent,
    archivedAt,
  );

  @override
  String toString() => 'Person($id, $fullName)';
}
