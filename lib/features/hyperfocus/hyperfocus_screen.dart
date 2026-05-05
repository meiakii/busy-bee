import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/hex_color.dart';
import '../../models/task.dart';
import '../../services/focus_session_service.dart';
import '../../services/task_service.dart';

class HyperfocusScreen extends ConsumerStatefulWidget {
  const HyperfocusScreen({super.key, required this.task});

  final Task task;

  @override
  ConsumerState<HyperfocusScreen> createState() => _HyperfocusScreenState();
}

class _HyperfocusScreenState extends ConsumerState<HyperfocusScreen>
    with SingleTickerProviderStateMixin {
  late final DateTime _startedAt;
  Timer? _ticker;
  late final AnimationController _beeAnim;
  bool _exiting = false;

  // Active-duration tracking (excludes paused time)
  DateTime? _activeStart;
  Duration _accumulatedActive = Duration.zero;
  bool _paused = false;

  @override
  void initState() {
    super.initState();
    _startedAt = DateTime.now();
    _activeStart = _startedAt;
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() {});
    });
    _beeAnim = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _ticker?.cancel();
    _beeAnim.dispose();
    super.dispose();
  }

  Duration _activeDuration() {
    if (_paused || _activeStart == null) return _accumulatedActive;
    return _accumulatedActive + DateTime.now().difference(_activeStart!);
  }

  String _formatElapsed() {
    final d = _activeDuration();
    final m = d.inMinutes.toString().padLeft(2, '0');
    final s = (d.inSeconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  void _togglePause() {
    setState(() {
      if (_paused) {
        _paused = false;
        _activeStart = DateTime.now();
        _beeAnim.repeat(reverse: true);
      } else {
        _paused = true;
        _accumulatedActive += DateTime.now().difference(_activeStart!);
        _activeStart = null;
        _beeAnim.stop();
      }
    });
  }

  Future<void> _recordSession(String outcome) async {
    final service = ref.read(focusSessionServiceProvider);
    if (service == null) {
      debugPrint('[FocusSession] service was null — user not signed in?');
      return;
    }
    try {
      await service.record(
        taskId: widget.task.id,
        taskTitle: widget.task.title,
        categoryId: widget.task.categoryId,
        categoryName: widget.task.categoryName,
        startedAt: _startedAt,
        endedAt: DateTime.now(),
        activeDuration: _activeDuration(),
        outcome: outcome,
      );
      debugPrint(
        '[FocusSession] recorded outcome=$outcome active=${_activeDuration().inSeconds}s',
      );
    } catch (e, st) {
      debugPrint('[FocusSession] record FAILED: $e');
      debugPrint('$st');
    }
  }

  Future<void> _iDidIt() async {
    if (_exiting) return;
    setState(() => _exiting = true);
    final taskService = ref.read(taskServiceProvider);
    try {
      if (!widget.task.done) {
        await taskService?.toggleDone(widget.task);
      }
    } catch (_) {}
    await _recordSession('completed');
    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    Navigator.of(context).pop();
    messenger.showSnackBar(
      const SnackBar(
        content: Text('Nice. +1 bee buzz 🐝'),
        duration: Duration(seconds: 2),
      ),
    );
  }

  Future<void> _iAmStuck() async {
    if (_exiting) return;
    setState(() => _exiting = true);
    await _recordSession('stuck');
    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    Navigator.of(context).pop();
    messenger.showSnackBar(
      const SnackBar(
        content: Text('No shame. Come back when you want.'),
        duration: Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final task = widget.task;
    const ink = Color(0xFF3D2E1F);
    const muted = Color(0xFF6B5D4F);
    const primary = Color(0xFFFFB84D);
    final catColor =
        task.categoryColor != null ? parseHex(task.categoryColor!) : primary;

    return PopScope(
      canPop: false,
      child: Scaffold(
        backgroundColor: const Color(0xFFFFF8E7),
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 16),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.center_focus_strong_rounded,
                      color: muted,
                      size: 18,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      _paused ? 'PAUSED' : 'FOCUS',
                      style: const TextStyle(
                        color: muted,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 4,
                      ),
                    ),
                  ],
                ),
                const Spacer(flex: 2),
                AnimatedBuilder(
                  animation: _beeAnim,
                  builder: (context, child) {
                    final scale = 1.0 + (_beeAnim.value * 0.08);
                    return Transform.scale(scale: scale, child: child);
                  },
                  child: Opacity(
                    opacity: _paused ? 0.4 : 1.0,
                    child: const Text('🐝', style: TextStyle(fontSize: 84)),
                  ),
                ),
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
                const SizedBox(height: 28),
                // Tappable timer row — pause / resume
                Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: _exiting ? null : _togglePause,
                    borderRadius: BorderRadius.circular(100),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 10,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            _paused
                                ? Icons.play_arrow_rounded
                                : Icons.pause_rounded,
                            color: muted,
                            size: 24,
                          ),
                          const SizedBox(width: 10),
                          Text(
                            _formatElapsed(),
                            style: const TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w600,
                              color: muted,
                              letterSpacing: 3,
                              fontFeatures: [FontFeature.tabularFigures()],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const Spacer(flex: 3),
                const Text(
                  'Just this one.\nOther tasks can wait.',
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
                          onPressed: _exiting ? null : _iAmStuck,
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
                            "I'm stuck",
                            style: TextStyle(
                              fontSize: 15,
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
                          onPressed: _exiting ? null : _iDidIt,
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
      ),
    );
  }
}
