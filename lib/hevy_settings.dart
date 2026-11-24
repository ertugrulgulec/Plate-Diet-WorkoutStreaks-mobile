import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import 'chunky_button.dart';
import 'hevy_sync.dart';
import 'l10n/app_localizations.dart';
import 'theme.dart';

/// Hevy API anahtarını girip bağlanma / eşitleme ekranı (alt sayfa).
class HevySettingsSheet extends StatefulWidget {
  const HevySettingsSheet({super.key, required this.hevy});
  final HevySync hevy;

  @override
  State<HevySettingsSheet> createState() => _HevySettingsSheetState();
}

class _HevySettingsSheetState extends State<HevySettingsSheet> {
  final _controller = TextEditingController();
  bool? _connected;
  bool _busy = false;
  String? _message;
  bool _messageIsError = false;

  @override
  void initState() {
    super.initState();
    widget.hevy.isConnected().then((c) {
      if (mounted) setState(() => _connected = c);
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  String _describe(AppLocalizations l, HevyResult r) => switch (r.status) {
        HevyStatus.ok => l.syncAdded(r.added),
        HevyStatus.invalidKey => l.invalidKey,
        HevyStatus.networkError => l.syncError,
      };

  Future<void> _run(Future<HevyResult> Function() action) async {
    final l = AppLocalizations.of(context);
    setState(() {
      _busy = true;
      _message = null;
    });
    final r = await action();
    final connected = await widget.hevy.isConnected();
    if (!mounted) return;
    setState(() {
      _busy = false;
      _connected = connected;
      _message = _describe(l, r);
      _messageIsError = r.status != HevyStatus.ok;
      if (r.status == HevyStatus.ok) _controller.clear();
    });
  }

  Future<void> _disconnect() async {
    await widget.hevy.disconnect();
    if (mounted) {
      setState(() {
        _connected = false;
        _message = null;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final connected = _connected ?? false;
    final last = widget.hevy.lastSync;
    final locale = Localizations.localeOf(context).toLanguageTag();

    return Padding(
      padding: EdgeInsets.fromLTRB(
          20, 12, 20, 20 + MediaQuery.viewInsetsOf(context).bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Text('🏋️', style: TextStyle(fontSize: 26)),
              const SizedBox(width: 10),
              Expanded(
                child: Text(l.hevyTitle,
                    style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                        color: AppColors.text)),
              ),
              _StatusPill(
                  connected: connected,
                  label: connected ? l.connected : l.notConnected),
            ],
          ),
          const SizedBox(height: 12),
          Text(l.hevyInfo,
              style: const TextStyle(
                  color: AppColors.textMuted, fontSize: 13, height: 1.4)),
          const SizedBox(height: 16),
          if (!connected) ...[
            TextField(
              key: const ValueKey('hevy_key_field'),
              controller: _controller,
              obscureText: true,
              autocorrect: false,
              enableSuggestions: false,
              style: const TextStyle(color: AppColors.text),
              decoration: InputDecoration(
                labelText: l.apiKey,
                filled: true,
                fillColor: AppColors.bg,
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14)),
              ),
            ),
            const SizedBox(height: 14),
            ChunkyButton(
              key: const ValueKey('hevy_connect'),
              label: l.connect,
              color: AppColors.blue,
              shadow: AppColors.blueDark,
              textColor: Colors.white,
              onTap: _busy
                  ? null
                  : () => _run(() => widget.hevy.connect(_controller.text)),
            ),
          ] else ...[
            ChunkyButton(
              key: const ValueKey('hevy_sync'),
              label: l.syncNow,
              color: AppColors.blue,
              shadow: AppColors.blueDark,
              textColor: Colors.white,
              onTap: _busy ? null : () => _run(widget.hevy.sync),
            ),
            if (last != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  l.lastSync(DateFormat.MMMd(locale).add_Hm().format(last)),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      color: AppColors.textMuted, fontSize: 12),
                ),
              ),
            TextButton(
              onPressed: _busy ? null : _disconnect,
              child: Text(l.disconnect,
                  style: const TextStyle(color: AppColors.textMuted)),
            ),
          ],
          if (_busy)
            const Padding(
              padding: EdgeInsets.only(top: 12),
              child: Center(child: CircularProgressIndicator()),
            ),
          if (_message != null)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Text(
                _message!,
                textAlign: TextAlign.center,
                style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: _messageIsError
                        ? const Color(0xFFFF4B4B)
                        : AppColors.green),
              ),
            ),
        ],
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.connected, required this.label});
  final bool connected;
  final String label;

  @override
  Widget build(BuildContext context) {
    final c = connected ? AppColors.green : AppColors.textMuted;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: c, width: 1.5),
      ),
      child: Text(label,
          style: TextStyle(
              color: c, fontWeight: FontWeight.w800, fontSize: 12)),
    );
  }
}
