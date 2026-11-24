import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import 'auth.dart';
import 'chunky_button.dart';
import 'fox_logo.dart';
import 'habit_store.dart';
import 'hevy_settings.dart';
import 'hevy_sync.dart';
import 'l10n/app_localizations.dart';
import 'path_map.dart';
import 'settings_sheet.dart';
import 'theme.dart';

String habitTitle(AppLocalizations l, Habit h) =>
    h == Habit.diet ? l.diet : l.workout;

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    required this.store,
    required this.hevy,
    required this.now,
    this.user,
    this.onSignIn,
    this.onSignOut,
  });

  final HabitStore store;
  final HevySync hevy;
  final DateTime Function() now;

  /// Giriş yapılmadıysa null.
  final AppUser? user;
  final Future<bool> Function()? onSignIn;
  final Future<void> Function()? onSignOut;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with WidgetsBindingObserver {
  late DateTime _today;
  bool _syncing = false;

  @override
  void initState() {
    super.initState();
    _today = dateOnly(widget.now());
    widget.store.ensureStartDate(_today);
    WidgetsBinding.instance.addObserver(this);
    _autoSync();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  // Uygulamaya geri dönüldüğünde günü yenile ve Hevy'yi eşitle.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      setState(() => _today = dateOnly(widget.now()));
      _autoSync();
    }
  }

  /// Hevy bağlıysa sessizce eşitler; yalnızca yeni gün eklenirse bildirir.
  Future<void> _autoSync() async {
    if (_syncing || !await widget.hevy.isConnected()) return;
    _syncing = true;
    final r = await widget.hevy.sync();
    _syncing = false;
    if (!mounted) return;
    if (r.status == HevyStatus.ok && r.added > 0) {
      setState(() {});
      _snack(AppLocalizations.of(context).syncAdded(r.added),
          AppColors.blueDark);
    }
  }

  void _snack(String text, Color color) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: color,
        content: Text(text),
      ));
  }

  Future<void> _mark(Habit h) async {
    final ok = await widget.store.markDone(h, _today);
    if (!mounted || !ok) return;
    setState(() {});
    final l = AppLocalizations.of(context);
    final days = l.daysCount(currentStreak(widget.store.days(h), _today));
    final bothDone =
        Habit.values.every((x) => widget.store.isDone(x, _today));
    _snack(
      bothDone
          ? '⭐ ${l.perfectMsg(habitTitle(l, h), days)} 🔥'
          : '${h.emoji} ${l.greatMsg(habitTitle(l, h), days)} 🔥',
      bothDone ? AppColors.goldDark : AppColors.greenDark,
    );
  }

  Future<void> _undo(Habit h) async {
    final l = AppLocalizations.of(context);
    final yes = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l.undoTitle),
        content: Text(l.undoBody(habitTitle(l, h))),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(l.cancel)),
          TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(l.undo)),
        ],
      ),
    );
    if (yes == true) {
      await widget.store.unmark(h, _today);
      if (mounted) setState(() {});
    }
  }

  Future<void> _openSettings() async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheet) => SettingsSheet(
        user: widget.user,
        onHevy: () {
          Navigator.pop(sheet);
          _openHevy();
        },
        onSignIn: () {
          Navigator.pop(sheet);
          _signIn();
        },
        onSignOut: () {
          Navigator.pop(sheet);
          _confirmSignOut();
        },
      ),
    );
  }

  Future<void> _signIn() async {
    try {
      await widget.onSignIn?.call();
    } catch (_) {
      if (mounted) {
        _snack(AppLocalizations.of(context).signInFailed,
            const Color(0xFFB83232));
      }
    }
  }

  Future<void> _confirmSignOut() async {
    final l = AppLocalizations.of(context);
    final yes = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l.signOutTitle),
        content: Text(l.signOutBody),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(l.cancel)),
          TextButton(
              key: const ValueKey('confirm_sign_out'),
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(l.signOut)),
        ],
      ),
    );
    if (yes == true) await widget.onSignOut?.call();
  }

  Future<void> _openHevy() async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => HevySettingsSheet(hevy: widget.hevy),
    );
    if (mounted) setState(() {}); // eşitlemeyle gelen yeni günler
  }

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    final start = store.startDate(_today);
    return Scaffold(
      // Alt çubukta olduğu için bildirimler butonların üstünde çıkar.
      bottomNavigationBar: SafeArea(
        top: false,
        child: _ActionPanel(
          store: store,
          today: _today,
          onMark: _mark,
          onUndo: _undo,
        ),
      ),
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            _Header(
                today: _today,
                store: store,
                user: widget.user,
                onSettings: _openSettings),
            Expanded(
              child: PathMap(
                // Gün ya da başlangıç değişince yol yeniden kurulup
                // bugüne kayar.
                key: ValueKey('${dayKey(_today)}_${dayKey(start)}'),
                start: start,
                today: _today,
                diet: store.days(Habit.diet),
                workout: store.days(Habit.workout),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({
    required this.today,
    required this.store,
    required this.user,
    required this.onSettings,
  });
  final DateTime today;
  final HabitStore store;
  final AppUser? user;
  final VoidCallback onSettings;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 10, 8, 10),
      decoration: const BoxDecoration(
        color: AppColors.bg,
        border: Border(bottom: BorderSide(color: AppColors.border, width: 2)),
      ),
      child: Row(
        children: [
          const FoxLogo(size: 42),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  DateFormat.MMMMEEEEd(locale).format(today),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      color: AppColors.textMuted,
                      fontWeight: FontWeight.w700,
                      fontSize: 12),
                ),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(l.dontBreak,
                      style: const TextStyle(
                          color: AppColors.text,
                          fontWeight: FontWeight.w900,
                          fontSize: 20)),
                ),
              ],
            ),
          ),
          for (final h in Habit.values)
            Padding(
              padding: const EdgeInsets.only(left: 8),
              child: _StreakChip(
                habit: h,
                streak: currentStreak(store.days(h), today),
                active: store.isDone(h, today),
              ),
            ),
          IconButton(
            key: const ValueKey('settings_button'),
            tooltip: l.settings,
            onPressed: onSettings,
            icon: UserAvatar(user: user),
          ),
        ],
      ),
    );
  }
}

