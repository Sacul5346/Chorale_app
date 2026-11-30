import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

/// Régions proposées pour une chanson : celles des paramètres, plus sa
/// région actuelle si elle n'y figure plus (région renommée ou retirée),
/// pour pouvoir la remplacer.
List<String> regionsProposees(List<String> regions, String actuelle) => [
  ...regions,
  if (actuelle.isNotEmpty && !regions.contains(actuelle)) actuelle,
];

/// Modifie le titre, l'artiste et la région d'une chanson (chef, suppléant
/// et gestionnaire de paroles). Les paroles et les playbacks ne bougent pas.
Future<void> modifierInfosChanson(
  BuildContext context, {
  required String songId,
  required Map<String, dynamic> data,
  required List<String> regions,
}) async {
  String texte(String champ) =>
      data[champ] is String ? (data[champ] as String).trim() : '';
  final titre = TextEditingController(text: texte('title'));
  final artiste = TextEditingController(text: texte('artist'));
  final actuelle = texte('region');
  final choix = regionsProposees(regions, actuelle);
  String region = actuelle.isNotEmpty
      ? actuelle
      : (choix.isEmpty ? '' : choix.first);
  String? erreur;

  final enregistrer = await showDialog<bool>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setDialogState) => AlertDialog(
        title: const Text('Modifier la chanson'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: titre,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(
                  labelText: 'Titre',
                  border: const OutlineInputBorder(),
                  errorText: erreur,
                ),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: artiste,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: 'Artiste / auteur',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 14),
              DropdownButtonFormField<String>(
                initialValue: region.isEmpty ? null : region,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Région',
                  border: OutlineInputBorder(),
                ),
                items: [
                  for (final r in choix)
                    DropdownMenuItem(
                      value: r,
                      child: Text(
                        regions.contains(r) ? r : '$r (ancienne)',
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                ],
                onChanged: (r) => setDialogState(() => region = r ?? region),
              ),
              const SizedBox(height: 8),
              const Text(
                'Les régions se gèrent dans ⋮ › Paramètres de la chorale.',
                style: TextStyle(fontSize: 12, color: Colors.grey),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () {
              if (titre.text.trim().isEmpty) {
                setDialogState(() => erreur = 'Le titre est obligatoire.');
                return;
              }
              Navigator.pop(ctx, true);
            },
            child: const Text('Enregistrer'),
          ),
        ],
      ),
    ),
  );

  final nouveauTitre = titre.text.trim();
  final nouvelArtiste = artiste.text.trim();
  titre.dispose();
  artiste.dispose();
  if (enregistrer != true || !context.mounted) return;

  final messager = ScaffoldMessenger.of(context);
  // Pas d'attente : hors connexion, Firestore envoie la modification au
  // retour du réseau, et la liste se met à jour tout de suite.
  FirebaseFirestore.instance
      .collection('songs')
      .doc(songId)
      .update({
        'title': nouveauTitre,
        'artist': nouvelArtiste,
        'region': region,
        'updatedAt': DateTime.now(),
      })
      .catchError((Object e) {
        messager.showSnackBar(
          SnackBar(content: Text('Erreur : $e'), backgroundColor: Colors.red),
        );
      });
  messager.showSnackBar(
    SnackBar(content: Text('« $nouveauTitre » mise à jour')),
  );
}
