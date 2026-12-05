import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import 'logo.dart';
import 'reglement.dart';
import 'reglement_texte.dart';
import 'roles.dart';
import 'theme.dart';

const _rouge = Color(0xFFB3261E);

// ---------------------------------------------------------------------------
// Porte d'entrée : lecture obligatoire
// ---------------------------------------------------------------------------

/// Présente le règlement à lire et accepter avant [child], tant que le
/// membre n'a pas accepté la version en cours. Hors connexion et sans
/// réponse connue, on laisse passer (personne n'est bloqué par le réseau).
class PorteReglement extends StatefulWidget {
  final String role;
  final Widget child;
  const PorteReglement({super.key, required this.role, required this.child});

  @override
  State<PorteReglement> createState() => _PorteReglementState();
}

class _PorteReglementState extends State<PorteReglement> {
  // Créés une seule fois : l'écran se reconstruit souvent.
  final _reglement = ecouterReglement();
  final _versionLue = ecouterVersionLue(FirebaseAuth.instance.currentUser!.uid);

  @override
  Widget build(BuildContext context) {
    if (widget.role == 'chef') return widget.child;
    return StreamBuilder<Reglement?>(
      stream: _reglement,
      builder: (context, r) => StreamBuilder<int?>(
        stream: _versionLue,
        builder: (context, v) {
          final reglement = r.data;
          final lue = v.data;
          final bloque =
              reglement != null &&
              lue != null &&
              doitLireReglement(
                role: widget.role,
                versionEnCours: reglement.version,
                versionLue: lue,
              );
          if (!bloque) return widget.child;
          return ReglementScreen(
            obligatoire: true,
            reglementInitial: reglement,
            dejaLu: lue > 0,
          );
        },
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Lecture
// ---------------------------------------------------------------------------

class ReglementScreen extends StatefulWidget {
  /// Lecture obligatoire : pas de retour, bouton « J'accepte » en bas, actif
  /// une fois le texte parcouru jusqu'au bout.
  final bool obligatoire;

  /// Version déjà acceptée auparavant : le règlement a changé depuis.
  final bool dejaLu;

  /// Chef : peut modifier le texte.
  final bool peutModifier;

  /// Chef et suppléant : voient qui l'a accepté.
  final bool peutSuivre;

  final Reglement? reglementInitial;

  const ReglementScreen({
    super.key,
    this.obligatoire = false,
    this.dejaLu = false,
    this.peutModifier = false,
    this.peutSuivre = false,
    this.reglementInitial,
  });

  @override
  State<ReglementScreen> createState() => _ReglementScreenState();
}

class _ReglementScreenState extends State<ReglementScreen> {
  final _defilement = ScrollController();
  final _flux = ecouterReglement();
  bool _arriveEnBas = false;
  bool _envoi = false;

  @override
  void initState() {
    super.initState();
    _defilement.addListener(_verifierBas);
    // Texte plus court que l'écran : rien à faire défiler.
    WidgetsBinding.instance.addPostFrameCallback((_) => _verifierBas());
  }

  void _verifierBas() {
    if (_arriveEnBas || !_defilement.hasClients) return;
    final p = _defilement.position;
    if (p.pixels >= p.maxScrollExtent - 48) {
      setState(() => _arriveEnBas = true);
    }
  }

  @override
  void dispose() {
    _defilement.dispose();
    super.dispose();
  }

  Future<void> _accepter(Reglement r) async {
    setState(() => _envoi = true);
    // Pas d'attente du serveur : hors connexion, l'écriture part plus tard
    // et la porte s'ouvre tout de suite (copie locale).
    accepterReglement(
      FirebaseAuth.instance.currentUser!.uid,
      r.version,
    ).catchError((_) {
      if (mounted) {
        setState(() => _envoi = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Non enregistré : réessayez.')),
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<Reglement?>(
      stream: _flux,
      builder: (context, snap) {
        final r = snap.data ?? widget.reglementInitial ?? reglementParDefaut;
        return PopScope(
          canPop: !widget.obligatoire,
          child: Scaffold(
            appBar: AppBar(
              automaticallyImplyLeading: !widget.obligatoire,
              title: const Text('Fitsipika KTKFA'),
              actions: [
                if (widget.peutSuivre)
                  IconButton(
                    tooltip: 'Qui l’a accepté ?',
                    icon: const Icon(Icons.fact_check_outlined),
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => LecteursReglementScreen(reglement: r),
                      ),
                    ),
                  ),
                if (widget.peutModifier)
                  IconButton(
                    tooltip: 'Modifier le règlement',
                    icon: const Icon(Icons.edit_outlined),
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => EditeurReglementScreen(reglement: r),
                      ),
                    ),
                  ),
                if (widget.obligatoire)
                  IconButton(
                    tooltip: 'Se déconnecter',
                    icon: const Icon(Icons.logout),
                    onPressed: () => FirebaseAuth.instance.signOut(),
                  ),
              ],
            ),
            body: ListView(
              controller: _defilement,
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
              children: [
                if (widget.obligatoire) _BandeauLecture(dejaLu: widget.dejaLu),
                _EnTete(reglement: r),
                const SizedBox(height: 16),
                for (final s in r.sections) _CarteSection(section: s),
              ],
            ),
            bottomNavigationBar: widget.obligatoire
                ? _BarreAcceptation(
                    actif: _arriveEnBas && !_envoi,
                    enAttente: !_arriveEnBas,
                    onAccepter: () => _accepter(r),
                  )
                : null,
          ),
        );
      },
    );
  }
}

class _BandeauLecture extends StatelessWidget {
  final bool dejaLu;
  const _BandeauLecture({required this.dejaLu});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: CouleursChorale.or.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          const Icon(Icons.info_outline, color: CouleursChorale.aubergine),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              dejaLu
                  ? 'Le règlement a été modifié par le bureau. Lisez-le '
                        'jusqu’au bout puis acceptez-le pour continuer.'
                  : 'Bienvenue ! Avant d’entrer, lisez le règlement de la '
                        'chorale jusqu’au bout puis acceptez-le.',
              style: const TextStyle(color: CouleursChorale.aubergineFonce),
            ),
          ),
        ],
      ),
    );
  }
}

