import 'package:flutter_test/flutter_test.dart';
import 'package:mymoney/features/gst/gstin_validator.dart';

void main() {
  test('validates GSTIN structure, state code and check digit', () {
    const gstin = '27AAPFU0939F1ZV';
    final result = GstinValidator.validate('  ${gstin.toLowerCase()}  ');

    expect(result.isValid, isTrue);
    expect(result.normalizedGstin, gstin);
    expect(result.stateName, 'Maharashtra');
    expect(GstinValidator.expectedCheckDigit(gstin.substring(0, 14)), 'V');
  });

  test('rejects invalid length, unrecognized state and changed check digit', () {
    expect(GstinValidator.validate('123').issue, GstinValidationIssue.length);

    const invalidStatePrefix = '99AAPFU0939F1Z';
    final invalidState = GstinValidator.validate(
      '$invalidStatePrefix${GstinValidator.expectedCheckDigit(invalidStatePrefix)}',
    );
    expect(invalidState.issue, GstinValidationIssue.stateCode);

    expect(
      GstinValidator.validate('27AAPFU0939F1Z0').issue,
      GstinValidationIssue.checkDigit,
    );
  });
}
