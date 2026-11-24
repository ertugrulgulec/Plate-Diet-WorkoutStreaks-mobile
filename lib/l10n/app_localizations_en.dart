// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Plate';

  @override
  String get dontBreak => 'Don\'t break the streak!';

  @override
  String get diet => 'Diet';

  @override
  String get workout => 'Workout';

  @override
  String get dietButton => 'DIET';

  @override
  String get workoutButton => 'WORKOUT';

  @override
  String get today => 'TODAY';

  @override
  String dayN(int n) {
    return 'Day $n';
  }

  @override
  String daysCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days',
      one: '1 day',
    );
    return '$_temp0';
  }

  @override
  String greatMsg(String habit, String days) {
    return 'Great! $habit streak: $days';
  }

  @override
  String perfectMsg(String habit, String days) {
    return 'Perfect day! $habit streak: $days';
  }

  @override
  String get undoTitle => 'Undo check?';

  @override
  String undoBody(String habit) {
    return 'Today\'s check will be removed: $habit';
  }

  @override
  String get cancel => 'Cancel';

  @override
  String get undo => 'Undo';

  @override
  String get holdToUndo => 'Long-press a grey button to undo';

  @override
  String dayLocked(int n, String date) {
    return 'Day $n ($date) hasn\'t come yet';
  }

  @override
  String daySummary(int n, String date) {
    return 'Day $n ($date)';
  }

  @override
  String get hevyTitle => 'Hevy connection';

  @override
  String get hevyInfo =>
      'Workouts you log in Hevy are checked here automatically. Requires Hevy Pro: create a personal API key at developers.hevy.com/api-key and paste it below.';

  @override
  String get apiKey => 'API key';

  @override
  String get connect => 'CONNECT';

  @override
  String get disconnect => 'Disconnect';

  @override
  String get syncNow => 'SYNC NOW';

  @override
  String get connected => 'Connected';

  @override
  String get notConnected => 'Not connected';

  @override
  String get invalidKey => 'Invalid API key';

  @override
  String get syncError => 'Couldn\'t reach Hevy. Check your connection.';

  @override
  String syncAdded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Hevy: $count workout days added',
      one: 'Hevy: 1 workout day added',
      zero: 'Hevy: no new workout days',
    );
    return '$_temp0';
  }

  @override
  String lastSync(String time) {
    return 'Last sync: $time';
  }

  @override
  String get loginTagline =>
      'Tick your diet and workout every day. Keep the streak alive!';

  @override
  String get continueWithGoogle => 'CONTINUE WITH GOOGLE';

  @override
  String get continueWithoutLogin => 'Continue without signing in';

  @override
  String get signInFailed =>
      'Sign-in failed. Check your connection and try again.';

  @override
  String get settings => 'Settings';

  @override
  String get signIn => 'SIGN IN WITH GOOGLE';

  @override
  String get signOut => 'Sign out';

  @override
  String get signOutTitle => 'Sign out?';

  @override
  String get signOutBody =>
      'Your checks are saved to your Google account and will be removed from this phone. Sign in again to get them back.';

  @override
  String get backupOn => 'Backed up to your Google account';

  @override
  String get backupOff => 'Not signed in: your checks are only on this phone';
}
