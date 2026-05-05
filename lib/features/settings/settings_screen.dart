import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/bee_theme.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  String _formatDate(DateTime? d) {
    if (d == null) return '—';
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    return '${months[d.month - 1]} ${d.day}, ${d.year}';
  }

  String _providerLabel(User? u) {
    if (u == null) return '—';
    final providers =
        u.providerData.map((p) => p.providerId).toSet();
    if (providers.contains('google.com')) return 'Google';
    if (providers.contains('password')) return 'Email + password';
    return providers.isEmpty ? '—' : providers.first;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = ref.watch(activeBeeThemeProvider);
    final selectedThemeId = ref.watch(beeThemeProvider).id;
    final brightness = ref.watch(brightnessProvider);
    final user = FirebaseAuth.instance.currentUser;
    final isDark = brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Settings',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        backgroundColor: Colors.transparent,
        foregroundColor: theme.ink,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _SectionLabel(text: 'Brightness', theme: theme),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: _BrightnessChip(
                    label: 'Light',
                    icon: Icons.wb_sunny_outlined,
                    selected: !isDark,
                    theme: theme,
                    onTap: () {
                      if (isDark) {
                        ref.read(brightnessProvider.notifier).toggle();
                      }
                    },
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _BrightnessChip(
                    label: 'Dark',
                    icon: Icons.nightlight_round,
                    selected: isDark,
                    theme: theme,
                    onTap: () {
                      if (!isDark) {
                        ref.read(brightnessProvider.notifier).toggle();
                      }
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            _SectionLabel(text: 'Theme', theme: theme),
            const SizedBox(height: 10),
            LayoutBuilder(
              builder: (context, constraints) {
                int cols;
                if (constraints.maxWidth < 360) {
                  cols = 2;
                } else if (constraints.maxWidth < 600) {
                  cols = 3;
                } else {
                  cols = 4;
                }
                return GridView.count(
                  crossAxisCount: cols,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 10,
                  crossAxisSpacing: 10,
                  childAspectRatio: 1.0,
                  children: beeThemes.map((t) {
                    final selected = t.id == selectedThemeId;
                    return _ThemeSwatch(
                      theme: t,
                      selected: selected,
                      currentInk: theme.ink,
                      onTap: () => ref
                          .read(beeThemeProvider.notifier)
                          .setById(t.id),
                    );
                  }).toList(),
                );
              },
            ),
            const SizedBox(height: 24),
            _SectionLabel(text: 'Account', theme: theme),
            const SizedBox(height: 10),
            _SettingsRow(
              icon: Icons.person_outline_rounded,
              label: 'Display name',
              value: (user?.displayName?.trim().isNotEmpty ?? false)
                  ? user!.displayName!
                  : '—',
              theme: theme,
            ),
            const SizedBox(height: 8),
            _SettingsRow(
              icon: Icons.alternate_email_rounded,
              label: 'Email',
              value: user?.email ?? '—',
              theme: theme,
            ),
            const SizedBox(height: 8),
            _SettingsRow(
              icon: Icons.verified_user_outlined,
              label: 'Sign-in method',
              value: _providerLabel(user),
              theme: theme,
            ),
            const SizedBox(height: 8),
            _SettingsRow(
              icon: Icons.cake_outlined,
              label: 'Account created',
              value: _formatDate(user?.metadata.creationTime),
              theme: theme,
            ),
            const SizedBox(height: 8),
            _SettingsRow(
              icon: Icons.access_time_rounded,
              label: 'Last signed in',
              value: _formatDate(user?.metadata.lastSignInTime),
              theme: theme,
            ),
            const SizedBox(height: 8),
            _SettingsRow(
              icon: user?.emailVerified == true
                  ? Icons.check_circle_outline_rounded
                  : Icons.help_outline_rounded,
              label: 'Email verified',
              value: user?.emailVerified == true ? 'Yes' : 'No',
              theme: theme,
            ),
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: OutlinedButton.icon(
                onPressed: () async {
                  await FirebaseAuth.instance.signOut();
                  if (!context.mounted) return;
                  Navigator.of(context).popUntil((r) => r.isFirst);
                },
                icon: const Icon(Icons.logout_rounded, size: 18),
                label: const Text(
                  'Sign out',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: theme.ink,
                  side: BorderSide(color: theme.softBorder, width: 1.5),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 28),
            Center(
              child: Text(
                'Busy Bee · v0.1',
                style: TextStyle(color: theme.muted, fontSize: 12),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel({required this.text, required this.theme});
  final String text;
  final BeeTheme theme;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4),
      child: Text(
        text.toUpperCase(),
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w800,
          color: theme.muted,
          letterSpacing: 1.4,
        ),
      ),
    );
  }
}

class _BrightnessChip extends StatelessWidget {
  const _BrightnessChip({
    required this.label,
    required this.icon,
    required this.selected,
    required this.theme,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final BeeTheme theme;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: selected ? theme.primary : theme.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? theme.ink : theme.softBorder,
            width: selected ? 2 : 1.5,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: theme.ink, size: 18),
            const SizedBox(width: 8),
            Text(
              label,
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: theme.ink,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ThemeSwatch extends StatelessWidget {
  const _ThemeSwatch({
    required this.theme,
    required this.selected,
    required this.currentInk,
    required this.onTap,
  });

  final BeeTheme theme;
  final bool selected;
  final Color currentInk;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        decoration: BoxDecoration(
          color: theme.primary,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selected ? currentInk : Colors.transparent,
            width: selected ? 3 : 0,
          ),
          boxShadow: [
            BoxShadow(
              color: theme.primary.withValues(alpha: 0.25),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        padding: const EdgeInsets.all(8),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(theme.emoji, style: const TextStyle(fontSize: 28)),
            const SizedBox(height: 4),
            FittedBox(
              child: Text(
                theme.name,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF3D2E1F),
                ),
              ),
            ),
            if (selected) ...[
              const SizedBox(height: 2),
              const Icon(
                Icons.check_circle_rounded,
                color: Color(0xFF3D2E1F),
                size: 16,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _SettingsRow extends StatelessWidget {
  const _SettingsRow({
    required this.icon,
    required this.label,
    required this.value,
    required this.theme,
  });

  final IconData icon;
  final String label;
  final String value;
  final BeeTheme theme;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      decoration: BoxDecoration(
        color: theme.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: theme.softBorder, width: 1.5),
      ),
      child: Row(
        children: [
          Icon(icon, color: theme.muted, size: 20),
          const SizedBox(width: 12),
          Text(
            label,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: theme.muted,
            ),
          ),
          const Spacer(),
          Flexible(
            child: Text(
              value,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.right,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: theme.ink,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
