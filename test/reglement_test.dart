import 'package:chorale_app/reglement.dart';
import 'package:chorale_app/reglement_texte.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('analyserTexte : chaque repère donne son type de ligne', () {
    expect(
      analyserTexte('''
## I- Titre
### 1- Sous-titre

- une puce
• autre puce
3- numéro trois
12. douze
! Sazy : sanction
Un paragraphe.
'''),
      const [
        LigneReglement(TypeLigne.titre, 'I- Titre'),
        LigneReglement(TypeLigne.sousTitre, '1- Sous-titre'),
        LigneReglement(TypeLigne.puce, 'une puce'),
        LigneReglement(TypeLigne.puce, 'autre puce'),
        LigneReglement(TypeLigne.numero, 'numéro trois', '3'),
        LigneReglement(TypeLigne.numero, 'douze', '12'),
        LigneReglement(TypeLigne.important, 'Sazy : sanction'),
        LigneReglement(TypeLigne.paragraphe, 'Un paragraphe.'),
      ],
    );
  });

  test(
    'analyserTexte : « in-2 » ou « 10 minitra » ne sont pas des numéros',
    () {
      expect(
        analyserTexte('10 minitra no farany').single.type,
        TypeLigne.paragraphe,
      );
      expect(analyserTexte('in-2 mifanesy').single.type, TypeLigne.paragraphe);
    },
  );

  test(
    'doitLireReglement : le chef jamais, les autres tant que pas à jour',
    () {
      expect(
        doitLireReglement(role: 'chef', versionEnCours: 3, versionLue: 0),
        isFalse,
      );
      for (final role in ['membre', 'lyrics_manager']) {
        expect(
          doitLireReglement(role: role, versionEnCours: 1, versionLue: 0),
          isTrue,
        );
        expect(
          doitLireReglement(role: role, versionEnCours: 2, versionLue: 1),
          isTrue,
        );
        expect(
          doitLireReglement(role: role, versionEnCours: 2, versionLue: 2),
          isFalse,
        );
      }
    },
  );

  test('Reglement.depuis : texte d’origine si absent ou abîmé', () {
    expect(identical(Reglement.depuis(null), reglementParDefaut), isTrue);
    expect(
      identical(
        Reglement.depuis({'sections': 'n’importe quoi'}),
        reglementParDefaut,
      ),
      isTrue,
    );
    final r = Reglement.depuis({
      'version': 4,
      'sousTitre': 'Taom-baovao 2027',
      'sections': [
        {'titre': 'A', 'texte': '- x'},
        {'titre': 42},
      ],
    });
    expect(r.version, 4);
    expect(r.sousTitre, 'Taom-baovao 2027');
    expect(r.sections.map((s) => s.titre), ['A']);
  });

  test('texte d’origine : 6 sections, aucune vide, des sanctions', () {
    expect(reglementParDefaut.sections, hasLength(6));
    for (final s in reglementParDefaut.sections) {
      expect(analyserTexte(s.texte), isNotEmpty, reason: s.titre);
    }
    final importants = reglementParDefaut.sections
        .expand((s) => analyserTexte(s.texte))
        .where((l) => l.type == TypeLigne.important);
    expect(importants.length, greaterThan(10));
  });
}
