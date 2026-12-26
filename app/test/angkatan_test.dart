import 'package:flutter_test/flutter_test.dart';

import 'package:wts/features/profile/domain/angkatan.dart';

void main() {
  test('angkatanChoices: 4 tahun terakhir, urut naik', () {
    expect(angkatanChoices(count: 4, now: DateTime(2026, 12, 20)), [
      2023,
      2024,
      2025,
      2026,
    ]);
  });

  test('angkatanChoices: tidak turun di bawah 2010', () {
    final r = angkatanChoices(count: 50, now: DateTime(2026, 1, 1));
    expect(r.first, 2010);
    expect(r.last, 2026);
  });
}