class _EnTete extends StatelessWidget {
  final Reglement reglement;
  const _EnTete({required this.reglement});

  @override
  Widget build(BuildContext context) {
    final maj = reglement.majLe;
    return Column(
      children: [
        const LogoKtkfa(taille: 88),
        const SizedBox(height: 12),
        const Text(
          '« Hitory ny Anaranao amin’ny rahalahiko aho »',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontStyle: FontStyle.italic,
            color: CouleursChorale.aubergine,
          ),
        ),
        const Text(
          'Hebreo 2:12a',
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: CouleursChorale.aubergineClair,
          ),
        ),
        const SizedBox(height: 14),
        const Text(
          'FITSIPIKA',
          style: TextStyle(
            fontSize: 30,
            fontWeight: FontWeight.w800,
            letterSpacing: 2,
            color: CouleursChorale.aubergineFonce,
          ),
        ),
        if (reglement.sousTitre.isNotEmpty)
          Text(
            reglement.sousTitre,
            textAlign: TextAlign.center,
            style: const TextStyle(color: CouleursChorale.aubergineClair),
          ),
        const SizedBox(height: 4),
        const Text(
          'Kristiana Tanora Kerobima Fiadanana Andranovory',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: CouleursChorale.or,
          ),
        ),
        if (maj != null) ...[
          const SizedBox(height: 6),
          Text(
            'Mis à jour le ${maj.day.toString().padLeft(2, '0')}/'
            '${maj.month.toString().padLeft(2, '0')}/${maj.year}',
            style: const TextStyle(fontSize: 12, color: Colors.grey),
          ),
        ],
      ],
    );
  }
}

