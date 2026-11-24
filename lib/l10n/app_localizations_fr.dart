// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for French (`fr`).
class AppLocalizationsFr extends AppLocalizations {
  AppLocalizationsFr([String locale = 'fr']) : super(locale);

  @override
  String get appTitle => 'Plate';

  @override
  String get dontBreak => 'Ne casse pas ta série !';

  @override
  String get diet => 'Régime';

  @override
  String get workout => 'Sport';

  @override
  String get dietButton => 'RÉGIME';

  @override
  String get workoutButton => 'SPORT';

  @override
  String get today => 'AUJOURD\'HUI';

  @override
  String dayN(int n) {
    return 'Jour $n';
  }

  @override
  String daysCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count jours',
      one: '1 jour',
    );
    return '$_temp0';
  }

  @override
  String greatMsg(String habit, String days) {
    return 'Bravo ! Série $habit : $days';
  }

  @override
  String perfectMsg(String habit, String days) {
    return 'Journée parfaite ! Série $habit : $days';
  }

  @override
  String get undoTitle => 'Annuler la coche ?';

  @override
  String undoBody(String habit) {
    return 'La coche du jour sera retirée : $habit';
  }

  @override
  String get cancel => 'Annuler';

  @override
  String get undo => 'Retirer';

  @override
  String get holdToUndo => 'Appui long sur un bouton gris pour annuler';

  @override
  String dayLocked(int n, String date) {
    return 'Le jour $n ($date) n\'est pas encore arrivé';
  }

  @override
  String daySummary(int n, String date) {
    return 'Jour $n ($date)';
  }

  @override
  String get hevyTitle => 'Connexion Hevy';

  @override
  String get hevyInfo =>
      'Les séances enregistrées dans Hevy sont cochées ici automatiquement. Nécessite Hevy Pro : crée une clé API personnelle sur developers.hevy.com/api-key et colle-la ci-dessous.';

  @override
  String get apiKey => 'Clé API';

  @override
  String get connect => 'CONNECTER';

  @override
  String get disconnect => 'Déconnecter';

  @override
  String get syncNow => 'SYNCHRONISER';

  @override
  String get connected => 'Connecté';

  @override
  String get notConnected => 'Non connecté';

  @override
  String get invalidKey => 'Clé API invalide';

  @override
  String get syncError => 'Impossible de joindre Hevy. Vérifie ta connexion.';

  @override
  String syncAdded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Hevy : $count jours de sport ajoutés',
      one: 'Hevy : 1 jour de sport ajouté',
      zero: 'Hevy : aucun nouveau jour',
    );
    return '$_temp0';
  }

  @override
  String lastSync(String time) {
    return 'Dernière synchro : $time';
  }

  @override
  String get loginTagline =>
      'Coche ton régime et ton sport chaque jour. Garde ta série !';

  @override
  String get continueWithGoogle => 'CONTINUER AVEC GOOGLE';

  @override
  String get continueWithoutLogin => 'Continuer sans se connecter';

  @override
  String get signInFailed =>
      'Connexion impossible. Vérifie ta connexion et réessaie.';

  @override
  String get settings => 'Réglages';

  @override
  String get signIn => 'SE CONNECTER AVEC GOOGLE';

  @override
  String get signOut => 'Se déconnecter';

  @override
  String get signOutTitle => 'Se déconnecter ?';

  @override
  String get signOutBody =>
      'Tes coches restent enregistrées dans ton compte Google et seront retirées de ce téléphone. Reconnecte-toi pour les récupérer.';

  @override
  String get backupOn => 'Sauvegardé dans ton compte Google';

  @override
  String get backupOff =>
      'Non connecté : tes coches sont seulement sur ce téléphone';
}
