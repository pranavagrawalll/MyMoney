enum GstTaxpayerType { unknown, regular, composition, other }

enum GstConstitutionType {
  individual,
  company,
  huf,
  partnership,
  aop,
  trust,
  boi,
  localAuthority,
  artificialJuridical,
  government,
  other,
}

enum GstinValidationIssue {
  length,
  format,
  stateCode,
  pan,
  entityCode,
  registrationMarker,
  checkDigit,
}

class GstinValidationResult {
  final String normalizedGstin;
  final String? stateName;
  final GstinValidationIssue? issue;

  const GstinValidationResult({
    required this.normalizedGstin,
    this.stateName,
    this.issue,
  });

  bool get isValid => issue == null;

  String? get stateCode =>
      normalizedGstin.length >= 2 ? normalizedGstin.substring(0, 2) : null;

  String? get pan =>
      normalizedGstin.length >= 12 ? normalizedGstin.substring(2, 12) : null;

  String? get constitutionCode =>
      normalizedGstin.length >= 6 ? normalizedGstin[5] : null;

  GstConstitutionType? get constitutionType {
    final code = constitutionCode;
    if (code == null) return null;
    return GstinValidator.constitutionFromPanChar(code);
  }

  String? get entityRegistrationCode =>
      normalizedGstin.length >= 13 ? normalizedGstin[12] : null;

  int? get entityRegistrationNumber {
    final code = entityRegistrationCode;
    if (code == null) return null;
    const alphabet = '123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ';
    final idx = alphabet.indexOf(code);
    return idx >= 0 ? idx + 1 : null;
  }

  String? get checkDigit =>
      normalizedGstin.length == 15 ? normalizedGstin[14] : null;
}

class GstinValidator {
  static const Map<String, String> stateCodes = {
    '01': 'Jammu and Kashmir',
    '02': 'Himachal Pradesh',
    '03': 'Punjab',
    '04': 'Chandigarh',
    '05': 'Uttarakhand',
    '06': 'Haryana',
    '07': 'Delhi',
    '08': 'Rajasthan',
    '09': 'Uttar Pradesh',
    '10': 'Bihar',
    '11': 'Sikkim',
    '12': 'Arunachal Pradesh',
    '13': 'Nagaland',
    '14': 'Manipur',
    '15': 'Mizoram',
    '16': 'Tripura',
    '17': 'Meghalaya',
    '18': 'Assam',
    '19': 'West Bengal',
    '20': 'Jharkhand',
    '21': 'Odisha',
    '22': 'Chhattisgarh',
    '23': 'Madhya Pradesh',
    '24': 'Gujarat',
    '25': 'Daman and Diu (legacy)',
    '26': 'Dadra and Nagar Haveli and Daman and Diu',
    '27': 'Maharashtra',
    '28': 'Andhra Pradesh (legacy)',
    '29': 'Karnataka',
    '30': 'Goa',
    '31': 'Lakshadweep',
    '32': 'Kerala',
    '33': 'Tamil Nadu',
    '34': 'Puducherry',
    '35': 'Andaman and Nicobar Islands',
    '36': 'Telangana',
    '37': 'Andhra Pradesh',
    '38': 'Ladakh',
    '97': 'Other Territory',
  };

  static final RegExp _completeFormat = RegExp(
    r'^\d{2}[A-Z]{5}\d{4}[A-Z][1-9A-Z]Z[0-9A-Z]$',
  );
  static final RegExp _panFormat = RegExp(r'^[A-Z]{5}\d{4}[A-Z]$');

  static GstinValidationResult validate(String value) {
    final gstin = value.trim().toUpperCase();
    if (gstin.length != 15) {
      return GstinValidationResult(
        normalizedGstin: gstin,
        issue: GstinValidationIssue.length,
      );
    }
    if (!_completeFormat.hasMatch(gstin)) {
      return GstinValidationResult(
        normalizedGstin: gstin,
        issue: GstinValidationIssue.format,
      );
    }

    final stateCode = gstin.substring(0, 2);
    final stateName = stateCodes[stateCode];
    if (stateName == null) {
      return GstinValidationResult(
        normalizedGstin: gstin,
        issue: GstinValidationIssue.stateCode,
      );
    }
    if (!_panFormat.hasMatch(gstin.substring(2, 12))) {
      return GstinValidationResult(
        normalizedGstin: gstin,
        stateName: stateName,
        issue: GstinValidationIssue.pan,
      );
    }
    if (!RegExp(r'^[1-9A-Z]$').hasMatch(gstin.substring(12, 13))) {
      return GstinValidationResult(
        normalizedGstin: gstin,
        stateName: stateName,
        issue: GstinValidationIssue.entityCode,
      );
    }
    if (gstin[13] != 'Z') {
      return GstinValidationResult(
        normalizedGstin: gstin,
        stateName: stateName,
        issue: GstinValidationIssue.registrationMarker,
      );
    }
    if (gstin[14] != expectedCheckDigit(gstin.substring(0, 14))) {
      return GstinValidationResult(
        normalizedGstin: gstin,
        stateName: stateName,
        issue: GstinValidationIssue.checkDigit,
      );
    }
    return GstinValidationResult(normalizedGstin: gstin, stateName: stateName);
  }

  static GstConstitutionType constitutionFromPanChar(String code) {
    return switch (code.toUpperCase()) {
      'P' => GstConstitutionType.individual,
      'C' => GstConstitutionType.company,
      'H' => GstConstitutionType.huf,
      'F' => GstConstitutionType.partnership,
      'A' => GstConstitutionType.aop,
      'T' => GstConstitutionType.trust,
      'B' => GstConstitutionType.boi,
      'L' => GstConstitutionType.localAuthority,
      'J' => GstConstitutionType.artificialJuridical,
      'G' => GstConstitutionType.government,
      _ => GstConstitutionType.other,
    };
  }

  static String expectedCheckDigit(String firstFourteenCharacters) {
    const alphabet = '0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ';
    var factor = 1;
    var sum = 0;
    for (final character in firstFourteenCharacters.toUpperCase().split('')) {
      final code = alphabet.indexOf(character);
      if (code < 0) return '';
      final product = code * factor;
      sum += product ~/ alphabet.length + product % alphabet.length;
      factor = factor == 1 ? 2 : 1;
    }
    final checkValue =
        (alphabet.length - (sum % alphabet.length)) % alphabet.length;
    return alphabet[checkValue];
  }
}
