import 'package:flutter/material.dart';
import 'accueil_screen.dart';
import 'repetitions_screen.dart';
import 'mes_conversations_screen.dart';
import 'songs_screen.dart';

class MembreScreen extends StatefulWidget {
  const MembreScreen({super.key});

  @override
  State<MembreScreen> createState() => _MembreScreenState();
}

class _MembreScreenState extends State<MembreScreen> {
  int _currentIndex = 0;

  @override
  Widget build(BuildContext context) {
    final screens = [
      AccueilScreen(onVoirRepetitions: () => setState(() => _currentIndex = 1)),
      const RepetitionsScreen(role: 'membre'),
      const SongsScreen(role: 'membre'),
      const MesConversationsScreen(),
    ];

    return Scaffold(
      body: screens[_currentIndex],
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (index) => setState(() => _currentIndex = index),
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home), label: 'Accueil'),
          BottomNavigationBarItem(
            icon: Icon(Icons.event),
            label: 'Répétitions',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.music_note),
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
