import 'package:flutter/material.dart';

import 'chunky_button.dart';
import 'fox_logo.dart';
import 'l10n/app_localizations.dart';
import 'theme.dart';

/// Açılışta gösterilen kayıt / giriş ekranı. Google hesabıyla giriş
/// yapmak hem kayıt hem giriştir: hesap ilk girişte otomatik oluşur.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key, required this.onGoogle, required this.onSkip});

  /// Giriş başarılıysa true, kullanıcı vazgeçtiyse false döner;
  /// hata olursa fırlatır.
  final Future<bool> Function() onGoogle;
  final VoidCallback onSkip;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  bool _busy = false;
  bool _failed = false;

  Future<void> _google() async {
    setState(() {
      _busy = true;
      _failed = false;
    });
    var ok = false;
    try {
      ok = await widget.onGoogle();
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    }
    if (mounted && !ok) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Spacer(flex: 3),
              const Center(child: FoxLogo(size: 150)),
              const SizedBox(height: 24),
              Text(l.appTitle,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      color: AppColors.text,
                      fontSize: 34,
                      fontWeight: FontWeight.w900)),
              const SizedBox(height: 10),
              Text(l.loginTagline,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      color: AppColors.textMuted,
                      fontSize: 16,
                      height: 1.4,
                      fontWeight: FontWeight.w600)),
              const Spacer(flex: 4),
              if (_failed)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Text(l.signInFailed,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                          color: Color(0xFFFF4B4B),
                          fontWeight: FontWeight.bold)),
                ),
              ChunkyButton(
                key: const ValueKey('google_login'),
                label: l.continueWithGoogle,
                color: Colors.white,
                shadow: const Color(0xFFBFC5C8),
                textColor: const Color(0xFF1F1F1F),
                onTap: _busy ? null : _google,
              ),
              const SizedBox(height: 8),
              TextButton(
                key: const ValueKey('skip_login'),
                onPressed: _busy ? null : widget.onSkip,
                child: Text(l.continueWithoutLogin,
                    style: const TextStyle(
                        color: AppColors.textMuted,
                        fontWeight: FontWeight.w700)),
              ),
              SizedBox(
                height: 32,
                child: _busy
                    ? const Center(
                        child: SizedBox.square(
                            dimension: 20,
                            child:
                                CircularProgressIndicator(strokeWidth: 2.5)))
                    : null,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
