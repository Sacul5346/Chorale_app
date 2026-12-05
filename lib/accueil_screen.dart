import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import 'activite.dart' show nomsMois;
import 'anniversaires.dart';
import 'badge.dart' show decouperNom;
import 'logo.dart';
import 'reglement.dart';
import 'reglement_screen.dart';
import 'reglement_texte.dart';
import 'repetition_model.dart';
import 'theme.dart';
import 'versets.dart';

/// Page d'accueil, premier onglet pour tout le monde : bienvenue, verset du
/// jour, anniversaires, prochaine répétition et règlement (Fitsipika).
class AccueilScreen extends StatefulWidget {
  /// Ouvre l'onglet des répétitions.
  final VoidCallback onVoirRepetitions;

  /// Chef : peut modifier le règlement.
  final bool peutModifierReglement;

  /// Chef et suppléant : voient qui a accepté le règlement.
  final bool peutSuivreReglement;

  const AccueilScreen({
    super.key,
    required this.onVoirRepetitions,
    this.peutModifierReglement = false,
    this.peutSuivreReglement = false,
  });

  @override
  State<AccueilScreen> createState() => _AccueilScreenState();
}

class _AccueilScreenState extends State<AccueilScreen> {
  final _uid = FirebaseAuth.instance.currentUser!.uid;

