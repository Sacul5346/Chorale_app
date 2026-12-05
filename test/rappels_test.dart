import 'package:flutter_test/flutter_test.dart';

import 'package:chorale_app/rappels.dart';
import 'package:chorale_app/repetition_model.dart';

Repetition rep(String id, DateTime date, {String statut = 'actif'}) =>
    Repetition(
      id: id,
      titre: 'Répétition $id',
      date: date,
      heure: '18h00',
      lieu: 'Église',
      chefId: 'chef',
      statut: statut,
      chansons: '',
      raison: '',
      causeAnnulation: statut == 'annulé' ? 'Pluie' : '',
    );

void main() {
  test('identifiants stables et distincts', () {
    expect(idRappel('abc'), idRappel('abc'));
    expect(idRappel('abc'), isNot(idRappel('abd')));
    expect(idAnnulation('abc'), isNot(idRappel('abc')));
    expect(idAnnulation('abc'), lessThan(1 << 31));
  });

  group('rappelsAProgrammer', () {
    // Samedi 26/09/2026 à 10h, heure de Madagascar (07h UTC).
    final maintenant = DateTime.utc(2026, 9, 26, 7);

    test('la veille à 18h, heure de Madagascar', () {
      final rappels = rappelsAProgrammer([
        rep('a', DateTime(2026, 10, 1)),
      ], maintenant);
      expect(rappels, hasLength(2)); // la veille + le jour même
      final r = rappels.first;
      expect(r.quand.toUtc(), DateTime.utc(2026, 9, 30, 15)); // 18h EAT
      expect(r.corps, contains('demain à 18h00 — Église'));
    });

    test('ignore les annulées et les rappels déjà passés', () {
      final rappels = rappelsAProgrammer([
        rep('annulee', DateTime(2026, 10, 3), statut: 'annulé'),
        rep('aujourdhui', DateTime(2026, 9, 26)), // veille passée, jour J 16h
        rep('demain', DateTime(2026, 9, 27)), // ce soir + demain 16h
      ], maintenant);
      expect(rappels.map((r) => r.id), [
        idJourJ('aujourdhui'),
        idRappel('demain'),
        idJourJ('demain'),
      ]);
    });

    test('pas répondu : la question, avec la répétition dans le payload', () {
      final r = rappelsAProgrammer([
        rep('a', DateTime(2026, 10, 1)),
      ], maintenant);
      expect(r.map((x) => x.type), ['question', 'question']);
      expect(r.first.titre, contains('Serez-vous là demain'));
      expect(r.first.payload, 'question|a');
      expect(repetitionDuPayload(r.first.payload), 'a');
      expect(typeDuPayload(r.first.payload), 'question');
    });

    test('il vient : « À demain » puis « C’est aujourd’hui » 2 h avant', () {
      final r = rappelsAProgrammer(
        [rep('a', DateTime(2026, 10, 1))],
        maintenant,
        reponses: {'a': 'present'},
      );
      expect(r.map((x) => x.type), ['rappel', 'rappel']);
      expect(r.first.titre, startsWith('À demain'));
      expect(r.last.id, idJourJ('a'));
      expect(r.last.quand.toUtc(), DateTime.utc(2026, 10, 1, 13)); // 16h EAT
    });

    test('absent : aucun rappel', () {
      expect(
        rappelsAProgrammer(
          [rep('a', DateTime(2026, 10, 1))],
          maintenant,
          reponses: {'a': 'absent'},
        ),
        isEmpty,
      );
    });

    test('heure illisible : rappel du jour même à 8h', () {
      final r = rappelsAProgrammer([
        Repetition(
          id: 'x',
          titre: 'Concert de Noël',
          date: DateTime(2026, 10, 1),
          heure: 'après le culte',
          lieu: '',
          chefId: 'chef',
          statut: 'actif',
        ),
      ], maintenant);
      expect(r.last.quand.toUtc(), DateTime.utc(2026, 10, 1, 5)); // 8h EAT
      expect(r.first.corps, startsWith('Concert de Noël :'));
    });
  });

  test('lireHeure : formats courants, null si illisible', () {
    expect(lireHeure('18h00'), (h: 18, m: 0));
    expect(lireHeure('15 h 30'), (h: 15, m: 30));
    expect(lireHeure('8:45'), (h: 8, m: 45));
    expect(lireHeure('14h'), (h: 14, m: 0));
    expect(lireHeure('le soir'), isNull);
    expect(lireHeure('25h00'), isNull);
  });

  test('nouvelles répétitions : à venir, actives, inconnues, triées', () {
    final maintenant = DateTime(2026, 9, 26, 10);
    final reps = [
      rep('loin', DateTime(2026, 10, 9)),
      rep('connue', DateTime(2026, 10, 1)),
      rep('annulee', DateTime(2026, 10, 2), statut: 'annulé'),
      rep('passee', DateTime(2026, 9, 20)),
      rep('proche', DateTime(2026, 10, 3)),
    ];
    expect(nouvellesASignaler(reps, {'connue'}, maintenant).map((r) => r.id), [
      'proche',
      'loin',
    ]);
  });

  test('reponsesDepuis : intention récente ou ancien statut, vide ignoré', () {
    expect(
      reponsesDepuis([
        {'repetitionId': 'a', 'intention': 'present'},
        {'repetitionId': 'b', 'statut': 'absent'},
        {'repetitionId': 'c', 'statut': 'present_heure'},
        {'intention': 'present'},
      ]),
      {'a': 'present', 'b': 'absent'},
    );
  });

  test('annulations à signaler : à venir et pas encore signalées', () {
    final maintenant = DateTime(2026, 9, 26, 10);
    final reps = [
      rep('passee', DateTime(2026, 9, 20), statut: 'annulé'),
      rep('deja', DateTime(2026, 10, 1), statut: 'annulé'),
      rep('nouvelle', DateTime(2026, 10, 2), statut: 'annulé'),
      rep('active', DateTime(2026, 10, 3)),
    ];
    expect(annulationsASignaler(reps, {'deja'}, maintenant).map((r) => r.id), [
      'nouvelle',
    ]);
  });

  test('heure du rappel réglable', () {
    final r = rappelsAProgrammer(
      [rep('a', DateTime(2026, 10, 1))],
      DateTime.utc(2026, 9, 26, 7),
      heure: 7,
    ).first;
    expect(r.quand.toUtc(), DateTime.utc(2026, 9, 30, 4)); // 7h EAT
  });
}
