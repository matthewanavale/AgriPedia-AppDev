import 'package:agripedia/CropDate.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('AC14: a real date with a year of four digits is readable', () {
    expect(readCropDate('05/03/2024'), DateTime(2024, 5, 3));
    expect(readCropDate('5/3/2024'), DateTime(2024, 5, 3));
    expect(readCropDate('02/29/2024'), DateTime(2024, 2, 29));
    expect(readCropDate('01/01/2000'), DateTime(2000));
  });

  test('AC14: other dates are not readable', () {
    // A readable date first, so that this test fails if nothing is readable.
    expect(readCropDate('12/31/2025'), DateTime(2025, 12, 31));
    for (final stored in [
      '',
      'last week',
      '5/3/24',
      '02/30/2025',
      '02/29/2025',
      '13/01/2025',
      '00/10/2025',
      '12/31/1999',
      '2025-05-03',
      '05/03',
      '05/03/2024/1',
    ]) {
      expect(readCropDate(stored), isNull, reason: '"$stored"');
    }
  });

  test('AC8: the app writes a date as MM/DD/YYYY', () {
    expect(writeCropDate(DateTime(2024, 5, 3)), '05/03/2024');
    expect(writeCropDate(DateTime(2025, 12, 31)), '12/31/2025');
  });
}
