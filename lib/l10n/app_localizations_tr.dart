// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Turkish (`tr`).
class AppLocalizationsTr extends AppLocalizations {
  AppLocalizationsTr([String locale = 'tr']) : super(locale);

  @override
  String get appTitle => 'Plate';

  @override
  String get dontBreak => 'Seriyi bozma!';

  @override
  String get diet => 'Diyet';

  @override
  String get workout => 'Antrenman';

  @override
  String get dietButton => 'DİYET';

  @override
  String get workoutButton => 'ANTRENMAN';

  @override
  String get today => 'BUGÜN';

  @override
  String dayN(int n) {
    return 'Gün $n';
  }

  @override
  String daysCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count gün',
      one: '1 gün',
    );
    return '$_temp0';
  }

  @override
  String greatMsg(String habit, String days) {
    return 'Harika! $habit serin $days';
  }

  @override
  String perfectMsg(String habit, String days) {
    return 'Mükemmel gün! $habit serin $days';
  }

  @override
  String get undoTitle => 'Tiki geri al?';

  @override
  String undoBody(String habit) {
    return 'Bugünkü tik kaldırılacak: $habit';
  }

  @override
  String get cancel => 'Vazgeç';

  @override
  String get undo => 'Geri al';

  @override
  String get holdToUndo => 'Geri almak için gri butona basılı tut';

  @override
  String dayLocked(int n, String date) {
    return 'Gün $n ($date) henüz gelmedi';
  }

  @override
  String daySummary(int n, String date) {
    return 'Gün $n ($date)';
  }

  @override
  String get hevyTitle => 'Hevy bağlantısı';

  @override
  String get hevyInfo =>
      'Hevy\'de kaydettiğin antrenmanlar burada otomatik olarak işaretlenir. Hevy Pro gerekir: developers.hevy.com/api-key adresinden kişisel API anahtarı oluştur ve aşağıya yapıştır.';

  @override
  String get apiKey => 'API anahtarı';

  @override
  String get connect => 'BAĞLAN';

  @override
  String get disconnect => 'Bağlantıyı kes';

  @override
  String get syncNow => 'ŞİMDİ EŞİTLE';

  @override
  String get connected => 'Bağlı';

  @override
  String get notConnected => 'Bağlı değil';

  @override
  String get invalidKey => 'Geçersiz API anahtarı';

  @override
  String get syncError =>
      'Hevy\'ye ulaşılamadı. İnternet bağlantını kontrol et.';

  @override
  String syncAdded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Hevy: $count antrenman günü eklendi',
      zero: 'Hevy: yeni antrenman günü yok',
    );
    return '$_temp0';
  }

  @override
  String lastSync(String time) {
    return 'Son eşitleme: $time';
  }

  @override
  String get loginTagline =>
      'Diyetini ve antrenmanını her gün işaretle. Seriyi bozma!';

  @override
  String get continueWithGoogle => 'GOOGLE İLE DEVAM ET';

  @override
  String get continueWithoutLogin => 'Giriş yapmadan devam et';

  @override
  String get signInFailed =>
      'Giriş yapılamadı. İnternet bağlantını kontrol edip tekrar dene.';

  @override
  String get settings => 'Ayarlar';

  @override
  String get signIn => 'GOOGLE İLE GİRİŞ YAP';

  @override
  String get signOut => 'Çıkış yap';

  @override
  String get signOutTitle => 'Çıkış yapılsın mı?';

  @override
  String get signOutBody =>
      'Tiklerin Google hesabında kayıtlı kalır, bu telefondan silinir. Tekrar giriş yapınca geri gelir.';

  @override
  String get backupOn => 'Google hesabına yedekleniyor';

  @override
  String get backupOff => 'Giriş yapmadın: tiklerin sadece bu telefonda';
}
