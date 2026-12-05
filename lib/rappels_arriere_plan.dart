import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/widgets.dart';
import 'package:workmanager/workmanager.dart';

import 'anniversaires.dart';
import 'firebase_options.dart';
import 'parametres.dart';
import 'rappels.dart';
import 'repetition_model.dart';
import 'roles.dart';

/// Vérification en arrière-plan : toutes les quelques heures, Android
/// réveille l'app (même fermée) pour relire les répétitions et
/// reprogrammer les rappels. Une répétition ajoutée ou annulée est ainsi
/// signalée sans que le membre ait à ouvrir l'app. Certains téléphones
/// (économie de batterie agressive) peuvent retarder ou bloquer ces réveils.

const _nomTache = 'ktkfa-rappels';

/// Point d'entrée de la tâche (autre « isolate » que l'app).
@pragma('vm:entry-point')
void tacheArrierePlan() {
  Workmanager().executeTask((tache, _) async {
    try {
      await synchroniserDepuisLaBase();
    } catch (e) {
      debugPrint('Arrière-plan : $e');
    }
    // Toujours « réussi » : une erreur (pas de réseau…) attendra la
    // prochaine fois, sans relances en rafale.
    return true;
  });
}

/// Programme la vérification périodique (sans effet si déjà programmée).
Future<void> demarrerArrierePlan() async {
  if (!Rappels.supporte) return;
  try {
    await Workmanager().initialize(tacheArrierePlan);
    await Workmanager().registerPeriodicTask(
      _nomTache,
      _nomTache,
      frequency: const Duration(hours: 4),
      constraints: Constraints(networkType: NetworkType.connected),
      existingWorkPolicy: ExistingPeriodicWorkPolicy.update,
    );
  } catch (e) {
    debugPrint('Arrière-plan : $e');
  }
}

Future<void> arreterArrierePlan() async {
  if (!Rappels.supporte) return;
  try {
    await Workmanager().cancelByUniqueName(_nomTache);
  } catch (e) {
    debugPrint('Arrière-plan : $e');
  }
}

Future<void> demarrerFirebase() async {
  if (Firebase.apps.isEmpty) {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  }
}

/// Le compte connecté sur ce téléphone (null si personne).
Future<String?> utilisateurConnecte() async {
  final deja = FirebaseAuth.instance.currentUser;
  if (deja != null) return deja.uid;
  final u = await FirebaseAuth.instance.authStateChanges().first.timeout(
    const Duration(seconds: 10),
    onTimeout: () => null,
  );
  return u?.uid;
}

/// Relit tout dans la base et reprogramme les notifications, comme le fait
/// l'app ouverte ([RappelsSync]).
Future<void> synchroniserDepuisLaBase() async {
  WidgetsFlutterBinding.ensureInitialized();
  await demarrerFirebase();
  final uid = await utilisateurConnecte();
  if (uid == null) return;
  final db = FirebaseFirestore.instance;

  final fiche = (await db.collection('users').doc(uid).get()).data();
  if (fiche == null || fiche['actif'] == false) {
    await Rappels.toutAnnuler();
    return;
  }
  final role = roleNormalise(fiche['role']);

  final resultats = await Future.wait([
    db
        .collection('repetitions')
        .where(
          'date',
          isGreaterThanOrEqualTo: Timestamp.fromDate(
            dateSansHeure(DateTime.now()),
          ),
        )
        .get(),
    db.collection('presences').where('userId', isEqualTo: uid).get(),
  ]);
  final repetitions = resultats[0].docs.map(Repetition.fromFirestore).toList();
  final reponses = reponsesDepuis(resultats[1].docs.map((d) => d.data()));

  final parametres = await ParametresChorale.ecouter().first.timeout(
    const Duration(seconds: 20),
    onTimeout: () => ParametresChorale.defaut,
  );
  final anniversaires = await ecouterAnniversaires().first
      .timeout(const Duration(seconds: 20), onTimeout: () => const [])
      .catchError((_) => const <Anniversaire>[]);

  await Rappels.synchroniser(
    repetitions,
    alerterMembre: role != 'chef',
    reponses: reponses,
    heureRappel: parametres.heureRappel,
    versetActif: parametres.versetActif,
    heureVerset: parametres.heureVerset,
    anniversaires: anniversaires,
    monUid: uid,
    arrierePlan: true,
  );
}