class _CarteSection extends StatelessWidget {
  final SectionReglement section;
  const _CarteSection({required this.section});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            color: CouleursChorale.aubergine,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Text(
              section.titre.toUpperCase(),
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.6,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final l in analyserTexte(section.texte)) _ligne(l),
              ],
            ),
          ),
        ],
      ),
    );
  }

  static const _corps = TextStyle(
    fontSize: 15,
    height: 1.45,
    color: Color(0xFF2B2233),
  );

  Widget _ligne(LigneReglement l) {
    switch (l.type) {
      case TypeLigne.titre:
        return Padding(
          padding: const EdgeInsets.only(top: 14, bottom: 6),
          child: Text(
            l.texte,
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w700,
              color: CouleursChorale.aubergine,
            ),
          ),
        );
      case TypeLigne.sousTitre:
        return Padding(
          padding: const EdgeInsets.only(top: 10, bottom: 4),
          child: Text(
            l.texte,
            style: const TextStyle(
              fontWeight: FontWeight.w700,
              color: CouleursChorale.aubergineFonce,
            ),
          ),
        );
      case TypeLigne.puce:
      case TypeLigne.numero:
        return Padding(
          padding: const EdgeInsets.only(bottom: 6, left: 4),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 22,
                child: Text(
                  l.type == TypeLigne.numero ? '${l.numero}.' : '•',
                  style: _corps.copyWith(
                    fontWeight: FontWeight.w700,
                    color: CouleursChorale.or,
                  ),
                ),
              ),
              Expanded(child: Text(l.texte, style: _corps)),
            ],
          ),
        );
      case TypeLigne.important:
        return Container(
          margin: const EdgeInsets.symmetric(vertical: 6),
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: _rouge.withValues(alpha: 0.07),
            borderRadius: BorderRadius.circular(10),
            border: Border(left: BorderSide(color: _rouge, width: 3)),
          ),
          child: Text(
            l.texte,
            style: _corps.copyWith(color: _rouge, fontWeight: FontWeight.w600),
          ),
        );
      case TypeLigne.paragraphe:
        return Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: Text(l.texte, style: _corps),
        );
    }
  }
}

