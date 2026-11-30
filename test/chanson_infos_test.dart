import 'package:flutter_test/flutter_test.dart';

import 'package:chorale_app/chanson_infos_dialog.dart';

void main() {
  const regions = ['Sud', 'Merina', 'Sud-Est'];

  test('régions des paramètres proposées telles quelles', () {
    expect(regionsProposees(regions, 'Sud'), regions);
    expect(regionsProposees(regions, ''), regions);
  });

  test('région qui n’existe plus : gardée en fin de liste pour la changer', () {
    expect(regionsProposees(regions, 'Nord'), [...regions, 'Nord']);
  });
}
