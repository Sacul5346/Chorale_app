import 'dart:convert';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

/// Photos de profil, rangées à part dans `photos/{uid}` : `{photo: base64}`.
///
/// Les fiches `users` restent ainsi légères : les écrans qui lisent toute la
/// liste des membres (pointage, scan, membres du mois…) ne téléchargent plus
/// aucune photo. Une photo n'est chargée que lorsqu'elle s'affiche, et une
/// seule fois par session.
///
/// Ancien format (apps jusqu'à 1.4.0) : `photoBase64` sur la fiche `users`.
/// Il est encore lu en secours, et déplacé ici dès que possible
/// ([migrerPhoto]).
const champPhotoAncien = 'photoBase64';

/// Décode une photo base64 ; null si absente ou abîmée (initiales à la place).
Uint8List? decoderPhoto(Object? brut) {
  if (brut is! String || brut.isEmpty) return null;
  try {
    return base64Decode(brut);
  } on FormatException {
    return null;
  }
}

CollectionReference<Map<String, dynamic>> get _photos =>
    FirebaseFirestore.instance.collection('photos');

/// Photos déjà demandées pendant la session (une seule lecture par membre).
final Map<String, Future<Uint8List?>> _cache = {};

/// Photo d'un membre, ou null s'il n'en a pas.
Future<Uint8List?> lirePhoto(String uid) {
  return _cache.putIfAbsent(uid, () async {
    try {
      return decoderPhoto((await _photos.doc(uid).get()).data()?['photo']);
    } catch (_) {
      // Hors connexion ou refusé : on réessaiera au prochain affichage.
      _cache.remove(uid);
      return null;
    }
  });
}

/// Enregistre la photo d'un membre dans `photos/{uid}`.
Future<void> enregistrerPhoto(String uid, String base64) async {
  await _photos.doc(uid).set({'photo': base64});
  _cache[uid] = Future.value(decoderPhoto(base64));
}

/// Déplace une photo restée sur la fiche `users` (ancien format) vers
/// `photos/{uid}`. Sans effet si la fiche n'en a pas. La photo de la fiche
/// est toujours la plus récente : une ancienne version de l'app a pu la
/// changer après une première migration.
Future<void> migrerPhoto(String uid, Map<String, dynamic>? fiche) async {
  final brut = fiche?[champPhotoAncien];
  if (brut == null) return;
  if (brut is String && brut.isNotEmpty) {
    await enregistrerPhoto(uid, brut);
  }
  await FirebaseFirestore.instance.collection('users').doc(uid).update({
    champPhotoAncien: FieldValue.delete(),
  });
}

/// Pour le chef : déplace d'un coup les photos de tous les membres encore
/// à l'ancien format. Ne télécharge que les fiches concernées.
Future<void> migrerToutesLesPhotos() async {
  final snap = await FirebaseFirestore.instance
      .collection('users')
      .where(champPhotoAncien, isNotEqualTo: null)
      .get();
  for (final d in snap.docs) {
    await migrerPhoto(d.id, d.data());
  }
}

/// Avatar rond d'un membre : sa photo si elle existe, sinon son initiale.
/// [fiche] (facultative) sert à lire une photo encore à l'ancien format.
class AvatarMembre extends StatelessWidget {
  final String uid;
  final String nom;
  final double? radius;
  final Color? couleurFond;
  final TextStyle? styleInitiale;
  final Map<String, dynamic>? fiche;

  const AvatarMembre({
    super.key,
    required this.uid,
    required this.nom,
    this.radius,
    this.couleurFond,
    this.styleInitiale,
    this.fiche,
  });

  Widget _avatar(Uint8List? photo) => CircleAvatar(
    radius: radius,
    backgroundColor: couleurFond,
    backgroundImage: photo == null ? null : MemoryImage(photo),
    child: photo == null
        ? Text(nom.isEmpty ? '?' : nom[0].toUpperCase(), style: styleInitiale)
        : null,
  );

  @override
  Widget build(BuildContext context) {
    final ancienne = decoderPhoto(fiche?[champPhotoAncien]);
    if (ancienne != null) return _avatar(ancienne);
    return FutureBuilder<Uint8List?>(
      future: lirePhoto(uid),
      builder: (_, snap) => _avatar(snap.data),
    );
  }
}
