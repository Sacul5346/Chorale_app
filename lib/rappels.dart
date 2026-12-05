import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/timezone.dart' as tz;

import 'anniversaires.dart';
import 'pointage.dart' show intentionDe, intentionsMembre;
import 'presence_screen.dart' show enregistrerIntention;
import 'rappels_arriere_plan.dart';
import 'parametres.dart';
import 'repetition_model.dart';
import 'versets.dart';

/// Notifications locales, programmées sur le téléphone (sans serveur) :
///  - la veille de chaque répétition (heure réglable, 18h par défaut), selon
///    la réponse du membre : pas encore répondu → « Serez-vous là ? » avec
///    les boutons Je viens / En retard / Absent ; il vient → « À demain » ;
///    absent → rien ;
///  - le jour même, 2 h avant le début : « C'est aujourd'hui » (ou la
///    question, s'il n'a toujours pas répondu) ;
///  - une alerte quand une répétition est ajoutée ou annulée.
/// Tout est recalculé à l'ouverture de l'app, à chaque réponse, et toutes
/// les quelques heures en arrière-plan (rappels_arriere_plan.dart). Une
/// vraie notification « push » demanderait un serveur (forfait Blaze).

/// Madagascar : UTC+3 toute l'année, sans heure d'été. Un fuseau fixe évite
/// d'embarquer toute la base des fuseaux horaires dans l'app.
final tz.Location madagascar = tz.Location(
  'Indian/Antananarivo',
  [tz.minTime],
  [0],
  [const tz.TimeZone(Duration(hours: 3), isDst: false, abbreviation: 'EAT')],
);

/// Identifiant de notification stable pour une répétition (le `hashCode`
/// des chaînes n'est pas garanti d'une exécution à l'autre).
int idRappel(String repetitionId) {
  var h = 0;
  for (final c in repetitionId.codeUnits) {
    h = (h * 31 + c) & 0x1fffffff;
  }
  return h;
}

/// Les alertes d'annulation utilisent une autre plage d'identifiants.
int idAnnulation(String repetitionId) => idRappel(repetitionId) | 0x20000000;

/// Rappel du jour même : plage 0x50000000.
int idJourJ(String repetitionId) => idRappel(repetitionId) | 0x50000000;

/// Alerte « nouvelle(s) répétition(s) » : un seul identifiant, la dernière
/// alerte remplace la précédente.
const idNouvelles = 0x60000000;

class RappelPrevu {
  final int id;
  final tz.TZDateTime quand;
  final String titre;
  final String corps;

  /// Type : 'rappel', 'question', 'verset' ou 'anniversaire'. Une
  /// « question » porte les boutons Je viens / En retard / Absent.
  final String type;

  /// Répétition concernée (rappels et questions).
  final String? repetitionId;

  RappelPrevu(
    this.id,
    this.quand,
    this.titre,
    this.corps, [
    this.type = 'rappel',
    this.repetitionId,
  ]);

  /// Rangé dans la notification : « type » ou « type|repetitionId ».
  String get payload => repetitionId == null ? type : '$type|$repetitionId';
}

/// Type d'une notification depuis son payload (anciens payloads : le type
/// seul).
String typeDuPayload(String? payload) => (payload ?? '').split('|').first;

/// Répétition d'une notification depuis son payload (null si aucune).
String? repetitionDuPayload(String? payload) {
  final morceaux = (payload ?? '').split('|');
  return morceaux.length > 1 && morceaux[1].isNotEmpty ? morceaux[1] : null;
}

/// Heure de début lue dans le champ texte `heure` (« 18h00 », « 18h »,
/// « 18:30 », « 15 h 30 »…). null si illisible.
({int h, int m})? lireHeure(String texte) {
  final m = RegExp(r'(\d{1,2})\s*[hH:]\s*(\d{2})?').firstMatch(texte);
  if (m == null) return null;
  final h = int.parse(m.group(1)!);
  final min = int.tryParse(m.group(2) ?? '') ?? 0;
  if (h > 23 || min > 59) return null;
  return (h: h, m: min);
}

