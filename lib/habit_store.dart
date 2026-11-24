import 'package:shared_preferences/shared_preferences.dart';

/// Takip edilen alışkanlıklar.
enum Habit {
  diet('diyet_gunleri', '🥗'),
  workout('antrenman_gunleri', '💪');

  const Habit(this.storageKey, this.emoji);
  final String storageKey;
  final String emoji;
}

/// Tarihi saat bilgisi olmadan "yyyy-MM-dd" anahtarına çevirir.
String dayKey(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-'
    '${d.month.toString().padLeft(2, '0')}-'
    '${d.day.toString().padLeft(2, '0')}';

DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

/// İki tarih arasındaki gün farkı (yaz saatinden etkilenmez).
int daysBetween(DateTime from, DateTime to) =>
    DateTime.utc(to.year, to.month, to.day)
        .difference(DateTime.utc(from.year, from.month, from.day))
        .inDays;

/// Güncel seri: bugün işaretliyse bugünden, değilse dünden geriye doğru
/// kesintisiz işaretli gün sayısı (bugün henüz işaretlenmediyse seri bozulmaz).
int currentStreak(Set<String> days, DateTime today) {
  var cursor = dateOnly(today);
  if (!days.contains(dayKey(cursor))) {
    cursor = cursor.subtract(const Duration(days: 1));
  }
  var count = 0;
  while (days.contains(dayKey(cursor))) {
    count++;
    cursor = DateTime(cursor.year, cursor.month, cursor.day - 1);
  }
  return count;
}

/// Tüm zamanların en uzun serisi.
int bestStreak(Set<String> days) {
  if (days.isEmpty) return 0;
  final sorted = days.map(DateTime.parse).toList()..sort();
  var best = 1, run = 1;
  for (var i = 1; i < sorted.length; i++) {
    final expected = DateTime(
        sorted[i - 1].year, sorted[i - 1].month, sorted[i - 1].day + 1);
    run = sorted[i] == expected ? run + 1 : 1;
    if (run > best) best = run;
  }
  return best;
}

/// İşaretlenen günleri cihazda saklar.
class HabitStore {
  HabitStore(this._prefs);
  final SharedPreferences _prefs;

  static Future<HabitStore> load() async =>
      HabitStore(await SharedPreferences.getInstance());

  static const _startKey = 'baslangic_gunu';

  /// İlk açılışta yolun başlangıç gününü kaydeder.
  Future<void> ensureStartDate(DateTime today) async {
    if (!_prefs.containsKey(_startKey)) {
      await _prefs.setString(_startKey, dayKey(today));
    }
  }

  /// Yolun ilk günü: kayıtlı başlangıç ya da en eski işaretli gün.
  DateTime startDate(DateTime today) {
    final saved = _prefs.getString(_startKey);
    var start = saved != null ? DateTime.parse(saved) : dateOnly(today);
    for (final h in Habit.values) {
      for (final d in days(h)) {
        final p = DateTime.parse(d);
        if (p.isBefore(start)) start = p;
      }
    }
    return start;
  }

  Set<String> days(Habit h) =>
      (_prefs.getStringList(h.storageKey) ?? const []).toSet();

  bool isDone(Habit h, DateTime day) => days(h).contains(dayKey(day));

  /// Günü işaretler. Aynı gün ikinci kez işaretlenemez; false döner.
  Future<bool> markDone(Habit h, DateTime day) async {
    final set = days(h);
    if (!set.add(dayKey(day))) return false;
    await _prefs.setStringList(h.storageKey, set.toList()..sort());
    onChanged?.call();
    return true;
  }

  /// Yanlışlıkla atılan tiki geri almak için.
  Future<void> unmark(Habit h, DateTime day) async {
    final set = days(h)..remove(dayKey(day));
    await _prefs.setStringList(h.storageKey, set.toList()..sort());
    onChanged?.call();
  }

  // ---- Bulut yedekleme ----

  /// Tikler değişince çağrılır (bulut yedeklemesi bağlar).
  void Function()? onChanged;

  static const _skipKey = 'giris_atlandi';

  /// Kullanıcı giriş ekranında "giriş yapmadan devam et" dedi mi?
  bool get loginSkipped => _prefs.getBool(_skipKey) ?? false;
  Future<void> setLoginSkipped(bool v) => _prefs.setBool(_skipKey, v);

  /// Buluta yazılacak veri.
  Map<String, Object?> exportData() => {
        for (final h in Habit.values) h.name: days(h).toList()..sort(),
        'start': _prefs.getString(_startKey),
      };

  /// Buluttaki veriyi yereldekiyle birleştirir (her iki taraftaki günler
  /// korunur, başlangıç günü daha eski olan alınır). Yerel değiştiyse true.
  Future<bool> mergeFrom(Map<String, dynamic> remote) async {
    var changed = false;
    final valid = RegExp(r'^\d{4}-\d{2}-\d{2}$');
    for (final h in Habit.values) {
      final incoming = (remote[h.name] as List?)
              ?.map((e) => e.toString())
              .where(valid.hasMatch) ??
          const <String>[];
      final set = days(h);
      final before = set.length;
      set.addAll(incoming);
      if (set.length != before) {
        await _prefs.setStringList(h.storageKey, set.toList()..sort());
        changed = true;
      }
    }
    final rs = remote['start']?.toString();
    final ls = _prefs.getString(_startKey);
    if (rs != null && valid.hasMatch(rs) && (ls == null || rs.compareTo(ls) < 0)) {
      await _prefs.setString(_startKey, rs);
      changed = true;
    }
    return changed;
  }

  /// Çıkış yapınca bu telefondaki tikleri siler (veriler hesapta kalır).
  Future<void> clearAll() async {
    for (final h in Habit.values) {
      await _prefs.remove(h.storageKey);
    }
    await _prefs.remove(_startKey);
    await _prefs.remove(_skipKey);
  }
}
