import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/hex_color.dart';
import '../../services/task_service.dart';

class AlarmRingScreen extends ConsumerWidget {
  const AlarmRingScreen({super.key, required this.taskId});

  final String taskId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    const ink = Color(0xFF3D2E1F);
    const muted = Color(0xFF6B5D4F);
    const primary = Color(0xFFFFB84D);
    final task = ref.watch(taskByIdProvider(taskId));
    final catColor = task?.categoryColor != null
        ? parseHex(task!.categoryColor!)
        : primary;

    return Scaffold(
      backgroundColor: const Color(0xFFFFF8E7),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 16),
          child: task == null
              ? const Center(
                  child: Text(
                    "Couldn't load this task — was it deleted?",
                    textAlign: TextAlign.center,
                    style: TextStyle(color: muted),
                  ),
                )
              : Column(
                  children: [
                    const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.notifications_active_rounded,
                          color: muted,
                          size: 18,
                        ),
                        SizedBox(width: 6),
                        Text(
                          'TIME FOR THIS',
                          style: TextStyle(
                            color: muted,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 4,
                          ),
                        ),
                      ],
                    ),
                    const Spacer(flex: 2),
                    const Text('🐝', style: TextStyle(fontSize: 96)),
                    const SizedBox(height: 28),
                    if (task.categoryName != null)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: catColor,
                          borderRadius: BorderRadius.circular(100),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (task.categoryIcon != null) ...[
                              Text(
                                task.categoryIcon!,
                                style: const TextStyle(fontSize: 14),
                              ),
                              const SizedBox(width: 6),
                            ],
                            Text(
                              task.categoryName!,
                              style: const TextStyle(
                                color: ink,
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    const SizedBox(height: 20),
                    Text(
                      task.title,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 30,
                        fontWeight: FontWeight.w800,
                        color: ink,
                        height: 1.3,
                      ),
                    ),
                    const Spacer(flex: 3),
                    const Text(
                      "You got this 🐝\nOne small move counts.",
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 14,
                        color: muted,
                        height: 1.5,
                      ),
                    ),
                    const SizedBox(height: 24),
                    Row(
                      children: [
                        Expanded(
                          child: SizedBox(
                            height: 56,
                            child: OutlinedButton(
                              onPressed: () async {
                                final service = ref.read(taskServiceProvider);
                                await service?.snoozeAlarm(task);
                                if (context.mounted) {
                                  Navigator.of(context).pop();
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text(
                                        'Snoozed 10 min. Bee will be back 🐝',
                                      ),
                                    ),
                                  );
                                }
                              },
                              style: OutlinedButton.styleFrom(
                                side: const BorderSide(
                                  color: Color(0xFFE0D6C4),
                                  width: 1.5,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                foregroundColor: muted,
                              ),
                              child: const Text(
                                'Snooze 10 min',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          flex: 2,
                          child: SizedBox(
                            height: 56,
                            child: FilledButton(
                              onPressed: () async {
                                final service = ref.read(taskServiceProvider);
                                if (!task.done) {
                                  await service?.toggleDone(task);
                                }
                                if (context.mounted) {
                                  Navigator.of(context).pop();
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text('Nice. +1 bee buzz 🐝'),
                                    ),
                                  );
                                }
                              },
                              style: FilledButton.styleFrom(
                                backgroundColor: primary,
                                foregroundColor: ink,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16),
                                ),
                              ),
                              child: const Text(
                                '✅ I did it',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}