/// « Répétition » si c'en est une, sinon le titre de l'évènement (concert,
/// culte, sortie…).
String nomEvenement(Repetition rep) {
  final t = rep.titre.trim();
  if (t.isEmpty || t.toLowerCase().contains('répétition')) {
    return 'la répétition';
  }
  return t;
}

String _detailsRep(Repetition rep, String quand) => [
  '$quand${rep.heure.isNotEmpty ? ' à ${rep.heure}' : ''}',
  if (rep.lieu.isNotEmpty) rep.lieu,
].join(' — ');

/// Verset du jour : plage d'identifiants 0x30000000.
int idVerset(DateTime jour) =>
    0x30000000 |
    ((DateTime.utc(jour.year, jour.month, jour.day).millisecondsSinceEpoch ~/
            Duration.millisecondsPerDay) &
        0x0fffffff);

/// Anniversaire : plage d'identifiants 0x40000000.
int idAnniversaire(String uid) => 0x40000000 | idRappel(uid);

/// Versets des [jours] prochains jours, à [heure] h (heure de Madagascar).
/// Programmés d'avance : ils arrivent même si l'app n'est pas ouverte.
List<RappelPrevu> versetsAProgrammer(
  DateTime maintenant, {
  int heure = 6,
  int jours = 21,
}) {
  final debut = dateSansHeure(maintenant);
  return [
    for (var i = 0; i <= jours; i++)
      if (tz.TZDateTime(
            madagascar,
            debut.year,
            debut.month,
            debut.day + i,
            heure,
          )
          case final quand when quand.isAfter(maintenant))
        () {
          final v = versetDuJour(DateTime(quand.year, quand.month, quand.day));
          return RappelPrevu(
            idVerset(DateTime(quand.year, quand.month, quand.day)),
            quand,
            '📖 Verset du jour',
            '« ${v.texte} » — ${v.reference}',
            'verset',
          );
        }(),
  ];
}

/// Anniversaires des [jours] prochains jours, le jour J à [heure] h.
/// [monUid] : la personne concernée reçoit un message personnel.
List<RappelPrevu> anniversairesAProgrammer(
  Iterable<Anniversaire> anniversaires,
  DateTime maintenant, {
  String? monUid,
  int heure = 8,
  int jours = 60,
}) {
  final limite = dateSansHeure(maintenant).add(Duration(days: jours));
  return [
    for (final (a, date) in anniversairesAVenir(anniversaires, maintenant))
      if (!date.isAfter(limite))
        if (tz.TZDateTime(madagascar, date.year, date.month, date.day, heure)
            case final quand when quand.isAfter(maintenant))
          a.uid == monUid
              ? RappelPrevu(
                  idAnniversaire(a.uid),
                  quand,
                  '🎉 Joyeux anniversaire, ${a.nom} !',
                  'Toute la chorale vous souhaite une très belle journée.',
                  'anniversaire',
                )
              : RappelPrevu(
                  idAnniversaire(a.uid),
                  quand,
                  '🎂 Anniversaire',
                  'Aujourd’hui, c’est l’anniversaire de ${a.nom} ! '
                      'Pensez à lui souhaiter.',
                  'anniversaire',
                ),
  ];
}

