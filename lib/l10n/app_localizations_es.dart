// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Spanish Castilian (`es`).
class AppLocalizationsEs extends AppLocalizations {
  AppLocalizationsEs([String locale = 'es']) : super(locale);

  @override
  String get appTitle => 'Plate';

  @override
  String get dontBreak => '¡No rompas la racha!';

  @override
  String get diet => 'Dieta';

  @override
  String get workout => 'Entreno';

  @override
  String get dietButton => 'DIETA';

  @override
  String get workoutButton => 'ENTRENO';

  @override
  String get today => 'HOY';

  @override
  String dayN(int n) {
    return 'Día $n';
  }

  @override
  String daysCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count días',
      one: '1 día',
    );
    return '$_temp0';
  }

  @override
  String greatMsg(String habit, String days) {
    return '¡Genial! Racha de $habit: $days';
  }

  @override
  String perfectMsg(String habit, String days) {
    return '¡Día perfecto! Racha de $habit: $days';
  }

  @override
  String get undoTitle => '¿Deshacer marca?';

  @override
  String undoBody(String habit) {
    return 'Se quitará la marca de hoy: $habit';
  }

  @override
  String get cancel => 'Cancelar';

  @override
  String get undo => 'Deshacer';

  @override
  String get holdToUndo => 'Mantén pulsado un botón gris para deshacer';

  @override
  String dayLocked(int n, String date) {
    return 'El día $n ($date) aún no ha llegado';
  }

  @override
  String daySummary(int n, String date) {
    return 'Día $n ($date)';
  }

  @override
  String get hevyTitle => 'Conexión con Hevy';

  @override
  String get hevyInfo =>
      'Los entrenos que registres en Hevy se marcan aquí automáticamente. Requiere Hevy Pro: crea una clave API personal en developers.hevy.com/api-key y pégala abajo.';

  @override
  String get apiKey => 'Clave API';

  @override
  String get connect => 'CONECTAR';

  @override
  String get disconnect => 'Desconectar';

  @override
  String get syncNow => 'SINCRONIZAR';

  @override
  String get connected => 'Conectado';

  @override
  String get notConnected => 'No conectado';

  @override
  String get invalidKey => 'Clave API no válida';

  @override
  String get syncError => 'No se pudo contactar con Hevy. Revisa tu conexión.';

  @override
  String syncAdded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Hevy: $count días de entreno añadidos',
      one: 'Hevy: 1 día de entreno añadido',
      zero: 'Hevy: no hay días nuevos',
    );
    return '$_temp0';
  }

  @override
  String lastSync(String time) {
    return 'Última sincronización: $time';
  }

  @override
  String get loginTagline =>
      'Marca tu dieta y tu entreno cada día. ¡Mantén la racha!';

  @override
  String get continueWithGoogle => 'CONTINUAR CON GOOGLE';

  @override
  String get continueWithoutLogin => 'Continuar sin iniciar sesión';

  @override
  String get signInFailed =>
      'No se pudo iniciar sesión. Revisa tu conexión e inténtalo de nuevo.';

  @override
  String get settings => 'Ajustes';

  @override
  String get signIn => 'INICIAR SESIÓN CON GOOGLE';

  @override
  String get signOut => 'Cerrar sesión';

  @override
  String get signOutTitle => '¿Cerrar sesión?';

  @override
  String get signOutBody =>
      'Tus marcas quedan guardadas en tu cuenta de Google y se borrarán de este teléfono. Inicia sesión de nuevo para recuperarlas.';

  @override
  String get backupOn => 'Copia de seguridad en tu cuenta de Google';

  @override
  String get backupOff => 'Sin sesión: tus marcas solo están en este teléfono';
}
