/// Calculates a calendar age, returning null when the date is missing or in
/// the future. A leap-day birthday falls on March 1 in non-leap years.
int? calculateAge(DateTime? dateOfBirth, {DateTime? asOf}) {
  if (dateOfBirth == null) return null;

  final today = asOf ?? DateTime.now();
  final birthDate = DateTime(
    dateOfBirth.year,
    dateOfBirth.month,
    dateOfBirth.day,
  );
  final currentDate = DateTime(today.year, today.month, today.day);
  if (birthDate.isAfter(currentDate)) return null;

  final birthdayThisYear = DateTime(
    today.year,
    dateOfBirth.month,
    dateOfBirth.day,
  );
  final years = today.year - dateOfBirth.year;
  return currentDate.isBefore(birthdayThisYear) ? years - 1 : years;
}