/// Rappels des répétitions, selon la réponse du membre ([reponses] :
/// repetitionId → 'present' | 'retard' | 'absent', absent si pas répondu).
///  - la veille à [heure] h (heure de Madagascar) : la question s'il n'a
///    pas répondu, « À demain » s'il vient, rien s'il est absent ;
///  - le jour même, 2 h avant le début (8h si l'heure est illisible) : la
///    question s'il n'a toujours pas répondu, sinon « C'est aujourd'hui ».
List<RappelPrevu> rappelsAProgrammer(
  List<Repetition> repetitions,
  DateTime maintenant, {
  int heure = 18,
  Map<String, String> reponses = const {},
}) {
  final prevus = <RappelPrevu>[];
  for (final rep in repetitions) {
    if (rep.statut == 'annulé') continue;
    final reponse = reponses[rep.id] ?? '';
    if (reponse == 'absent') continue;
    final repondu = reponse == 'present' || reponse == 'retard';
    final nom = nomEvenement(rep);
    final d = rep.date;

    final veille = tz.TZDateTime(madagascar, d.year, d.month, d.day - 1, heure);
    if (veille.isAfter(maintenant)) {
      prevus.add(
        repondu
            ? RappelPrevu(
                idRappel(rep.id),
                veille,
                'À demain ! ${rep.titre}',
                '${_detailsRep(rep, 'Demain')}. '
                    '${reponse == 'retard' ? 'Vous avez prévenu de votre retard.' : 'Merci d’avoir confirmé votre venue.'}',
                'rappel',
                rep.id,
              )
            : RappelPrevu(
                idRappel(rep.id),
                veille,
                'Serez-vous là demain ? 🎵',
                '${nom[0].toUpperCase()}${nom.substring(1)} : '
                    '${_detailsRep(rep, 'demain')}. Répondez ici.',
                'question',
                rep.id,
              ),
      );
    }

    final debut = lireHeure(rep.heure);
    final jourJ = debut == null
        ? tz.TZDateTime(madagascar, d.year, d.month, d.day, 8)
        : tz.TZDateTime(
            madagascar,
            d.year,
            d.month,
            d.day,
            debut.h,
            debut.m,
          ).subtract(const Duration(hours: 2));
    // Pas avant 6h du matin, ni le lendemain d'une répétition de minuit.
    final plancher = tz.TZDateTime(madagascar, d.year, d.month, d.day, 6);
    final quand = jourJ.isBefore(plancher) ? plancher : jourJ;
    if (quand.isAfter(maintenant)) {
      prevus.add(
        repondu
            ? RappelPrevu(
                idJourJ(rep.id),
                quand,
                'C’est aujourd’hui : ${rep.titre}',
                '${_detailsRep(rep, 'Aujourd’hui')}. À tout à l’heure !',
                'rappel',
                rep.id,
              )
            : RappelPrevu(
                idJourJ(rep.id),
                quand,
                'C’est aujourd’hui — serez-vous là ?',
                '${nom[0].toUpperCase()}${nom.substring(1)} : '
                    '${_detailsRep(rep, 'aujourd’hui')}. '
                    'Vous n’avez pas encore répondu.',
                'question',
                rep.id,
              ),
      );
    }
  }
  return prevus;
}

/// Répétitions ajoutées depuis la dernière synchronisation : à venir,
/// actives, et pas dans [connues].
List<Repetition> nouvellesASignaler(
  List<Repetition> repetitions,
  Set<String> connues,
  DateTime maintenant,
) {
  final aujourdhui = dateSansHeure(maintenant);
  return repetitions
      .where(
        (r) =>
            r.statut != 'annulé' &&
            !r.date.isBefore(aujourdhui) &&
            !connues.contains(r.id),
      )
      .toList()
    ..sort((a, b) => a.date.compareTo(b.date));
}

/// Répétitions à venir annulées qui n'ont pas encore été signalées.
List<Repetition> annulationsASignaler(
  List<Repetition> repetitions,
  Set<String> dejaSignalees,
  DateTime maintenant,
) {
  final aujourdhui = dateSansHeure(maintenant);
  return repetitions
      .where(
        (r) =>
            r.statut == 'annulé' &&
            !r.date.isBefore(aujourdhui) &&
            !dejaSignalees.contains(r.id),
      )
      .toList();
}

/// Boutons des notifications « question » : l'identifiant est la réponse
/// enregistrée.
const _boutonsReponse = [
  AndroidNotificationAction('present', 'Je viens'),
  AndroidNotificationAction('retard', 'En retard'),
  AndroidNotificationAction('absent', 'Absent'),
];

