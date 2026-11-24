import 'package:flutter/material.dart';

import 'auth.dart';
import 'chunky_button.dart';
import 'l10n/app_localizations.dart';
import 'theme.dart';

/// Profil fotoğrafı ya da baş harf.
class UserAvatar extends StatelessWidget {
  const UserAvatar({super.key, required this.user, this.size = 32});
  final AppUser? user;
  final double size;

  @override
  Widget build(BuildContext context) {
    final u = user;
    final fallback = Center(
      child: u == null
          ? Icon(Icons.person_rounded,
              color: AppColors.textMuted, size: size * 0.65)
          : Text(
              (u.name?.trim().isNotEmpty ?? false)
                  ? u.name!.trim()[0].toUpperCase()
                  : '?',
              style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w900,
                  fontSize: size * 0.45)),
    );
    return Container(
      width: size,
      height: size,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: u == null ? AppColors.idle : AppColors.blueDark,
        border: Border.all(
            color: u == null ? AppColors.border : AppColors.green, width: 2),
      ),
      child: u?.photoUrl == null
          ? fallback
          : Image.network(u!.photoUrl!,
              fit: BoxFit.cover, errorBuilder: (_, _, _) => fallback),
    );
  }
}

/// Hesap ve Hevy ayarları.
class SettingsSheet extends StatelessWidget {
  const SettingsSheet({
    super.key,
    required this.user,
    required this.onSignIn,
    required this.onSignOut,
    required this.onHevy,
  });

  final AppUser? user;
  final VoidCallback onSignIn;
  final VoidCallback onSignOut;
  final VoidCallback onHevy;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final u = user;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l.settings,
              style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                  color: AppColors.text)),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.bg,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.border, width: 2),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    UserAvatar(user: u, size: 44),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (u != null) ...[
                            Text(u.name ?? u.email ?? '',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                    color: AppColors.text,
                                    fontWeight: FontWeight.w800,
                                    fontSize: 16)),
                            if (u.email != null && u.name != null)
                              Text(u.email!,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                      color: AppColors.textMuted,
                                      fontSize: 13)),
                          ],
                          Row(
                            children: [
                              Icon(
                                  u != null
                                      ? Icons.cloud_done_rounded
                                      : Icons.cloud_off_rounded,
                                  size: 16,
                                  color: u != null
                                      ? AppColors.green
                                      : AppColors.textMuted),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                    u != null ? l.backupOn : l.backupOff,
                                    style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                        color: u != null
                                            ? AppColors.green
                                            : AppColors.textMuted)),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                if (u == null)
                  ChunkyButton(
                    key: const ValueKey('settings_sign_in'),
                    label: l.signIn,
                    color: Colors.white,
                    shadow: const Color(0xFFBFC5C8),
                    textColor: const Color(0xFF1F1F1F),
                    onTap: onSignIn,
                  )
                else
                  TextButton(
                    key: const ValueKey('settings_sign_out'),
                    onPressed: onSignOut,
                    child: Text(l.signOut,
                        style: const TextStyle(
                            color: Color(0xFFFF4B4B),
                            fontWeight: FontWeight.w800)),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          ListTile(
            key: const ValueKey('settings_hevy'),
            contentPadding: const EdgeInsets.symmetric(horizontal: 14),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: const BorderSide(color: AppColors.border, width: 2),
            ),
            leading: const Text('🏋️', style: TextStyle(fontSize: 24)),
            title: Text(l.hevyTitle,
                style: const TextStyle(
                    color: AppColors.text, fontWeight: FontWeight.w800)),
            trailing: const Icon(Icons.chevron_right_rounded,
                color: AppColors.textMuted),
            onTap: onHevy,
          ),
        ],
      ),
    );
  }
}
