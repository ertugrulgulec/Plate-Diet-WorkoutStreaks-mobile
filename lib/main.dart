import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'api_client.dart';
import 'auth.dart';
import 'cloud_sync.dart';
import 'fox_logo.dart';
import 'habit_store.dart';
import 'hevy_sync.dart';
import 'home_screen.dart';
import 'l10n/app_localizations.dart';
import 'login_screen.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  final store = HabitStore(prefs);
  final api = ApiClient();
  final auth =
      await ServerAuthService.load(api, SecureSecretStore('oturum'));
  runApp(SeriTakipApp(
    store: store,
    hevy: HevySync(store: store, secrets: SecureSecretStore(), prefs: prefs),
    auth: auth,
    cloud: CloudSync(store, ApiBackend(api, auth)),
  ));
}

class SeriTakipApp extends StatelessWidget {
  const SeriTakipApp({
    super.key,
    required this.store,
    required this.hevy,
    required this.auth,
    required this.cloud,
    this.now,
    this.locale,
  });

  final HabitStore store;
  final HevySync hevy;
  final AuthService auth;
  final CloudSync cloud;

  /// Testlerde sabit tarih ve dil vermek için.
  final DateTime Function()? now;
  final Locale? locale;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      onGenerateTitle: (ctx) => AppLocalizations.of(ctx).appTitle,
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      locale: locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: AuthGate(
        store: store,
        hevy: hevy,
        auth: auth,
        cloud: cloud,
        now: now ?? DateTime.now,
      ),
    );
  }
}

/// Giriş durumuna göre giriş ekranını ya da ana ekranı gösterir ve
/// girişte bulut yedeklemesini bağlar.
class AuthGate extends StatefulWidget {
  const AuthGate({
    super.key,
    required this.store,
    required this.hevy,
    required this.auth,
    required this.cloud,
    required this.now,
  });

  final HabitStore store;
  final HevySync hevy;
  final AuthService auth;
  final CloudSync cloud;
  final DateTime Function() now;

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> with WidgetsBindingObserver {
  AppUser? _user;
  bool _syncing = false;
  int _revision = 0; // buluttan veri gelince ana ekranı yeniler
  StreamSubscription<AppUser?>? _sub;

  @override
  void initState() {
    super.initState();
    _user = widget.auth.current;
    if (_user != null) _attach(_user!);
    _sub = widget.auth.changes().listen((u) {
      if (u?.uid == _user?.uid) return;
      setState(() => _user = u);
      if (u != null) {
        _attach(u);
      } else {
        widget.cloud.detach(); // sunucu oturumu geçersiz saydı
      }
    });
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    _sub?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  // Açılışta internet yoksa yedekleme, uygulamaya dönüldüğünde tekrar denenir.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final u = _user;
    if (state == AppLifecycleState.resumed && u != null && !_syncing) {
      _attach(u, quiet: true);
    }
  }

  Future<void> _attach(AppUser u, {bool quiet = false}) async {
    if (!quiet) setState(() => _syncing = true);
    _syncing = true;
    final changed = await widget.cloud.attach(u.uid);
    if (!mounted) return;
    setState(() {
      _syncing = false;
      if (changed) _revision++;
    });
  }

  Future<bool> _signIn() async {
    final u = await widget.auth.signInWithGoogle();
    if (u == null || !mounted) return false;
    await widget.store.setLoginSkipped(false);
    if (u.uid != _user?.uid) {
      setState(() => _user = u);
      await _attach(u);
    }
    return true;
  }

  Future<void> _skip() async {
    await widget.store.setLoginSkipped(true);
    setState(() {});
  }

  Future<void> _signOut() async {
    await widget.cloud.push(); // son değişiklikler hesapta olsun
    widget.cloud.detach();
    await widget.auth.signOut();
    await widget.store.clearAll();
    if (mounted) {
      setState(() {
        _user = null;
        _revision++;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = _user;
    if (user == null && !widget.store.loginSkipped) {
      return LoginScreen(onGoogle: _signIn, onSkip: _skip);
    }
    if (_syncing) {
      return const Scaffold(
        body: Center(child: FoxLogo(size: 120)),
      );
    }
    return HomeScreen(
      key: ValueKey('${user?.uid ?? 'yerel'}_$_revision'),
      store: widget.store,
      hevy: widget.hevy,
      now: widget.now,
      user: user,
      onSignIn: _signIn,
      onSignOut: _signOut,
    );
  }
}