/// Appelé quand le membre touche un bouton d'une notification alors que
/// l'app est fermée (autre « isolate » : Firebase y est démarré à part).
@pragma('vm:entry-point')
void reponseNotificationArrierePlan(NotificationResponse reponse) async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await demarrerFirebase();
    final uid = await utilisateurConnecte();
    if (uid == null) return;
    await Rappels.traiterReponse(reponse);
    // Les rappels suivants tiennent compte de la nouvelle réponse.
    await synchroniserDepuisLaBase();
  } catch (e) {
    debugPrint('Réponse notification : $e');
  }
}

class Rappels {
  static final _plugin = FlutterLocalNotificationsPlugin();
  static bool _pret = false;
  static const _typesGeres = {'rappel', 'question', 'verset', 'anniversaire'};
  static const _cleAnnulations = 'annulations_signalees';
  static const _cleConnues = 'repetitions_connues';

  static const _details = NotificationDetails(
    android: AndroidNotificationDetails(
      'repetitions',
      'Répétitions',
      channelDescription: 'Rappels et annulations de répétitions',
      importance: Importance.high,
      priority: Priority.high,
    ),
  );

  static NotificationDetails _detailsQuestion(String corps) =>
      NotificationDetails(
        android: AndroidNotificationDetails(
          'repetitions',
          'Répétitions',
          channelDescription: 'Rappels et annulations de répétitions',
          importance: Importance.high,
          priority: Priority.high,
          styleInformation: BigTextStyleInformation(corps),
          actions: _boutonsReponse,
        ),
      );

  static const _detailsParType = {
    'rappel': _details,
    'verset': NotificationDetails(
      android: AndroidNotificationDetails(
        'verset',
        'Verset du jour',
        channelDescription: 'Un verset d’encouragement chaque matin',
      ),
    ),
    'anniversaire': NotificationDetails(
      android: AndroidNotificationDetails(
        'anniversaires',
        'Anniversaires',
        channelDescription: 'Anniversaires des membres de la chorale',
        importance: Importance.high,
        priority: Priority.high,
      ),
    ),
  };

