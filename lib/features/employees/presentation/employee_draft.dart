import 'package:meta/meta.dart';
import 'package:shift_planner/features/employees/domain/entities/person.dart';
import 'package:shift_planner/features/locations/domain/entities/location.dart';

/// The employee dialog's form while it is filled in: what was typed, kept
/// as typed (the contract hours too), and what is wrong with it.
///
/// Pure Dart, so every rule of the form is a plain unit test.
@immutable
final class EmployeeDraft {
  const new({
    required this.homeLocationId,
    this.personId,
    this.firstName = '',
    this.lastName = '',
    this.jobFunction,
    this.contractHoursText = '',
    this.isStudent = false,
    this.isLead = false,
    this.archivedAt,
  });

  /// The form for [person], to edit them; [isLead] when they lead their
  /// home shop now.
  new of(Person person, {required this.isLead})
    : personId = person.id,
      firstName = person.firstName,
      lastName = person.lastName,
      jobFunction = person.jobFunction,
      contractHoursText = _hoursText(person.contractHours),
      isStudent = person.isStudent,
      homeLocationId = person.homeLocationId,
      archivedAt = person.archivedAt;

  static const minContractHours = 1.0;
  static const maxContractHours = 40.0;

  /// The id of the person being edited; `null` for a new one.
  final String? personId;

  final String firstName;
  final String lastName;

  /// `null` until chosen: a new employee is no baker or seller by default.
  final JobFunction? jobFunction;

  /// The contract hours as typed, e.g. "24" or "24,5".
  final String contractHoursText;
  final bool isStudent;
  final String homeLocationId;

  /// Whether they are to lead their home location.
  final bool isLead;

  /// When the person being edited was archived: kept as it is, editing
  /// does not archive or restore anyone.
  final DateTime? archivedAt;

  bool get isNew => personId == null;

  /// The contract hours as a number: a comma or a dot for the decimals,
  /// since both get typed in Belgium. `null` when it isn't a number.
  double? get contractHours =>
      double.tryParse(contractHoursText.trim().replaceAll(',', '.'));

  String? get firstNameError =>
      firstName.trim().isEmpty ? 'Enter a first name.' : null;

  String? get lastNameError =>
      lastName.trim().isEmpty ? 'Enter a last name.' : null;

  String? get jobError => jobFunction == null ? 'Choose baker or sales.' : null;

  String? get contractHoursError {
    final hours = contractHours;
    if (hours == null) return 'Enter the contract hours.';
    if (hours < minContractHours || hours > maxContractHours) {
      return 'Contract hours are between ${_hoursText(minContractHours)} '
          'and ${_hoursText(maxContractHours)}.';
    }
    return null;
  }

  /// Whether everything required is there and right.
  bool get canSave =>
      firstNameError == null &&
      lastNameError == null &&
      jobError == null &&
      contractHoursError == null;

  /// The person as filled in, or `null` while the form can't be saved. A
  /// new one gets a draft id, replaced by a real one when saved.
  Person? toPerson() {
    final jobFunction = this.jobFunction;
    final contractHours = this.contractHours;
    if (!canSave || jobFunction == null || contractHours == null) return null;

    return Person(
      id: personId ?? draftId,
      firstName: firstName.trim(),
      lastName: lastName.trim(),
      jobFunction: jobFunction,
      contractHours: contractHours,
      homeLocationId: homeLocationId,
      isStudent: isStudent,
      archivedAt: archivedAt,
    );
  }

  /// The id a new employee has until they are saved.
  static const draftId = 'draft';

  /// Whether they can lead their home: any location, shop or bakehouse,
  /// but not as a student, who is only there at weekends.
  bool canLead(Map<String, Location> locations) =>
      !isStudent && locations.containsKey(homeLocationId);

  /// This form with [isStudent] ticked or not. A student can't lead, so
  /// ticking it unticks the lead.
  EmployeeDraft asStudent({required bool isStudent}) =>
      copyWith(isStudent: isStudent, isLead: isStudent ? false : null);

  /// This form with its home moved to [locationId]. Where they can't lead,
  /// the lead is unticked.
  EmployeeDraft movedTo(String locationId, Map<String, Location> locations) {
    final moved = copyWith(homeLocationId: locationId);
    return moved.canLead(locations) ? moved : moved.copyWith(isLead: false);
  }

  /// What saving does to other people's roles, for the form to say before
  /// it happens: "Tom is lead of Gent now. Saving makes Sofie the lead
  /// instead.", or "Gent will have no lead." when the lead steps down or
  /// moves to another home. Empty when no one else is affected.
  List<String> leadNotices(
    Map<String, Location> locations,
    Map<String, Person> people,
  ) {
    // The location they will lead after saving, if any.
    final ledHome = isLead && canLead(locations)
        ? locations[homeLocationId]
        : null;
    final currentHomeLeadId = ledHome?.personInChargeId;

    return [
      // The locations they lead now and won't after saving.
      for (final location in locations.values)
        if (personId != null &&
            location.personInChargeId == personId &&
            location.id != ledHome?.id)
          '${location.name} will have no lead.',
      // Someone else leads their home now.
      if (ledHome != null &&
          currentHomeLeadId != null &&
          currentHomeLeadId != personId)
        _takeoverNotice(people[currentHomeLeadId], ledHome),
    ];
  }

  String _takeoverNotice(Person? currentLead, Location shop) =>
      '${currentLead?.firstName ?? 'Someone'} is lead of '
      '${shop.name} now. Saving makes ${_firstNameOrThisPerson()} '
      'the lead instead.';

  String _firstNameOrThisPerson() =>
      firstName.trim().isEmpty ? 'this person' : firstName.trim();

  EmployeeDraft copyWith({
    String? firstName,
    String? lastName,
    JobFunction? jobFunction,
    String? contractHoursText,
    bool? isStudent,
    String? homeLocationId,
    bool? isLead,
  }) => EmployeeDraft(
    personId: personId,
    firstName: firstName ?? this.firstName,
    lastName: lastName ?? this.lastName,
    jobFunction: jobFunction ?? this.jobFunction,
    contractHoursText: contractHoursText ?? this.contractHoursText,
    isStudent: isStudent ?? this.isStudent,
    homeLocationId: homeLocationId ?? this.homeLocationId,
    isLead: isLead ?? this.isLead,
    archivedAt: archivedAt,
  );

  @override
  bool operator ==(Object other) =>
      other is EmployeeDraft &&
      other.personId == personId &&
      other.firstName == firstName &&
      other.lastName == lastName &&
      other.jobFunction == jobFunction &&
      other.contractHoursText == contractHoursText &&
      other.isStudent == isStudent &&
      other.homeLocationId == homeLocationId &&
      other.isLead == isLead &&
      other.archivedAt == archivedAt;

  @override
  int get hashCode => Object.hash(
    personId,
    firstName,
    lastName,
    jobFunction,
    contractHoursText,
    isStudent,
    homeLocationId,
    isLead,
    archivedAt,
  );
}

/// "24" for whole hours, otherwise the hours exactly as stored, e.g.
/// "24.25". Not hoursLabel, which rounds to one decimal for reading: in a
/// field to edit, rounding would quietly change the contract.
String _hoursText(double hours) =>
    hours == hours.roundToDouble() ? '${hours.round()}' : '$hours';
