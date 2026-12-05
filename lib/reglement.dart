import 'package:cloud_firestore/cloud_firestore.dart';

import 'reglement_texte.dart';

/// Règlement intérieur de la chorale (Fitsipika), à lire et accepter.
///
/// Le texte d'origine est intégré à l'app ([reglementParDefaut]) : il
/// s'affiche même hors connexion et sans rien dans la base. Le chef peut le
/// modifier : la version publiée est rangée dans `parametres/reglement`.
///
/// Lecture obligatoire : chaque membre enregistre dans `reglement_lu/{uid}`
/// la version qu'il a acceptée. Tant qu'elle est plus ancienne que la
/// version en cours, l'app lui présente le règlement avant tout le reste.
/// Le chef peut publier une simple correction (fautes de frappe) sans
/// redemander la lecture : la version ne change pas.

class SectionReglement {
  final String titre;
  final String texte;
  const SectionReglement(this.titre, this.texte);

  Map<String, String> versMap() => {'titre': titre, 'texte': texte};
}

class Reglement {
  /// Augmente à chaque modification qui demande une nouvelle lecture.
  final int version;
  final String sousTitre;
  final List<SectionReglement> sections;

  /// Date de la dernière publication par le chef (null : texte d'origine).
  final DateTime? majLe;

  const Reglement({
    required this.version,
    required this.sousTitre,
    required this.sections,
    this.majLe,
  });

  /// Depuis `parametres/reglement` ; le texte d'origine si le document est
  /// absent ou abîmé.
  factory Reglement.depuis(Map<String, dynamic>? data) {
    if (data == null) return reglementParDefaut;
    final brutes = data['sections'];
    final sections = <SectionReglement>[
      if (brutes is List)
        for (final s in brutes)
          if (s is Map && s['titre'] is String && s['texte'] is String)
            SectionReglement(s['titre'] as String, s['texte'] as String),
    ];
    if (sections.isEmpty) return reglementParDefaut;
    final version = data['version'];
    final sousTitre = data['sousTitre'];
    final majLe = data['majLe'];
    return Reglement(
      version: version is int && version > 0 ? version : 1,
      sousTitre: sousTitre is String ? sousTitre : reglementParDefaut.sousTitre,
      sections: sections,
      majLe: majLe is Timestamp ? majLe.toDate() : null,
    );
  }
}

/// Faut-il présenter le règlement avant d'entrer ? Le chef (qui le publie)
/// n'est jamais bloqué ; les autres le sont tant qu'ils n'ont pas accepté
/// la version en cours.
bool doitLireReglement({
  required String role,
  required int versionEnCours,
  required int? versionLue,
}) => role != 'chef' && (versionLue ?? 0) < versionEnCours;

// ---------------------------------------------------------------------------
// Mise en forme du texte
// ---------------------------------------------------------------------------
//
// Le texte d'une section est écrit ligne par ligne, avec quelques repères
// simples (rappelés au chef dans l'éditeur) :
//   ## Titre          grand titre (I-, II-…)
//   ### Sous-titre    petit titre (1-, 2-…)
//   - texte           puce
//   1- texte          ligne numérotée (aussi « 1. » ou « 1) »)
//   ! texte           ligne importante : sanction (sazy), avertissement
//   texte             paragraphe

enum TypeLigne { titre, sousTitre, puce, numero, important, paragraphe }

class LigneReglement {
  final TypeLigne type;
  final String texte;

  /// Numéro affiché pour une ligne [TypeLigne.numero].
  final String? numero;

  const LigneReglement(this.type, this.texte, [this.numero]);

  @override
  bool operator ==(Object other) =>
      other is LigneReglement &&
      other.type == type &&
      other.texte == texte &&
      other.numero == numero;

  @override
  int get hashCode => Object.hash(type, texte, numero);

  @override
  String toString() => 'LigneReglement($type, $numero, $texte)';
}

final _numero = RegExp(r'^(\d+)\s*[-.)]\s+(.*)$');

List<LigneReglement> analyserTexte(String texte) {
  final lignes = <LigneReglement>[];
  for (final brute in texte.split('\n')) {
    final l = brute.trim();
    if (l.isEmpty) continue;
    if (l.startsWith('###')) {
      lignes.add(LigneReglement(TypeLigne.sousTitre, l.substring(3).trim()));
    } else if (l.startsWith('##')) {
      lignes.add(LigneReglement(TypeLigne.titre, l.substring(2).trim()));
    } else if (l.startsWith('!')) {
      lignes.add(LigneReglement(TypeLigne.important, l.substring(1).trim()));
    } else if (l.startsWith('- ') || l.startsWith('• ')) {
      lignes.add(LigneReglement(TypeLigne.puce, l.substring(2).trim()));
    } else if (_numero.firstMatch(l) case final m?) {
      lignes.add(LigneReglement(TypeLigne.numero, m.group(2)!, m.group(1)));
    } else {
      lignes.add(LigneReglement(TypeLigne.paragraphe, l));
    }
  }
  return lignes;
}

// ---------------------------------------------------------------------------
// Base de données
// ---------------------------------------------------------------------------

DocumentReference<Map<String, dynamic>> get _docReglement =>
    FirebaseFirestore.instance.collection('parametres').doc('reglement');

DocumentReference<Map<String, dynamic>> _docLu(String uid) =>
    FirebaseFirestore.instance.collection('reglement_lu').doc(uid);

/// Le règlement en cours. null tant qu'on ne sait pas (pas encore de
/// réponse du serveur ni de copie sur le téléphone) : on ne bloque alors
/// personne.
Stream<Reglement?> ecouterReglement() => _docReglement.snapshots().map((s) {
  if (!s.exists && s.metadata.isFromCache) return null;
  return Reglement.depuis(s.data());
});

/// Version acceptée par un membre : 0 s'il n'a jamais accepté, null tant
/// qu'on ne sait pas (même prudence que [ecouterReglement]).
Stream<int?> ecouterVersionLue(String uid) => _docLu(uid).snapshots().map((s) {
  if (!s.exists) return s.metadata.isFromCache ? null : 0;
  final v = s.data()?['version'];
  return v is int ? v : 0;
});

Future<void> accepterReglement(String uid, int version) =>
    _docLu(uid).set({'version': version, 'le': FieldValue.serverTimestamp()});

/// Publie le règlement modifié par le chef. Avec [nouvelleLecture], la
/// version augmente et tout le monde doit relire et accepter.
Future<void> publierReglement({
  required String sousTitre,
  required List<SectionReglement> sections,
  required bool nouvelleLecture,
}) {
  return FirebaseFirestore.instance.runTransaction((tx) async {
    final actuel = Reglement.depuis((await tx.get(_docReglement)).data());
    tx.set(_docReglement, {
      'version': nouvelleLecture ? actuel.version + 1 : actuel.version,
      'sousTitre': sousTitre,
      'sections': [for (final s in sections) s.versMap()],
      'majLe': FieldValue.serverTimestamp(),
    });
  });
}

/// Pour « Qui a lu ? » : uid → version acceptée.
Future<Map<String, int>> lireVersionsLues() async {
  final snap = await FirebaseFirestore.instance
      .collection('reglement_lu')
      .get();
  return {
    for (final d in snap.docs)
      if (d.data()['version'] case final int v) d.id: v,
  };
}