  /// Seule l'app Android programme des notifications.
  static bool get supporte =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  /// [demanderPermission] : jamais en arrière-plan (pas d'écran pour
  /// afficher la demande).
  static Future<void> _initialiser({bool demanderPermission = true}) async {
    if (_pret) return;
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      ),
      onDidReceiveNotificationResponse: (r) async {
        await traiterReponse(r);
      },
      onDidReceiveBackgroundNotificationResponse:
          reponseNotificationArrierePlan,
    );
    if (demanderPermission) {
      // Android 13+ : demande l'autorisation d'afficher des notifications.
      await _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >()
          ?.requestNotificationsPermission();
    }
    _pret = true;
  }

  /// Un bouton Je viens / En retard / Absent a été touché : on enregistre
  /// la réponse, comme depuis l'app. (Toucher la notification elle-même
  /// ouvre simplement l'app.)
  static Future<void> traiterReponse(NotificationResponse r) async {
    final action = r.actionId;
    final repId = repetitionDuPayload(r.payload);
    if (repId == null || !intentionsMembre.contains(action)) return;
    try {
      await enregistrerIntention(repId, action!);
      if (action == 'absent') {
        // Plus rien à rappeler pour cette répétition.
        await _plugin.cancel(id: idJourJ(repId));
      }
    } catch (e) {
      debugPrint('Réponse notification : $e');
    }
  }

  /// Annule tous les rappels programmés (compte désactivé).
  static Future<void> toutAnnuler() async {
    if (!supporte) return;
    try {
      await _plugin.cancelAll();
      await arreterArrierePlan();
    } catch (e) {
      debugPrint('Rappels : $e');
    }
  }

  /// Aligne les notifications programmées sur la liste des répétitions et
  /// les réponses du membre. Les notifications sont un bonus : une erreur
  /// ici ne doit jamais empêcher d'utiliser l'app.
  static Future<void> synchroniser(
    List<Repetition> repetitions, {
    required bool alerterMembre,
    Map<String, String> reponses = const {},
    int heureRappel = 18,
    bool versetActif = true,
    int heureVerset = 6,
    List<Anniversaire> anniversaires = const [],
    String? monUid,
    bool arrierePlan = false,
  }) async {
    if (!supporte) return;
    try {
      await _initialiser(demanderPermission: !arrierePlan);
      final maintenant = DateTime.now();

      // 1. Notifications programmées : répétitions, verset du jour,
      //    anniversaires.
      final prevus = [
        ...rappelsAProgrammer(
          repetitions,
          maintenant,
          heure: heureRappel,
          reponses: reponses,
        ),
        if (versetActif) ...versetsAProgrammer(maintenant, heure: heureVerset),
        ...anniversairesAProgrammer(anniversaires, maintenant, monUid: monUid),
      ];
      final idsPrevus = prevus.map((r) => r.id).toSet();
      for (final attente in await _plugin.pendingNotificationRequests()) {
        if (_typesGeres.contains(typeDuPayload(attente.payload)) &&
            !idsPrevus.contains(attente.id)) {
          await _plugin.cancel(id: attente.id);
        }
      }
      for (final r in prevus) {
        await _plugin.zonedSchedule(
          id: r.id,
          scheduledDate: r.quand,
          notificationDetails: switch (r.type) {
            'question' => _detailsQuestion(r.corps),
            // Texte long : le verset entier s'affiche en dépliant.
            'verset' => NotificationDetails(
              android: AndroidNotificationDetails(
                'verset',
                'Verset du jour',
                channelDescription: 'Un verset d’encouragement chaque matin',
                styleInformation: BigTextStyleInformation(r.corps),
              ),
            ),
            _ => _detailsParType[r.type] ?? _details,
          },
          // Inexact : pas d'autorisation « alarmes exactes » à demander ;
          // Android peut décaler la notification de quelques minutes.
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          title: r.titre,
          body: r.corps,
          payload: r.payload,
        );
      }

      // 2. Annulations et nouvelles répétitions. Premier lancement : on
      //    mémorise l'existant sans le signaler (déjà visible dans l'app).
      final prefs = await SharedPreferences.getInstance();
      await prefs.reload(); // l'arrière-plan a pu écrire entre-temps
      final signalees = prefs.getStringList(_cleAnnulations);
      final annulees = annulationsASignaler(
        repetitions,
        (signalees ?? const []).toSet(),
        maintenant,
      );
      if (signalees != null && alerterMembre) {
        for (final rep in annulees) {
          await _plugin.show(
            id: idAnnulation(rep.id),
            title: 'Répétition annulée',
            body:
                '${rep.titre} du ${rep.date.day}/${rep.date.month}'
                '${rep.causeAnnulation.isNotEmpty ? ' : ${rep.causeAnnulation}' : ''}',
            notificationDetails: _details,
          );
        }
      }
      await prefs.setStringList(_cleAnnulations, [
        ...?signalees,
        ...annulees.map((r) => r.id),
      ]);

      final connues = prefs.getStringList(_cleConnues);
      final nouvelles = nouvellesASignaler(
        repetitions,
        (connues ?? const []).toSet(),
        maintenant,
      );
      if (connues != null && alerterMembre && nouvelles.isNotEmpty) {
        await _signalerNouvelles(nouvelles, reponses);
      }
      // On ne garde que les répétitions encore à venir.
      final aVenir = repetitions.map((r) => r.id).toSet();
      await prefs.setStringList(_cleConnues, [
        ...?connues?.where(aVenir.contains),
        ...nouvelles.map((r) => r.id),
      ]);
    } catch (e) {
      debugPrint('Rappels : $e');
    }
  }

  static Future<void> _signalerNouvelles(
    List<Repetition> nouvelles,
    Map<String, String> reponses,
  ) async {
    String date(Repetition r) => '${r.date.day}/${r.date.month}';
    if (nouvelles.length == 1) {
      final rep = nouvelles.single;
      final corps =
          '${rep.titre} le ${date(rep)}'
          '${rep.heure.isNotEmpty ? ' à ${rep.heure}' : ''}'
          '${rep.lieu.isNotEmpty ? ' — ${rep.lieu}' : ''}. Serez-vous là ?';
      final repondu = reponses.containsKey(rep.id);
      await _plugin.show(
        id: idNouvelles,
        title: 'Nouveau : ${rep.titre}',
        body: corps,
        payload: repondu ? null : 'question|${rep.id}',
        notificationDetails: repondu ? _details : _detailsQuestion(corps),
      );
    } else {
      await _plugin.show(
        id: idNouvelles,
        title: '${nouvelles.length} nouvelles répétitions',
        body:
            '${nouvelles.map(date).join(', ')}. '
            'Ouvrez l’app pour dire si vous venez.',
        notificationDetails: _details,
      );
    }
  }
}