class _BarreAcceptation extends StatelessWidget {
  final bool actif;
  final bool enAttente;
  final VoidCallback onAccepter;
  const _BarreAcceptation({
    required this.actif,
    required this.enAttente,
    required this.onAccepter,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      elevation: 8,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (enAttente)
                const Padding(
                  padding: EdgeInsets.only(bottom: 8),
                  child: Text(
                    'Faites défiler jusqu’en bas pour pouvoir accepter.',
                    style: TextStyle(fontSize: 12, color: Colors.grey),
                  ),
                ),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: actif ? onAccepter : null,
                  icon: const Icon(Icons.check_circle_outline),
                  label: const Text('Novakiako sy ekeko • Lu et accepté'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Modification par le chef
// ---------------------------------------------------------------------------

class EditeurReglementScreen extends StatefulWidget {
  final Reglement reglement;
  const EditeurReglementScreen({super.key, required this.reglement});

  @override
  State<EditeurReglementScreen> createState() => _EditeurReglementScreenState();
}

class _Brouillon {
  final TextEditingController titre;
  final TextEditingController texte;
  _Brouillon(String t, String x)
    : titre = TextEditingController(text: t),
      texte = TextEditingController(text: x.trim());

  void dispose() {
    titre.dispose();
    texte.dispose();
  }
}

class _EditeurReglementScreenState extends State<EditeurReglementScreen> {
  late final TextEditingController _sousTitre;
  late List<_Brouillon> _sections;
  bool _envoi = false;

  @override
  void initState() {
    super.initState();
    _sousTitre = TextEditingController(text: widget.reglement.sousTitre);
    _sections = _depuis(widget.reglement);
  }

  List<_Brouillon> _depuis(Reglement r) => [
    for (final s in r.sections) _Brouillon(s.titre, s.texte),
  ];

  @override
  void dispose() {
    _sousTitre.dispose();
    for (final s in _sections) {
      s.dispose();
    }
    super.dispose();
  }

  void _deplacer(int i, int vers) {
    setState(() => _sections.insert(vers, _sections.removeAt(i)));
  }

  Future<void> _supprimer(int i) async {
    final nom = _sections[i].titre.text.trim();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Supprimer la section ?'),
        content: Text(nom.isEmpty ? 'Section sans titre' : nom),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Annuler'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Supprimer', style: TextStyle(color: _rouge)),
          ),
        ],
      ),
    );
    if (ok == true) setState(() => _sections.removeAt(i).dispose());
  }

  Future<void> _retablirOrigine() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Reprendre le texte d’origine ?'),
        content: const Text(
          'Le texte affiché ici sera remplacé par celui du document de '
          '2026. Rien n’est publié tant que vous n’appuyez pas sur Publier.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Annuler'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Reprendre'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    setState(() {
      for (final s in _sections) {
        s.dispose();
      }
      _sections = _depuis(reglementParDefaut);
      _sousTitre.text = reglementParDefaut.sousTitre;
    });
  }

  Future<void> _publier() async {
    final sections = [
      for (final s in _sections)
        if (s.titre.text.trim().isNotEmpty || s.texte.text.trim().isNotEmpty)
          SectionReglement(s.titre.text.trim(), s.texte.text.trim()),
    ];
    if (sections.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Le règlement ne peut pas être vide.')),
      );
      return;
    }
    final nouvelleLecture = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Publier le règlement'),
        content: const Text(
          'Nouvelle règle ou changement important : tous les membres devront '
          'relire et accepter le règlement à leur prochaine ouverture.\n\n'
          'Simple correction (faute de frappe…) : le texte change sans '
          'redemander la lecture.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Annuler'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Simple correction'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Tous relisent'),
          ),
        ],
      ),
    );
    if (nouvelleLecture == null || !mounted) return;
    setState(() => _envoi = true);
    try {
      await publierReglement(
        sousTitre: _sousTitre.text.trim(),
        sections: sections,
        nouvelleLecture: nouvelleLecture,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            nouvelleLecture
                ? 'Publié : chaque membre devra le relire.'
                : 'Correction publiée.',
          ),
          backgroundColor: Colors.green,
        ),
      );
      Navigator.pop(context);
    } catch (_) {
      if (!mounted) return;
      setState(() => _envoi = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Publication impossible : vérifiez la connexion.'),
        ),
      );
    }
  }

  void _aide() {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Mise en forme'),
        content: const SingleChildScrollView(
          child: Text(
            'Une ligne = un élément. Au début de la ligne :\n\n'
            '##  grand titre (I-, II-…)\n'
            '###  petit titre (1-, 2-…)\n'
            '-  puce\n'
            '1-  ligne numérotée\n'
            '!  ligne importante, en rouge (sazy…)\n\n'
            'Sans repère : paragraphe normal.',
            style: TextStyle(height: 1.5),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Modifier le règlement'),
        actions: [
          IconButton(
            tooltip: 'Mise en forme',
            icon: const Icon(Icons.help_outline),
            onPressed: _aide,
          ),
          PopupMenuButton<String>(
            onSelected: (_) => _retablirOrigine(),
            itemBuilder: (_) => const [
              PopupMenuItem(
                value: 'origine',
                child: Text('Reprendre le texte d’origine'),
              ),
            ],
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 120),
        children: [
          TextField(
            controller: _sousTitre,
            maxLines: null,
            decoration: const InputDecoration(labelText: 'Sous-titre'),
          ),
          const SizedBox(height: 16),
          for (var i = 0; i < _sections.length; i++)
            Card(
              key: ObjectKey(_sections[i]),
              margin: const EdgeInsets.only(bottom: 12),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _sections[i].titre,
                            decoration: InputDecoration(
                              labelText: 'Section ${i + 1} : titre',
                            ),
                          ),
                        ),
                        IconButton(
                          tooltip: 'Monter',
                          icon: const Icon(Icons.arrow_upward),
                          onPressed: i == 0 ? null : () => _deplacer(i, i - 1),
                        ),
                        IconButton(
                          tooltip: 'Descendre',
                          icon: const Icon(Icons.arrow_downward),
                          onPressed: i == _sections.length - 1
                              ? null
                              : () => _deplacer(i, i + 1),
                        ),
                        IconButton(
                          tooltip: 'Supprimer',
                          icon: const Icon(Icons.delete_outline, color: _rouge),
                          onPressed: () => _supprimer(i),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _sections[i].texte,
                      minLines: 5,
                      maxLines: null,
                      keyboardType: TextInputType.multiline,
                      decoration: const InputDecoration(
                        labelText: 'Texte',
                        alignLabelWithHint: true,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          OutlinedButton.icon(
            onPressed: () => setState(() => _sections.add(_Brouillon('', ''))),
            icon: const Icon(Icons.add),
            label: const Text('Ajouter une section'),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _envoi ? null : _publier,
        icon: _envoi
            ? const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : const Icon(Icons.publish),
        label: const Text('Publier'),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Qui l'a accepté ? (chef et suppléant)
// ---------------------------------------------------------------------------

class LecteursReglementScreen extends StatefulWidget {
  final Reglement reglement;
  const LecteursReglementScreen({super.key, required this.reglement});

  @override
  State<LecteursReglementScreen> createState() =>
      _LecteursReglementScreenState();
}

class _LecteursReglementScreenState extends State<LecteursReglementScreen> {
  late final Future<({List<String> ok, List<String> manquants})> _liste =
      _charger();

  Future<({List<String> ok, List<String> manquants})> _charger() async {
    final versions = await lireVersionsLues();
    final membres = await FirebaseFirestore.instance.collection('users').get();
    final ok = <String>[];
    final manquants = <String>[];
    for (final d in membres.docs) {
      final f = d.data();
      if (f['actif'] == false || roleNormalise(f['role']) == 'chef') continue;
      final nom = f['Nom'] is String && (f['Nom'] as String).trim().isNotEmpty
          ? (f['Nom'] as String).trim()
          : 'Sans nom';
      ((versions[d.id] ?? 0) >= widget.reglement.version ? ok : manquants).add(
        nom,
      );
    }
    int tri(String a, String b) => a.toLowerCase().compareTo(b.toLowerCase());
    return (ok: ok..sort(tri), manquants: manquants..sort(tri));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Lecture du règlement')),
      body: FutureBuilder(
        future: _liste,
        builder: (context, snap) {
          if (snap.hasError) {
            return const Center(child: Text('Chargement impossible.'));
          }
          final l = snap.data;
          if (l == null) {
            return const Center(child: CircularProgressIndicator());
          }
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _titre('PAS ENCORE ACCEPTÉ (${l.manquants.length})', _rouge),
              for (final n in l.manquants)
                ListTile(
                  dense: true,
                  leading: const Icon(Icons.hourglass_empty, color: _rouge),
                  title: Text(n),
                ),
              const SizedBox(height: 16),
              _titre('ACCEPTÉ (${l.ok.length})', Colors.green.shade700),
              for (final n in l.ok)
                ListTile(
                  dense: true,
                  leading: Icon(
                    Icons.check_circle,
                    color: Colors.green.shade700,
                  ),
                  title: Text(n),
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _titre(String t, Color c) => Padding(
    padding: const EdgeInsets.only(bottom: 4),
    child: Text(
      t,
      style: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w700,
        letterSpacing: 1.1,
        color: c,
      ),
    ),
  );
}
