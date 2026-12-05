import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:image_picker/image_picker.dart';
import 'anniversaires.dart';
import 'photos.dart';
import 'theme.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _nomController = TextEditingController();
  final _newPasswordController = TextEditingController();
  final _currentPasswordController = TextEditingController();
  bool _obscureNewPassword = true;
  bool _obscureCurrentPassword = true;
  bool _isLoading = false;
  String? _photoBase64;

  /// Photo déjà enregistrée (collection `photos`).
  Uint8List? _photoExistante;
  bool _dataLoaded = false;

  /// Anniversaire (collection `anniversaires`), chargé à l'ouverture.
  int? _jourNaissance;
  int? _moisNaissance;
  bool _anniversaireModifie = false;

  @override
  void initState() {
    super.initState();
    lirePhoto(FirebaseAuth.instance.currentUser!.uid).then((p) {
      if (mounted && p != null) setState(() => _photoExistante = p);
    });
    lireAnniversaire(FirebaseAuth.instance.currentUser!.uid)
        .then((a) {
          if (mounted && a != null && !_anniversaireModifie) {
            setState(() {
              _jourNaissance = a.jour;
              _moisNaissance = a.mois;
            });
          }
        })
        .catchError((_) {});
  }

  @override
  void dispose() {
    _nomController.dispose();
    _newPasswordController.dispose();
    _currentPasswordController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 300,
      maxHeight: 300,
      imageQuality: 60,
    );

    if (pickedFile != null) {
      final bytes = await pickedFile.readAsBytes();
      setState(() {
        _photoBase64 = base64Encode(bytes);
      });
    }
  }

  Future<void> _saveProfile() async {
    setState(() => _isLoading = true);

    try {
      final uid = FirebaseAuth.instance.currentUser!.uid;
      final updateData = <String, dynamic>{'Nom': _nomController.text.trim()};

      if (_photoBase64 != null) {
        await enregistrerPhoto(uid, _photoBase64!);
        // Ancien emplacement (sur la fiche) : vidé, la fiche reste légère.
        updateData[champPhotoAncien] = FieldValue.delete();
      }

      await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .update(updateData);

      // Anniversaire (et nom affiché dans la liste des anniversaires).
      if (_anniversaireModifie || _jourNaissance != null) {
        await enregistrerAnniversaire(
          uid,
          _nomController.text.trim(),
          _jourNaissance,
          _moisNaissance,
        );
      }

      // Changement de mot de passe si rempli
      if (_newPasswordController.text.isNotEmpty) {
        if (_currentPasswordController.text.isEmpty) {
          throw Exception('Entre ton mot de passe actuel pour confirmer.');
        }

        final user = FirebaseAuth.instance.currentUser!;
        final cred = EmailAuthProvider.credential(
          email: user.email!,
          password: _currentPasswordController.text,
        );

        await user.reauthenticateWithCredential(cred);
        await user.updatePassword(_newPasswordController.text);
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Profil mis à jour avec succès !'),
            backgroundColor: Colors.green,
          ),
        );
        Navigator.pop(context);
      }
    } on FirebaseAuthException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(switch (e.code) {
              'wrong-password' ||
              'invalid-credential' => 'Mot de passe actuel incorrect.',
              'requires-recent-login' =>
                'Par sécurité, déconnectez-vous puis reconnectez-vous '
                    'avant de changer ce paramètre.',
              'network-request-failed' => 'Pas de connexion internet.',
              'weak-password' => 'Nouveau mot de passe trop faible.',
              _ => 'Erreur : ${e.message}',
            }),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              e is FirebaseException && e.code == 'permission-denied'
                  ? 'Enregistrement refusé par les règles de sécurité '
                        'Firebase. Prévenez le chef.'
                  : e is FirebaseException && e.code == 'unavailable'
                  ? 'Pas de connexion internet.'
                  : e.toString().replaceAll('Exception: ', ''),
            ),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser!.uid;

    return Scaffold(
      appBar: AppBar(title: const Text('Mon profil')),
      body: StreamBuilder<DocumentSnapshot>(
        stream: FirebaseFirestore.instance
            .collection('users')
            .doc(uid)
            .snapshots(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final data = snapshot.data!.data() as Map<String, dynamic>?;

          // Pré-remplit les champs une seule fois
          if (!_dataLoaded && data != null) {
            _nomController.text = data['Nom'] ?? '';
            _dataLoaded = true;
          }

          final photo =
              decoderPhoto(_photoBase64) ??
              decoderPhoto(data?[champPhotoAncien]) ??
              _photoExistante;

          return SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                // Photo de profil
                GestureDetector(
                  onTap: _pickImage,
                  child: Stack(
                    children: [
                      CircleAvatar(
                        radius: 60,
                        backgroundColor: CouleursChorale.lavandeFonce,
                        backgroundImage: photo == null
                            ? null
                            : MemoryImage(photo),
                        child: photo == null
                            ? const Icon(
                                Icons.person,
                                size: 60,
                                color: CouleursChorale.aubergine,
                              )
                            : null,
                      ),
                      Positioned(
                        bottom: 0,
                        right: 0,
                        child: Container(
                          padding: const EdgeInsets.all(6),
                          decoration: const BoxDecoration(
                            color: CouleursChorale.aubergine,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.camera_alt,
                            color: Colors.white,
                            size: 18,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Touchez la photo pour la changer',
                  style: TextStyle(color: Colors.grey, fontSize: 12),
                ),
                const SizedBox(height: 32),

                TextField(
                  controller: _nomController,
                  decoration: const InputDecoration(
                    labelText: 'Nom complet',
                    prefixIcon: Icon(Icons.person_outline),
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                ChampAnniversaire(
                  jour: _jourNaissance,
                  mois: _moisNaissance,
                  onChange: (jour, mois) => setState(() {
                    _jourNaissance = jour;
                    _moisNaissance = mois;
                    _anniversaireModifie = true;
                  }),
                ),
                const SizedBox(height: 12),

                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 16,
                  ),
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.grey.shade400),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.email_outlined, color: Colors.grey),
                      const SizedBox(width: 12),
                      Text(
                        data?['email'] ?? '',
                        style: const TextStyle(color: Colors.grey),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 32),
                const Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Changer le mot de passe (optionnel)',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
                const SizedBox(height: 12),

                TextField(
                  controller: _currentPasswordController,
                  obscureText: _obscureCurrentPassword,
                  decoration: InputDecoration(
                    labelText: 'Mot de passe actuel',
                    prefixIcon: const Icon(Icons.lock_outlined),
                    border: const OutlineInputBorder(),
                    suffixIcon: IconButton(
                      icon: Icon(
                        _obscureCurrentPassword
                            ? Icons.visibility_off
                            : Icons.visibility,
                      ),
                      onPressed: () => setState(
                        () =>
                            _obscureCurrentPassword = !_obscureCurrentPassword,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),

                TextField(
                  controller: _newPasswordController,
                  obscureText: _obscureNewPassword,
                  decoration: InputDecoration(
                    labelText: 'Nouveau mot de passe',
                    prefixIcon: const Icon(Icons.lock_outline),
                    border: const OutlineInputBorder(),
                    suffixIcon: IconButton(
                      icon: Icon(
                        _obscureNewPassword
                            ? Icons.visibility_off
                            : Icons.visibility,
                      ),
                      onPressed: () => setState(
                        () => _obscureNewPassword = !_obscureNewPassword,
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 32),
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    onPressed: _isLoading ? null : _saveProfile,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: CouleursChorale.aubergine,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    child: _isLoading
                        ? const CircularProgressIndicator(color: Colors.white)
                        : const Text(
                            'Enregistrer',
                            style: TextStyle(fontSize: 16),
                          ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