/// Écoute les répétitions, les réponses du membre et les paramètres tant
/// qu'il est connecté, et tient les notifications à jour. Programme aussi
/// la vérification en arrière-plan.
class RappelsSync extends StatefulWidget {
  final String role;
  final Widget child;

  const RappelsSync({super.key, required this.role, required this.child});

  @override
  State<RappelsSync> createState() => _RappelsSyncState();
}

class _RappelsSyncState extends State<RappelsSync> {
  final _abonnements = <StreamSubscription<Object?>>[];
  List<Repetition>? _repetitions;
  Map<String, String>? _reponses;
  ParametresChorale _parametres = ParametresChorale.defaut;
  List<Anniversaire> _anniversaires = const [];

  @override
  void initState() {
    super.initState();
    if (!Rappels.supporte) return;
    final uid = FirebaseAuth.instance.currentUser?.uid;
    demarrerArrierePlan();
    _abonnements
      ..add(
        FirebaseFirestore.instance
            .collection('repetitions')
            .where(
              'date',
              isGreaterThanOrEqualTo: Timestamp.fromDate(
                dateSansHeure(DateTime.now()),
              ),
            )
            .snapshots()
            .listen((snap) {
              _repetitions = snap.docs.map(Repetition.fromFirestore).toList();
              _synchroniser();
            }),
      )
      // Une réponse (dans l'app ou depuis une notification) change les
      // rappels suivants.
      ..add(
        FirebaseFirestore.instance
            .collection('presences')
            .where('userId', isEqualTo: uid)
            .snapshots()
            .handleError((_) {})
            .listen((snap) {
              _reponses = reponsesDepuis(snap.docs.map((d) => d.data()));
              _synchroniser();
            }),
      )
      // Changer une heure dans les paramètres reprogramme tout.
      ..add(
        ParametresChorale.ecouter().listen((p) {
          _parametres = p;
          _synchroniser();
        }),
      )
      ..add(
        ecouterAnniversaires().handleError((_) {}).listen((liste) {
          _anniversaires = liste;
          _synchroniser();
        }),
      );
  }

  void _synchroniser() {
    final reps = _repetitions;
    // On attend les réponses : sinon une question partirait pour une
    // répétition à laquelle le membre a déjà répondu.
    final reponses = _reponses;
    if (reps == null || reponses == null) return;
    Rappels.synchroniser(
      reps,
      // Le chef annule et ajoute lui-même : inutile de l'alerter.
      alerterMembre: widget.role != 'chef',
      reponses: reponses,
      heureRappel: _parametres.heureRappel,
      versetActif: _parametres.versetActif,
      heureVerset: _parametres.heureVerset,
      anniversaires: _anniversaires,
      monUid: FirebaseAuth.instance.currentUser?.uid,
    );
  }

  @override
  void dispose() {
    for (final a in _abonnements) {
      a.cancel();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// repetitionId → réponse du membre, depuis ses fiches `presences`.
Map<String, String> reponsesDepuis(Iterable<Map<String, dynamic>> presences) =>
    {
      for (final d in presences)
        if (d['repetitionId'] case final String id)
          if (intentionDe(d) case final String r when r.isNotEmpty) id: r,
    };
