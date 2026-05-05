import 'package:flutter/material.dart';

import '../../services/permissions_service.dart';

class PermissionsScreen extends StatefulWidget {
  const PermissionsScreen({super.key});

  @override
  State<PermissionsScreen> createState() => _PermissionsScreenState();
}

class _PermissionsScreenState extends State<PermissionsScreen> {
  PermissionStatusSnapshot? _status;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  Future<void> _refresh() async {
    setState(() => _loading = true);
    final s = await PermissionsService.instance.check();
    if (!mounted) return;
    setState(() {
      _status = s;
      _loading = false;
    });
  }

  Future<void> _runAndRefresh(Future<bool> Function() action) async {
    await action();
    if (!mounted) return;
    await _refresh();
  }

  @override
  Widget build(BuildContext context) {
    const ink = Color(0xFF3D2E1F);
    const muted = Color(0xFF8B7B6B);
    const primary = Color(0xFFFFB84D);
    final s = _status;
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Permissions',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        backgroundColor: Colors.transparent,
        foregroundColor: ink,
        elevation: 0,
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: _refresh,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: _loading || s == null
          ? const Center(
              child: CircularProgressIndicator(color: primary),
            )
          : SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Padding(
                    padding: EdgeInsets.only(bottom: 12, left: 4),
                    child: Text(
                      "Busy Bee uses these to actually wake you up. Tap any "
                      "to grant — they all stay yours, nothing leaves the phone.",
                      style: TextStyle(color: muted, height: 1.4),
                    ),
                  ),
                  _PermissionTile(
                    icon: Icons.notifications_rounded,
                    title: 'Notifications',
                    why: 'Required for any alarm to show up at all.',
                    granted: s.notifications,
                    onGrant: () => _runAndRefresh(
                      PermissionsService.instance.requestNotifications,
                    ),
                  ),
                  const SizedBox(height: 10),
                  _PermissionTile(
                    icon: Icons.alarm_rounded,
                    title: 'Exact alarms',
                    why: 'Lets us fire at the exact minute, not "approximately."',
                    granted: s.exactAlarms,
                    onGrant: () => _runAndRefresh(
                      PermissionsService.instance.requestExactAlarms,
                    ),
                  ),
                  const SizedBox(height: 10),
                  _PermissionTile(
                    icon: Icons.fullscreen_rounded,
                    title: 'Full-screen alarms',
                    why: 'Wakes the screen + plays through DND. The whole point.',
                    granted: s.fullScreenIntent,
                    onGrant: () => _runAndRefresh(
                      PermissionsService.instance.requestFullScreenIntent,
                    ),
                  ),
                  const SizedBox(height: 10),
                  _PermissionTile(
                    icon: Icons.battery_charging_full_rounded,
                    title: 'No battery restrictions',
                    why:
                        'OPPO/Xiaomi/Samsung will kill alarms otherwise. Critical.',
                    granted: s.batteryUnrestricted,
                    onGrant: () => _runAndRefresh(
                      PermissionsService.instance.requestBatteryUnrestricted,
                    ),
                  ),
                  const SizedBox(height: 24),
                  OutlinedButton.icon(
                    onPressed: () =>
                        PermissionsService.instance.openAppSettings(),
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(
                        color: Color(0xFFE0D6C4),
                        width: 1.5,
                      ),
                      foregroundColor: ink,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    icon: const Icon(Icons.settings_outlined, size: 18),
                    label: const Text(
                      'Open Busy Bee app settings',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  if (s.allGranted)
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: const Color(0xFFB5E0BE),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Row(
                        children: [
                          Text('🐝', style: TextStyle(fontSize: 24)),
                          SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              "You're all set. Alarms will wake you reliably.",
                              style: TextStyle(
                                color: ink,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
    );
  }
}

class _PermissionTile extends StatelessWidget {
  const _PermissionTile({
    required this.icon,
    required this.title,
    required this.why,
    required this.granted,
    required this.onGrant,
  });

  final IconData icon;
  final String title;
  final String why;
  final bool granted;
  final Future<void> Function() onGrant;

  @override
  Widget build(BuildContext context) {
    const ink = Color(0xFF3D2E1F);
    const muted = Color(0xFF8B7B6B);
    const primary = Color(0xFFFFB84D);
    final statusColor =
        granted ? const Color(0xFF6FB97F) : const Color(0xFFD97F4A);
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: const Color(0xFFFFF3DC),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: ink, size: 22),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          title,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: ink,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: statusColor.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(100),
                        ),
                        child: Text(
                          granted ? '✓ Granted' : 'Not granted',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: statusColor,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    why,
                    style: const TextStyle(
                      fontSize: 13,
                      color: muted,
                      height: 1.35,
                    ),
                  ),
                  if (!granted) ...[
                    const SizedBox(height: 10),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: FilledButton(
                        onPressed: onGrant,
                        style: FilledButton.styleFrom(
                          backgroundColor: primary,
                          foregroundColor: ink,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 8,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        child: const Text(
                          'Grant',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
