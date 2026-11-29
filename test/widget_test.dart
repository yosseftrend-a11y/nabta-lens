import 'package:flutter_test/flutter_test.dart';
import 'package:nabta/ui/plants_screen.dart';

void main() {
  test('البحث مش بيفرق بين أشكال الألف والتاء المربوطة', () {
    expect(normalizeArabic('الكُسبرة'), normalizeArabic('الكسبره'));
    expect(normalizeArabic('إكليل'), 'اكليل');
  });
}
