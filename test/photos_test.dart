import 'package:chorale_app/badge.dart';
import 'package:chorale_app/photos.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('decoderPhoto : base64 valide décodé, sinon null', () {
    expect(decoderPhoto('AAEC'), [0, 1, 2]);
    expect(decoderPhoto('%%pas du base64%%'), isNull);
    expect(decoderPhoto(''), isNull);
    expect(decoderPhoto(null), isNull);
    expect(decoderPhoto(42), isNull);
  });

  test(
    'completerPhotos : un badge qui a déjà sa photo est gardé tel quel',
    () async {
      final b = BadgeMembre.depuisFiche('u', {
        'Nom': 'A B',
        champPhotoAncien: 'AAEC',
      });
      final r = await completerPhotos([b]);
      expect(identical(r.single, b), isTrue);
    },
  );

  test('avecPhoto : garde tout le reste du badge', () {
    final b = BadgeMembre.depuisFiche('u', {'Nom': 'RAKOTO Jean'});
    final c = b.avecPhoto(decoderPhoto('AAEC'));
    expect(c.photo, [0, 1, 2]);
    expect(
      (c.uid, c.nom, c.libelle, c.couleur),
      (b.uid, b.nom, b.libelle, b.couleur),
    );
  });
}
