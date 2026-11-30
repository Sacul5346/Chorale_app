import 'dart:async';

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'association_playbacks_screen.dart';
import 'parametres.dart';
import 'profile_screen.dart';
import 'chanson_infos_dialog.dart';
import 'lyrics_editor_screen.dart';
import 'lyrics_view_screen.dart';
import 'playback.dart';
import 'theme.dart';

class LyricsManagerScreen extends StatefulWidget {
  const LyricsManagerScreen({super.key});

  @override
  State<LyricsManagerScreen> createState() => _LyricsManagerScreenState();
}

class _LyricsManagerScreenState extends State<LyricsManagerScreen> {
  final _songTitleController = TextEditingController();
  final _songArtistController = TextEditingController();
  final _searchController = TextEditingController();
  String _selectedRegion = 'Tous';

  /// Régions réglées dans « Paramètres de la chorale ».
  List<String> _regions = ParametresChorale.defaut.regions;
  StreamSubscription<ParametresChorale>? _abonnementParametres;

  @override
  void initState() {
    super.initState();
    _abonnementParametres = ParametresChorale.ecouter().listen((p) {
      if (mounted) setState(() => _regions = p.regions);
    });
  }

  @override
  void dispose() {
    _abonnementParametres?.cancel();
    _songTitleController.dispose();
    _songArtistController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Gestion des Chansons'),
        actions: [
          IconButton(
            icon: const Icon(Icons.person),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const ProfileScreen()),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.drive_folder_upload),
            tooltip: 'Associer les playbacks d’un dossier Drive',
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => const AssociationPlaybacksScreen(),
              ),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.add),
            tooltip: 'Ajouter une chanson',
            onPressed: () => _showAddSongDialog(context),
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () async {
              await FirebaseAuth.instance.signOut();
            },
          ),
        ],
      ),
      body: Column(
        children: [
          // Barre de recherche
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Rechercher une chanson...',
                prefixIcon: const Icon(Icons.search),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              onChanged: (_) => setState(() {}),
            ),
          ),
          // Filtrage par région
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8.0),
              child: Row(
                children: ['Tous', ..._regions].map((region) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4.0),
                    child: FilterChip(
                      label: Text(region),
                      selected: _selectedRegion == region,
                      onSelected: (selected) {
                        setState(() {
                          _selectedRegion = selected ? region : 'Tous';
                        });
                      },
                    ),
                  );
                }).toList(),
              ),
            ),
          ),
          // Liste des chansons
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('songs')
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                  return const Center(child: Text('Aucune chanson trouvée'));
                }

                List<DocumentSnapshot> songs = snapshot.data!.docs;

                // Lecture via data() : un champ absent donne null au lieu
                // de faire planter l'écran.
                String champ(DocumentSnapshot doc, String nom) {
                  final valeur = (doc.data() as Map<String, dynamic>?)?[nom];
                  return valeur is String ? valeur : '';
                }

                // Filtrer par région
                if (_selectedRegion != 'Tous') {
                  songs = songs
                      .where((doc) => champ(doc, 'region') == _selectedRegion)
                      .toList();
                }

                // Filtrer par recherche
                if (_searchController.text.isNotEmpty) {
                  final recherche = _searchController.text.toLowerCase();
                  songs = songs
                      .where(
                        (doc) =>
                            champ(
                              doc,
                              'title',
                            ).toLowerCase().contains(recherche) ||
                            champ(
                              doc,
                              'artist',
                            ).toLowerCase().contains(recherche),
                      )
                      .toList();
                }

                // Grouper par région
                Map<String, List<DocumentSnapshot>> songsByRegion = {};
                for (var song in songs) {
                  final regionBrute = champ(song, 'region');
                  final region = regionBrute.isEmpty
                      ? 'Sans région'
                      : regionBrute;
                  if (!songsByRegion.containsKey(region)) {
                    songsByRegion[region] = [];
                  }
                  songsByRegion[region]!.add(song);
                }

                return ListView(
                  children: songsByRegion.entries.map((entry) {
                    final region = entry.key;
                    final regionSongs = entry.value;

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                          child: Text(
                            region,
                            style: Theme.of(context).textTheme.titleLarge
                                ?.copyWith(
                                  color: CouleursChorale.aubergine,
                                  fontWeight: FontWeight.bold,
                                ),
                          ),
                        ),
                        ...regionSongs.map((song) {
                          final songData = song.data() as Map<String, dynamic>;
                          return _buildSongCard(context, song.id, songData);
                        }),
                      ],
                    );
                  }).toList(),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSongCard(
    BuildContext context,
    String songId,
    Map<String, dynamic> songData,
  ) {
    final hasLyrics =
        songData['lyrics'] is String &&
        (songData['lyrics'] as String).trim().isNotEmpty;
    final aUnPlayback =
        songData['playbackUrl'] is String &&
        (songData['playbackUrl'] as String).trim().isNotEmpty;

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: ListTile(
        leading: Icon(
          Icons.music_note,
          color: hasLyrics ? Colors.green : Colors.grey,
        ),
        title: Text(songData['title'] ?? 'Sans titre'),
        subtitle: Text(
          '${songData['artist'] ?? 'Artiste inconnu'}'
          '${aUnPlayback ? '  ·  🎧 Playback' : ''}'
          '${PisteAudio.voix.lienDe(songData).isNotEmpty ? '  ·  🎤 Avec voix' : ''}',
        ),
        trailing: SizedBox(
          width: 120,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              IconButton(
                icon: const Icon(Icons.edit, color: Colors.blue),
                tooltip: 'Éditer les lyrics',
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => LyricsEditorScreen(
                        songId: songId,
                        songData: songData,
                      ),
                    ),
                  );
                },
              ),
              if (hasLyrics ||
                  aUnPlayback ||
                  PisteAudio.voix.lienDe(songData).isNotEmpty)
                IconButton(
                  icon: const Icon(Icons.play_circle, color: Colors.green),
                  tooltip: 'Écouter et lire les paroles',
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => LyricsViewScreen(
                          songId: songId,
                          titre: songData['title'] as String? ?? 'Sans titre',
                        ),
                      ),
                    );
                  },
                ),
              PopupMenuButton<String>(
                tooltip: 'Actions',
                onSelected: (choix) => choix == 'infos'
                    ? modifierInfosChanson(
                        context,
                        songId: songId,
                        data: songData,
                        regions: _regions,
                      )
                    : _deleteSong(songId),
                itemBuilder: (context) => const [
                  PopupMenuItem(
                    value: 'infos',
                    child: ListTile(
                      leading: Icon(Icons.edit_outlined),
                      title: Text('Titre, artiste, région'),
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
                  PopupMenuItem(
                    value: 'supprimer',
                    child: ListTile(
                      leading: Icon(Icons.delete_outline, color: Colors.red),
                      title: Text('Supprimer'),
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showAddSongDialog(BuildContext context) {
    String selectedRegion = _regions.first;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Ajouter une chanson'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: _songTitleController,
                  decoration: const InputDecoration(
                    hintText: 'Titre de la chanson',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _songArtistController,
                  decoration: const InputDecoration(
                    hintText: 'Artiste',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 16),
                DropdownButton<String>(
                  value: selectedRegion,
                  isExpanded: true,
                  items: _regions.map((region) {
                    return DropdownMenuItem(value: region, child: Text(region));
                  }).toList(),
                  onChanged: (value) {
                    setDialogState(() {
                      selectedRegion = value!;
                    });
                  },
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Annuler'),
            ),
            ElevatedButton(
              onPressed: () async {
                if (_songTitleController.text.isEmpty ||
                    _songArtistController.text.isEmpty) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Veuillez remplir tous les champs'),
                      ),
                    );
                  }
                  return;
                }

                try {
                  await FirebaseFirestore.instance.collection('songs').add({
                    'title': _songTitleController.text,
                    'artist': _songArtistController.text,
                    'region': selectedRegion,
                    'lyrics': '', // Lyrics vides au départ
                    'createdAt': DateTime.now(),
                  });

                  _songTitleController.clear();
                  _songArtistController.clear();

                  if (context.mounted) {
                    Navigator.pop(context);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Chanson ajoutée avec succès'),
                      ),
                    );
                  }
                } catch (e) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(
                      context,
                    ).showSnackBar(SnackBar(content: Text('Erreur: $e')));
                  }
                }
              },
              child: const Text('Ajouter'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _deleteSong(String songId) async {
    // Les paroles et les playbacks partent avec la chanson.
    final confirme = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Supprimer cette chanson ?'),
        content: const Text(
          'Ses paroles et ses playbacks seront aussi supprimés. '
          'Cette action est définitive.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Annuler'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );
    if (confirme != true) return;

    try {
      await FirebaseFirestore.instance.collection('songs').doc(songId).delete();
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Chanson supprimée')));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Erreur: $e')));
      }
    }
  }
}