class _StreakChip extends StatelessWidget {
  const _StreakChip(
      {required this.habit, required this.streak, required this.active});
  final Habit habit;
  final int streak;
  final bool active;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(habit.emoji, style: const TextStyle(fontSize: 18)),
        Opacity(
          opacity: active ? 1 : 0.4,
          child: const Text('🔥', style: TextStyle(fontSize: 16)),
        ),
        Text('$streak',
            key: ValueKey('streak_${habit.name}'),
            style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w900,
                color: active ? AppColors.orange : AppColors.textMuted)),
      ],
    );
  }
}

class _ActionPanel extends StatelessWidget {
  const _ActionPanel({
    required this.store,
    required this.today,
    required this.onMark,
    required this.onUndo,
  });
  final HabitStore store;
  final DateTime today;
  final void Function(Habit) onMark;
  final void Function(Habit) onUndo;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final anyDone = Habit.values.any((h) => store.isDone(h, today));
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      decoration: const BoxDecoration(
        color: AppColors.bg,
        border: Border(top: BorderSide(color: AppColors.border, width: 2)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              for (final h in Habit.values) ...[
                if (h != Habit.values.first) const SizedBox(width: 12),
                Expanded(child: _habitButton(l, h)),
              ],
            ],
          ),
          if (anyDone)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(l.holdToUndo,
                  style: const TextStyle(
                      fontSize: 11, color: AppColors.textMuted)),
            ),
        ],
      ),
    );
  }

  Widget _habitButton(AppLocalizations l, Habit h) {
    final done = store.isDone(h, today);
    final color = h == Habit.diet ? AppColors.green : AppColors.blue;
    final shadow = h == Habit.diet ? AppColors.greenDark : AppColors.blueDark;
    final name = h == Habit.diet ? l.dietButton : l.workoutButton;
    return ChunkyButton(
      key: ValueKey('btn_${h.name}'),
      label: done ? '✓ $name' : '${h.emoji} $name',
      color: done ? AppColors.idle : color,
      shadow: done ? AppColors.idleShadow : shadow,
      textColor: done ? AppColors.textMuted : Colors.white,
      onTap: done ? null : () => onMark(h),
      onLongPress: done ? () => onUndo(h) : null,
    );
  }
}
