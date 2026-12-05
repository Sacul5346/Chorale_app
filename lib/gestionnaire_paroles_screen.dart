import 'package:flutter/material.dart';

import 'accueil_screen.dart';
import 'lyrics_manager_screen.dart';
import 'mes_conversations_screen.dart';
import 'repetitions_screen.dart';

/// Accueil du gestionnaire de paroles : c'est aussi un choriste, il a donc
/// les onglets d'un membre (répétitions, excuses) en plus de la gestion des
/// chansons.
class GestionnaireParolesScreen extends StatefulWidget {
  const GestionnaireParolesScreen({super.key});

  @override
  State<GestionnaireParolesScreen> createState() =>
      _GestionnaireParolesScreenState();
}

class _GestionnaireParolesScreenState extends State<GestionnaireParolesScreen> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final ecrans = [
      AccueilScreen(onVoirRepetitions: () => setState(() => _index = 1)),
      const RepetitionsScreen(role: 'lyrics_manager'),
      const LyricsManagerScreen(),
      const MesConversationsScreen(),
    ];
    return Scaffold(
      body: ecrans[_index],
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _index,
        onTap: (i) => setState(() => _index = i),
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home), label: 'Accueil'),
          BottomNavigationBarItem(
            icon: Icon(Icons.event),
            label: 'Répétitions',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.library_music),
            label: 'Chansons',
          ),
          // Badge : réponses du chef pas encore lues.
          BottomNavigationBarItem(
            icon: IconeMesExcuses(),
            label: 'Mes excuses',
          ),
        ],
      ),
    );
  }
}