  // Créés une seule fois. La fiche est déjà suivie par main.dart : Firestore
  // partage l'écoute, rien de plus n'est téléchargé.
  late final _fiche = FirebaseFirestore.instance
      .collection('users')
      .doc(_uid)
      .snapshots();
  late final _prochaines = FirebaseFirestore.instance
      .collection('repetitions')
      .where(
        'date',
        isGreaterThanOrEqualTo: Timestamp.fromDate(
          dateSansHeure(DateTime.now()),
        ),
      )
      .orderBy('date')
      .limit(5)
      .snapshots();
  final _reglement = ecouterReglement();
  late final _versionLue = ecouterVersionLue(_uid);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Accueil')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        children: [
          StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
            stream: _fiche,
            builder: (context, snap) =>
                _Bienvenue(nomComplet: snap.data?.data()?['Nom']),
          ),
          const SizedBox(height: 16),
          const BandeauAnniversaires(),
          CarteVerset(verset: versetDuJour(DateTime.now())),
          const SizedBox(height: 16),
          StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: _prochaines,
            builder: (context, snap) {
              final rep = snap.data?.docs
                  .map(Repetition.fromFirestore)
                  .where((r) => r.statut != 'annulé')
                  .firstOrNull;
              return _CarteProchaine(
                rep: rep,
                chargement: !snap.hasData && !snap.hasError,
                onTap: widget.onVoirRepetitions,
              );
            },
          ),
          const SizedBox(height: 16),
          StreamBuilder<Reglement?>(
            stream: _reglement,
            builder: (context, r) => StreamBuilder<int?>(
              stream: _versionLue,
              builder: (context, v) {
                final reglement = r.data ?? reglementParDefaut;
                final lu = (v.data ?? 0) >= reglement.version;
                return _CarteReglement(
                  lu: lu,
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => ReglementScreen(
                        reglementInitial: r.data,
                        peutModifier: widget.peutModifierReglement,
                        peutSuivre: widget.peutSuivreReglement,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _Bienvenue extends StatelessWidget {
  final Object? nomComplet;
  const _Bienvenue({required this.nomComplet});

  String get _prenom {
    final n = nomComplet;
    if (n is! String || n.trim().isEmpty) return '';
    final d = decouperNom(n);
    // Usage malgache : le premier prénom (sinon le nom seul).
    return d.prenoms.isNotEmpty ? d.prenoms.split(' ').first : d.nom;
  }

  @override
  Widget build(BuildContext context) {
    final prenom = _prenom;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [CouleursChorale.aubergine, CouleursChorale.aubergineFonce],
        ),
      ),
      child: Row(
        children: [
          const LogoKtkfa(taille: 64),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  prenom.isEmpty ? 'Tongasoa !' : 'Tongasoa, $prenom !',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                const Text(
                  'K.T.K.F.A',
                  style: TextStyle(
                    color: CouleursChorale.or,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.5,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  '« Hitory ny anaranao amin’ny rahalahiko aho »',
                  style: TextStyle(
                    color: Colors.white70,
                    fontStyle: FontStyle.italic,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CarteProchaine extends StatelessWidget {
  final Repetition? rep;
  final bool chargement;
  final VoidCallback onTap;
  const _CarteProchaine({
    required this.rep,
    required this.chargement,
    required this.onTap,
  });

  static const _jours = [
    'Lundi',
    'Mardi',
    'Mercredi',
    'Jeudi',
    'Vendredi',
    'Samedi',
    'Dimanche',
  ];

  @override
  Widget build(BuildContext context) {
    final r = rep;
    final String detail;
    if (r == null) {
      detail = chargement ? '…' : 'Aucune répétition prévue';
    } else {
      final jours = dateSansHeure(
        r.date,
      ).difference(dateSansHeure(DateTime.now())).inDays;
      final quand = switch (jours) {
        0 => 'Aujourd’hui',
        1 => 'Demain',
        _ =>
          '${_jours[r.date.weekday - 1]} ${r.date.day} '
              '${nomsMois[r.date.month - 1]}',
      };
      detail = [
        quand,
        if (r.heure.isNotEmpty) r.heure,
        if (r.lieu.isNotEmpty) r.lieu,
      ].join(' · ');
    }
    return Card(
      margin: EdgeInsets.zero,
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        leading: const CircleAvatar(
          backgroundColor: CouleursChorale.lavande,
          child: Icon(Icons.event, color: CouleursChorale.aubergine),
        ),
        title: const Text(
          'Prochaine répétition',
          style: TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: Text(detail),
        trailing: const Icon(Icons.chevron_right),
        onTap: onTap,
      ),
    );
  }
}

class _CarteReglement extends StatelessWidget {
  final bool lu;
  final VoidCallback onTap;
  const _CarteReglement({required this.lu, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        leading: const CircleAvatar(
          backgroundColor: CouleursChorale.lavande,
          child: Icon(Icons.gavel, color: CouleursChorale.aubergine),
        ),
        title: const Text(
          'Fitsipika KTKFA',
          style: TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: Text(
          lu ? 'Règlement de la chorale · accepté' : 'Règlement de la chorale',
        ),
        trailing: const Icon(Icons.chevron_right),
        onTap: onTap,
      ),
    );
  }
}

/// Verset du jour, sur la page d'accueil.
class CarteVerset extends StatelessWidget {
  final Verset verset;
  const CarteVerset({super.key, required this.verset});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: CouleursChorale.or.withValues(alpha: 0.5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.menu_book, size: 18, color: CouleursChorale.or),
              SizedBox(width: 8),
              Text(
                'VERSET DU JOUR',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.2,
                  color: CouleursChorale.aubergineClair,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            '« ${verset.texte} »',
            style: const TextStyle(
              fontSize: 15,
              height: 1.45,
              fontStyle: FontStyle.italic,
              color: Color(0xFF2B2233),
            ),
          ),
          const SizedBox(height: 6),
          Align(
            alignment: Alignment.centerRight,
            child: Text(
              verset.reference,
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                color: CouleursChorale.aubergine,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// « 🎂 Joyeux anniversaire à … » le jour J (rien les autres jours).
class BandeauAnniversaires extends StatefulWidget {
  const BandeauAnniversaires({super.key});

  @override
  State<BandeauAnniversaires> createState() => BandeauAnniversairesState();
}

class BandeauAnniversairesState extends State<BandeauAnniversaires> {
  // Créé une seule fois : la liste se reconstruit souvent.
  final _flux = ecouterAnniversaires();

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Anniversaire>>(
      stream: _flux,
      builder: (context, snap) {
        final aujourdhui = anniversairesDuJour(
          snap.data ?? const [],
          DateTime.now(),
        );
        if (aujourdhui.isEmpty) return const SizedBox.shrink();
        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Material(
            color: CouleursChorale.or.withValues(alpha: 0.18),
            borderRadius: BorderRadius.circular(16),
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const AnniversairesScreen()),
              ),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Row(
                  children: [
                    const Text('🎂', style: TextStyle(fontSize: 28)),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Joyeux anniversaire à '
                        '${aujourdhui.map((a) => a.nom).join(' et ')} !',
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          color: CouleursChorale.aubergineFonce,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
