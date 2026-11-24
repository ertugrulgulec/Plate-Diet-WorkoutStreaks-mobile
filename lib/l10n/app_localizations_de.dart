// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for German (`de`).
class AppLocalizationsDe extends AppLocalizations {
  AppLocalizationsDe([String locale = 'de']) : super(locale);

  @override
  String get appTitle => 'Plate';

  @override
  String get dontBreak => 'Halte deine Serie!';

  @override
  String get diet => 'Diät';

  @override
  String get workout => 'Training';

  @override
  String get dietButton => 'DIÄT';

  @override
  String get workoutButton => 'TRAINING';

  @override
  String get today => 'HEUTE';

  @override
  String dayN(int n) {
    return 'Tag $n';
  }

  @override
  String daysCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Tage',
      one: '1 Tag',
    );
    return '$_temp0';
  }

  @override
  String greatMsg(String habit, String days) {
    return 'Super! $habit-Serie: $days';
  }

  @override
  String perfectMsg(String habit, String days) {
    return 'Perfekter Tag! $habit-Serie: $days';
  }

  @override
  String get undoTitle => 'Haken entfernen?';

  @override
  String undoBody(String habit) {
    return 'Der heutige Haken wird entfernt: $habit';
  }

  @override
  String get cancel => 'Abbrechen';

  @override
  String get undo => 'Entfernen';

  @override
  String get holdToUndo => 'Graue Taste lange drücken zum Rückgängigmachen';

  @override
  String dayLocked(int n, String date) {
    return 'Tag $n ($date) ist noch nicht da';
  }

  @override
  String daySummary(int n, String date) {
    return 'Tag $n ($date)';
  }

  @override
  String get hevyTitle => 'Hevy-Verbindung';

  @override
  String get hevyInfo =>
      'In Hevy erfasste Trainings werden hier automatisch abgehakt. Erfordert Hevy Pro: Erstelle unter developers.hevy.com/api-key einen persönlichen API-Schlüssel und füge ihn unten ein.';

  @override
  String get apiKey => 'API-Schlüssel';

  @override
  String get connect => 'VERBINDEN';

  @override
  String get disconnect => 'Trennen';

  @override
  String get syncNow => 'JETZT SYNCHRONISIEREN';

  @override
  String get connected => 'Verbunden';

  @override
  String get notConnected => 'Nicht verbunden';

  @override
  String get invalidKey => 'Ungültiger API-Schlüssel';

  @override
  String get syncError => 'Hevy nicht erreichbar. Prüfe deine Verbindung.';

  @override
  String syncAdded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Hevy: $count Trainingstage hinzugefügt',
      one: 'Hevy: 1 Trainingstag hinzugefügt',
      zero: 'Hevy: keine neuen Trainingstage',
    );
    return '$_temp0';
  }

  @override
  String lastSync(String time) {
    return 'Zuletzt synchronisiert: $time';
  }

  @override
  String get loginTagline =>
      'Hake Diät und Training jeden Tag ab. Halte deine Serie!';

  @override
  String get continueWithGoogle => 'MIT GOOGLE FORTFAHREN';

  @override
  String get continueWithoutLogin => 'Ohne Anmeldung fortfahren';

  @override
  String get signInFailed =>
      'Anmeldung fehlgeschlagen. Prüfe deine Verbindung und versuche es erneut.';

  @override
  String get settings => 'Einstellungen';

  @override
  String get signIn => 'MIT GOOGLE ANMELDEN';

  @override
  String get signOut => 'Abmelden';

  @override
  String get signOutTitle => 'Abmelden?';

  @override
  String get signOutBody =>
      'Deine Haken bleiben in deinem Google-Konto gespeichert und werden von diesem Telefon entfernt. Melde dich wieder an, um sie zurückzuholen.';

  @override
  String get backupOn => 'In deinem Google-Konto gesichert';

  @override
  String get backupOff =>
      'Nicht angemeldet: Deine Haken sind nur auf diesem Telefon';
}
