import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'core/bee_theme.dart';
import 'core/hex_color.dart';
import 'features/alarms/alarm_ring_screen.dart';
import 'features/categories/categories_screen.dart';
import 'features/hyperfocus/hyperfocus_screen.dart';
import 'features/permissions/permissions_screen.dart';
import 'features/settings/settings_screen.dart';
import 'firebase_options.dart';
import 'models/category.dart';
import 'models/task.dart';
import 'services/alarm_service.dart';
import 'services/category_service.dart';
import 'services/notification_service.dart';
import 'services/task_service.dart';

const _googleServerClientId =
    '534959485815-i9jqniugkbbuuldg2jsfaebj7cb8boh1.apps.googleusercontent.com';

final GlobalKey<NavigatorState> rootNavigatorKey = GlobalKey<NavigatorState>();

class _SearchQueryNotifier extends Notifier<String> {
  @override
  String build() => '';
  void set(String v) => state = v;
}

final searchQueryProvider =
    NotifierProvider<_SearchQueryNotifier, String>(_SearchQueryNotifier.new);

void _openAlarmRing(String taskId) {
  final nav = rootNavigatorKey.currentState;
  if (nav == null) return;
  nav.push(
    MaterialPageRoute(
      builder: (_) => AlarmRingScreen(taskId: taskId),
      fullscreenDialog: true,
    ),
  );
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  await GoogleSignIn.instance.initialize(
    serverClientId: _googleServerClientId,
  );
  await AlarmService.init();
  await NotificationService.instance.init(onAlarmTapped: _openAlarmRing);
  runApp(const ProviderScope(child: BusyBeeApp()));
}

class BusyBeeApp extends ConsumerStatefulWidget {
  const BusyBeeApp({super.key});

  @override
  ConsumerState<BusyBeeApp> createState() => _BusyBeeAppState();
}

class _BusyBeeAppState extends ConsumerState<BusyBeeApp> {
  @override
  void initState() {
    super.initState();
    // Load saved theme + brightness once on startup
    Future.microtask(() async {
      await ref.read(beeThemeProvider.notifier).loadFromPrefs();
      if (!mounted) return;
      await ref.read(brightnessProvider.notifier).loadFromPrefs();
    });
  }

  @override
  Widget build(BuildContext context) {
    final beeTheme = ref.watch(activeBeeThemeProvider);
    final brightness = ref.watch(brightnessProvider);
    return MaterialApp(
      navigatorKey: rootNavigatorKey,
      title: 'Busy Bee',
      debugShowCheckedModeBanner: false,
      theme: buildAppThemeData(beeTheme, brightness),
      home: const AuthGate(),
    );
  }
}

class AuthGate extends ConsumerWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncUser = ref.watch(authStateProvider);
    if (asyncUser.isLoading) {
      return const Scaffold(
        body: Center(
          child: CircularProgressIndicator(color: Color(0xFFFFB84D)),
        ),
      );
    }
    if (asyncUser.asData?.value != null) {
      return const _AuthenticatedRoot();
    }
    return const WelcomeScreen();
  }
}

class _AuthenticatedRoot extends ConsumerStatefulWidget {
  const _AuthenticatedRoot();

  @override
  ConsumerState<_AuthenticatedRoot> createState() => _AuthenticatedRootState();
}

class _AuthenticatedRootState extends ConsumerState<_AuthenticatedRoot> {
  static const _kWelcomeSeenKey = 'welcome_tutorial_seen_v1';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref.read(categoryServiceProvider)?.ensureDefaults();

      // App was launched by tapping an alarm notification — route there.
      final pending = NotificationService.instance.pendingTaskIdFromLaunch;
      if (pending != null && pending.isNotEmpty) {
        NotificationService.instance.pendingTaskIdFromLaunch = null;
        _openAlarmRing(pending);
      } else {
        _maybeShowWelcomeTutorial();
      }
    });
  }

  Future<void> _maybeShowWelcomeTutorial() async {
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getBool(_kWelcomeSeenKey) ?? false) return;
    if (!mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      isDismissible: false,
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (_) => const _WelcomeTutorial(),
    );
    await prefs.setBool(_kWelcomeSeenKey, true);
  }

  @override
  Widget build(BuildContext context) => const HomeScreen();
}

class _WelcomeTutorial extends StatelessWidget {
  const _WelcomeTutorial();

  @override
  Widget build(BuildContext context) {
    const ink = Color(0xFF3D2E1F);
    const muted = Color(0xFF6B5D4F);
    final primary = Theme.of(context).colorScheme.primary;
    final viewInsets = MediaQuery.of(context).viewInsets.bottom;
    final user = FirebaseAuth.instance.currentUser;
    final name = (user?.displayName?.trim().isNotEmpty ?? false)
        ? user!.displayName!.trim().split(' ').first
        : 'friend';
    return Padding(
      padding: EdgeInsets.fromLTRB(24, 24, 24, 24 + viewInsets),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Center(child: Text('🐝', style: TextStyle(fontSize: 56))),
            const SizedBox(height: 12),
            Text(
              'Welcome to your hive, $name.',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: ink,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'A gentle coach for busy brains.',
              textAlign: TextAlign.center,
              style: TextStyle(color: muted),
            ),
            const SizedBox(height: 24),
            const _TutorialItem(
              emoji: '➕',
              title: 'Plant a task',
              body: 'Tap the yellow + button to add anything you need to do.',
            ),
            SizedBox(height: 12),
            const _TutorialItem(
              emoji: '🎯',
              title: 'Hyperfocus Lock',
              body:
                  'Tap the focus icon on a task → distraction-free single-task mode. Pause anytime.',
            ),
            SizedBox(height: 12),
            const _TutorialItem(
              emoji: '📚',
              title: 'Categories + alarms',
              body:
                  'Tag tasks (Work / School / etc) and set kind alarms that wake you up.',
            ),
            SizedBox(height: 12),
            const _TutorialItem(
              emoji: '🌼',
              title: 'No shame',
              body:
                  "Stuck? Tap \"I'm stuck\" — no penalty. Streaks pause, never reset.",
            ),
            const SizedBox(height: 24),
            SizedBox(
              height: 52,
              child: FilledButton(
                onPressed: () => Navigator.of(context).pop(),
                style: FilledButton.styleFrom(
                  backgroundColor: primary,
                  foregroundColor: ink,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: const Text(
                  "Let's go 🐝",
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TutorialItem extends StatelessWidget {
  const _TutorialItem({
    required this.emoji,
    required this.title,
    required this.body,
  });

  final String emoji;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    const ink = Color(0xFF3D2E1F);
    const muted = Color(0xFF6B5D4F);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 44,
          height: 44,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: const Color(0xFFFFF3DC),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(emoji, style: const TextStyle(fontSize: 22)),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: ink,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                body,
                style: const TextStyle(
                  fontSize: 13,
                  color: muted,
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = FirebaseAuth.instance.currentUser;
    final name = (user?.displayName?.trim().isNotEmpty ?? false)
        ? user!.displayName!.trim()
        : (user?.email?.split('@').first ?? 'friend');
    final beeTheme = ref.watch(activeBeeThemeProvider);
    final ink = beeTheme.ink;
    final muted = beeTheme.muted;
    final mutedSoft = beeTheme.muted;
    final primary = beeTheme.primary;
    final tasksAsync = ref.watch(tasksProvider);

    return Scaffold(
      body: Stack(
        children: [
          Positioned.fill(
            child: EmojiWallpaper(emoji: beeTheme.wallpaperEmoji),
          ),
          SafeArea(
        child: tasksAsync.when(
          loading: () => Center(
            child: CircularProgressIndicator(color: primary),
          ),
          error: (e, _) => Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                "Couldn't load your tasks: $e",
                textAlign: TextAlign.center,
                style: TextStyle(color: muted),
              ),
            ),
          ),
          data: (tasks) {
            final pending = tasks.where((t) => !t.done).length;
            final isEmpty = tasks.isEmpty;
            final allDone = !isEmpty && pending == 0;

            final q = ref.watch(searchQueryProvider).toLowerCase().trim();
            final visibleTasks = q.isEmpty
                ? tasks
                : tasks.where((t) {
                    return t.title.toLowerCase().contains(q) ||
                        (t.description?.toLowerCase().contains(q) ?? false) ||
                        (t.categoryName?.toLowerCase().contains(q) ?? false);
                  }).toList();

            String greetingTitle;
            String greetingSubtitle;
            String headerEmoji;
            if (isEmpty) {
              greetingTitle = 'Welcome in, $name';
              greetingSubtitle =
                  "Your hive is fresh — let's plant the first task.";
              headerEmoji = '🌼';
            } else if (allDone) {
              greetingTitle = 'All clear, $name';
              greetingSubtitle = 'Bee proud — nothing pending.';
              headerEmoji = '🌟';
            } else {
              greetingTitle = 'Hey $name';
              greetingSubtitle = pending == 1
                  ? '1 thing on the list today'
                  : '$pending things on the list today';
              headerEmoji = '🐝';
            }

            return Column(
              children: [
                // ---- HEADER ----
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 14, 12, 0),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Flexible(
                                  child: Text(
                                    greetingTitle,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 24,
                                      fontWeight: FontWeight.w800,
                                      color: ink,
                                      height: 1.15,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  headerEmoji,
                                  style: const TextStyle(fontSize: 22),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              greetingSubtitle,
                              style: TextStyle(
                                fontSize: 14,
                                color: mutedSoft,
                                height: 1.35,
                              ),
                            ),
                          ],
                        ),
                      ),
                      // Action icons
                      _IconCircle(
                        icon: Icons.shield_outlined,
                        tooltip: 'Permissions',
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const PermissionsScreen(),
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      _IconCircle(
                        icon: Icons.category_outlined,
                        tooltip: 'Categories',
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const CategoriesScreen(),
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      _IconCircle(
                        icon: Icons.tune_rounded,
                        tooltip: 'Settings',
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const SettingsScreen(),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                // ---- SEARCH BAR (only when there are tasks) ----
                if (!isEmpty)
                  const Padding(
                    padding: EdgeInsets.fromLTRB(20, 0, 20, 12),
                    child: _SearchBar(),
                  ),

                // ---- BODY: list or empty ----
                Expanded(
                  child: isEmpty
                      ? _EmptyState()
                      : visibleTasks.isEmpty
                          ? const _NoMatchesState()
                          : ListView.separated(
                          padding:
                              const EdgeInsets.fromLTRB(16, 0, 16, 96),
                          itemCount: visibleTasks.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: 10),
                          itemBuilder: (context, i) {
                            final task = visibleTasks[i];
                            return Dismissible(
                              key: ValueKey(task.id),
                              direction: DismissDirection.endToStart,
                              background: Container(
                                alignment: Alignment.centerRight,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 24,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFD97F4A),
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                child: const Icon(
                                  Icons.delete_outline_rounded,
                                  color: Colors.white,
                                  size: 26,
                                ),
                              ),
                              onDismissed: (_) async {
                                final service =
                                    ref.read(taskServiceProvider);
                                await service?.deleteTask(task.id);
                                if (!context.mounted) return;
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      "Removed '${task.title}'.",
                                    ),
                                    duration:
                                        const Duration(seconds: 2),
                                  ),
                                );
                              },
                              child: _TaskTile(
                                task: task,
                                onToggle: () {
                                  final service =
                                      ref.read(taskServiceProvider);
                                  service?.toggleDone(task);
                                },
                                onEdit: () {
                                  showModalBottomSheet<void>(
                                    context: context,
                                    isScrollControlled: true,
                                    backgroundColor: Theme.of(context)
                                        .scaffoldBackgroundColor,
                                    shape: const RoundedRectangleBorder(
                                      borderRadius: BorderRadius.vertical(
                                        top: Radius.circular(24),
                                      ),
                                    ),
                                    builder: (_) =>
                                        _TaskEditorSheet(editing: task),
                                  );
                                },
                                onFocus: () {
                                  Navigator.of(context).push(
                                    MaterialPageRoute(
                                      builder: (_) =>
                                          HyperfocusScreen(task: task),
                                      fullscreenDialog: true,
                                    ),
                                  );
                                },
                              ),
                            );
                          },
                        ),
                ),

                // ---- FOOTER ----
                _FooterMessage(),
              ],
            );
          },
        ),
      ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showAddTaskSheet(context, ref),
        backgroundColor: primary,
        foregroundColor: ink,
        elevation: 4,
        icon: const Icon(Icons.add_rounded),
        label: const Text(
          'Add task',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
    );
  }

  void _showAddTaskSheet(BuildContext context, WidgetRef ref) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => const _TaskEditorSheet(),
    );
  }
}

class _IconCircle extends StatelessWidget {
  const _IconCircle({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    const ink = Color(0xFF3D2E1F);
    return Tooltip(
      message: tooltip,
      child: Material(
        color: Colors.white,
        shape: const CircleBorder(
          side: BorderSide(color: Color(0xFFE0D6C4), width: 1.5),
        ),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(9),
            child: Icon(icon, color: ink, size: 20),
          ),
        ),
      ),
    );
  }
}

class _EmptyState extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    const ink = Color(0xFF3D2E1F);
    const muted = Color(0xFF6B5D4F);
    final primary = ref.watch(beeThemeProvider).primary;
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 120,
              height: 120,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: primary.withValues(alpha: 0.18),
                shape: BoxShape.circle,
              ),
              child: const Text('🌼', style: TextStyle(fontSize: 64)),
            ),
            const SizedBox(height: 20),
            const Text(
              'Your hive is fresh.',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: ink,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              "Tap the + below to plant your first task.\nTiny ones count too — promise. 🐝",
              textAlign: TextAlign.center,
              style: TextStyle(
                color: muted,
                height: 1.45,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SearchBar extends ConsumerStatefulWidget {
  const _SearchBar();

  @override
  ConsumerState<_SearchBar> createState() => _SearchBarState();
}

class _SearchBarState extends ConsumerState<_SearchBar> {
  final _ctrl = TextEditingController();

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const muted = Color(0xFF8B7B6B);
    final primary = ref.watch(beeThemeProvider).primary;
    final q = ref.watch(searchQueryProvider);
    return TextField(
      controller: _ctrl,
      textInputAction: TextInputAction.search,
      style: const TextStyle(fontSize: 14),
      decoration: InputDecoration(
        hintText: 'Search tasks',
        isDense: true,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        prefixIcon: const Icon(
          Icons.search_rounded,
          size: 20,
          color: muted,
        ),
        suffixIcon: q.isEmpty
            ? null
            : IconButton(
                icon: const Icon(
                  Icons.close_rounded,
                  size: 18,
                  color: muted,
                ),
                onPressed: () {
                  _ctrl.clear();
                  ref.read(searchQueryProvider.notifier).set('');
                },
              ),
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide:
              const BorderSide(color: Color(0xFFE0D6C4), width: 1.5),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide:
              const BorderSide(color: Color(0xFFE0D6C4), width: 1.5),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: primary, width: 2),
        ),
      ),
      onChanged: (v) =>
          ref.read(searchQueryProvider.notifier).set(v),
    );
  }
}

class _NoMatchesState extends StatelessWidget {
  const _NoMatchesState();

  @override
  Widget build(BuildContext context) {
    const ink = Color(0xFF3D2E1F);
    const muted = Color(0xFF6B5D4F);
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: const [
            Text('🔍', style: TextStyle(fontSize: 48)),
            SizedBox(height: 12),
            Text(
              'No matches.',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: ink,
              ),
            ),
            SizedBox(height: 4),
            Text(
              'Try a different word.',
              style: TextStyle(color: muted, height: 1.4),
            ),
          ],
        ),
      ),
    );
  }
}

class _FooterMessage extends StatelessWidget {
  static const _messages = [
    'small steps still count 🐝',
    'kind to yourself today 🌼',
    'no pressure. just bees.',
    "you've got this — one buzz at a time",
    'bee here. bee proud.',
    'progress > perfection 🍯',
  ];

  @override
  Widget build(BuildContext context) {
    final msg = _messages[DateTime.now().hour % _messages.length];
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 4, 24, 12),
      child: Text(
        msg,
        textAlign: TextAlign.center,
        style: const TextStyle(
          fontSize: 12,
          color: Color(0xFF8B7B6B),
          fontStyle: FontStyle.italic,
          letterSpacing: 0.2,
        ),
      ),
    );
  }
}

class _TaskTile extends StatelessWidget {
  const _TaskTile({
    required this.task,
    required this.onToggle,
    required this.onFocus,
    required this.onEdit,
  });

  final Task task;
  final VoidCallback onToggle;
  final VoidCallback onFocus;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    const ink = Color(0xFF3D2E1F);
    const muted = Color(0xFF8B7B6B);
    final primary = Theme.of(context).colorScheme.primary;
    final catColor =
        task.categoryColor != null ? parseHex(task.categoryColor!) : null;
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          InkWell(
            onTap: onToggle,
            child: Padding(
              padding:
                  const EdgeInsets.fromLTRB(16, 14, 10, 14),
              child: Icon(
                task.done
                    ? Icons.check_circle_rounded
                    : Icons.radio_button_unchecked_rounded,
                color: task.done ? primary : (catColor ?? muted),
                size: 28,
              ),
            ),
          ),
          Expanded(
            child: InkWell(
              onTap: onEdit,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 6,
                  vertical: 14,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      task.title,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: task.done ? muted : ink,
                        decoration: task.done
                            ? TextDecoration.lineThrough
                            : TextDecoration.none,
                      ),
                    ),
                    if (task.description != null &&
                        task.description!.trim().isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        task.description!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13,
                          color: muted,
                          fontStyle: FontStyle.italic,
                          height: 1.3,
                        ),
                      ),
                    ],
                    if (task.categoryName != null) ...[
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          if (task.categoryIcon != null)
                            Text(
                              task.categoryIcon!,
                              style: const TextStyle(fontSize: 13),
                            ),
                          if (task.categoryIcon != null)
                            const SizedBox(width: 4),
                          Text(
                            task.categoryName!,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                              color: muted,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
          if (!task.done)
            IconButton(
              tooltip: 'Focus on just this',
              onPressed: onFocus,
              icon: Icon(
                Icons.center_focus_strong_rounded,
                color: catColor ?? primary,
                size: 24,
              ),
            )
          else
            const SizedBox(width: 12),
        ],
      ),
    );
  }
}

class _TaskEditorSheet extends ConsumerStatefulWidget {
  const _TaskEditorSheet({this.editing});

  final Task? editing;

  @override
  ConsumerState<_TaskEditorSheet> createState() => _TaskEditorSheetState();
}

class _TaskEditorSheetState extends ConsumerState<_TaskEditorSheet> {
  late final TextEditingController _controller;
  late final TextEditingController _descriptionController;
  bool _submitting = false;
  Category? _pickedCategory;
  bool _userPickedCategory = false;
  DateTime? _alarmAt;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.editing?.title ?? '');
    _descriptionController =
        TextEditingController(text: widget.editing?.description ?? '');
    _alarmAt = widget.editing?.alarmAt;
  }

  @override
  void dispose() {
    _controller.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _pickAlarm() async {
    final now = DateTime.now();
    final initial = _alarmAt ?? now.add(const Duration(hours: 1));
    final pickedDate = await showDatePicker(
      context: context,
      initialDate: initial.isBefore(now) ? now : initial,
      firstDate: now.subtract(const Duration(minutes: 1)),
      lastDate: now.add(const Duration(days: 365)),
    );
    if (pickedDate == null || !mounted) return;
    final pickedTime = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(initial),
    );
    if (pickedTime == null || !mounted) return;
    final result = DateTime(
      pickedDate.year,
      pickedDate.month,
      pickedDate.day,
      pickedTime.hour,
      pickedTime.minute,
    );
    if (result.isBefore(DateTime.now())) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('That time already passed.')),
      );
      return;
    }
    setState(() => _alarmAt = result);
  }

  String _formatAlarm(DateTime d) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final dDay = DateTime(d.year, d.month, d.day);
    final diff = dDay.difference(today).inDays;
    String day;
    if (diff == 0) {
      day = 'Today';
    } else if (diff == 1) {
      day = 'Tomorrow';
    } else {
      const months = [
        'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
        'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
      ];
      day = '${months[d.month - 1]} ${d.day}';
    }
    final hour12 = d.hour == 0 ? 12 : (d.hour > 12 ? d.hour - 12 : d.hour);
    final ampm = d.hour < 12 ? 'AM' : 'PM';
    final mm = d.minute.toString().padLeft(2, '0');
    return '$day · $hour12:$mm $ampm';
  }

  Future<void> _submit(Category? effectiveCategory) async {
    final title = _controller.text.trim();
    final descRaw = _descriptionController.text.trim();
    final description = descRaw.isEmpty ? null : descRaw;
    if (title.isEmpty || _submitting || effectiveCategory == null) return;
    setState(() => _submitting = true);
    final service = ref.read(taskServiceProvider);
    try {
      if (widget.editing != null) {
        await service?.updateTask(
          widget.editing!,
          title: title,
          description: description,
          category: effectiveCategory,
          alarmAt: _alarmAt,
        );
      } else {
        await service?.addTask(
          title,
          description: description,
          category: effectiveCategory,
          alarmAt: _alarmAt,
        );
      }
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;
      setState(() => _submitting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Couldn't save: $e")),
      );
    }
  }

  Future<void> _confirmDelete() async {
    final editing = widget.editing;
    if (editing == null) return;
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        title: Text('Delete "${editing.title}"?'),
        content: const Text(
          "Gone means gone. Focus sessions already logged stay in your history.",
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFD97F4A),
              foregroundColor: Colors.white,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirm != true || !mounted) return;
    setState(() => _submitting = true);
    final service = ref.read(taskServiceProvider);
    try {
      await service?.deleteTask(editing.id);
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;
      setState(() => _submitting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Couldn't delete: $e")),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    const ink = Color(0xFF3D2E1F);
    const muted = Color(0xFF6B5D4F);
    final primary = ref.watch(beeThemeProvider).primary;
    final viewInsets = MediaQuery.of(context).viewInsets.bottom;
    final categoriesAsync = ref.watch(categoriesProvider);
    final categories = categoriesAsync.asData?.value ?? const <Category>[];
    final isEditing = widget.editing != null;

    // Determine the effective selected category:
    // - if user has picked one in this session, use it
    // - else if editing, match by task's categoryId
    // - else fall back to the first category in the list
    Category? initialForEditing;
    if (isEditing && widget.editing!.categoryId != null) {
      for (final c in categories) {
        if (c.id == widget.editing!.categoryId) {
          initialForEditing = c;
          break;
        }
      }
    }
    final effectiveCategory = _userPickedCategory
        ? _pickedCategory
        : (initialForEditing ??
            (categories.isNotEmpty ? categories.first : null));

    return SingleChildScrollView(
      padding: EdgeInsets.only(
        left: 24,
        right: 24,
        top: 16,
        bottom: 24 + viewInsets,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  isEditing ? 'Edit task' : 'Add a task',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: ink,
                      ),
                ),
              ),
              if (isEditing)
                IconButton(
                  onPressed: _submitting ? null : _confirmDelete,
                  icon: const Icon(
                    Icons.delete_outline_rounded,
                    color: Color(0xFFD97F4A),
                  ),
                  tooltip: 'Delete task',
                ),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _controller,
            autofocus: !isEditing,
            textInputAction: TextInputAction.next,
            decoration: InputDecoration(
              hintText: 'What do you need to do?',
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide:
                    const BorderSide(color: Color(0xFFE0D6C4), width: 1.5),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide:
                    const BorderSide(color: Color(0xFFE0D6C4), width: 1.5),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(color: primary, width: 2),
              ),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _descriptionController,
            textInputAction: TextInputAction.newline,
            keyboardType: TextInputType.multiline,
            minLines: 1,
            maxLines: 4,
            maxLength: 280,
            decoration: InputDecoration(
              hintText: 'Notes — what does "done" look like? (optional)',
              counterText: '',
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide:
                    const BorderSide(color: Color(0xFFE0D6C4), width: 1.5),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide:
                    const BorderSide(color: Color(0xFFE0D6C4), width: 1.5),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(color: primary, width: 2),
              ),
            ),
          ),
          const SizedBox(height: 20),
          const Padding(
            padding: EdgeInsets.only(left: 4, bottom: 10),
            child: Text(
              'Category',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: muted,
                letterSpacing: 0.3,
              ),
            ),
          ),
          if (categoriesAsync.isLoading && categories.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Center(
                child: SizedBox(
                  height: 22,
                  width: 22,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    color: primary,
                  ),
                ),
              ),
            )
          else if (categories.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 8),
              child: Text(
                "Categories still setting up — one moment.",
                style: TextStyle(color: muted),
              ),
            )
          else
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: categories.map((cat) {
                final selected = effectiveCategory?.id == cat.id;
                final catColor = parseHex(cat.color);
                return GestureDetector(
                  onTap: () => setState(() {
                    _pickedCategory = cat;
                    _userPickedCategory = true;
                  }),
                  behavior: HitTestBehavior.opaque,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 120),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: selected ? catColor : Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: selected ? ink : const Color(0xFFE0D6C4),
                        width: selected ? 2 : 1.5,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          cat.icon,
                          style: const TextStyle(fontSize: 16),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          cat.name,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: ink,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
          const SizedBox(height: 20),
          const Padding(
            padding: EdgeInsets.only(left: 4, bottom: 10),
            child: Text(
              'Alarm',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: muted,
                letterSpacing: 0.3,
              ),
            ),
          ),
          if (_alarmAt == null)
            Align(
              alignment: Alignment.centerLeft,
              child: GestureDetector(
                onTap: _pickAlarm,
                behavior: HitTestBehavior.opaque,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: const Color(0xFFE0D6C4),
                      width: 1.5,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: const [
                      Icon(
                        Icons.alarm_add_rounded,
                        color: muted,
                        size: 18,
                      ),
                      SizedBox(width: 6),
                      Text(
                        'Set time',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: muted,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            )
          else
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(
                  child: GestureDetector(
                    onTap: _pickAlarm,
                    behavior: HitTestBehavior.opaque,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: primary,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: ink, width: 2),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.alarm_rounded,
                            color: ink,
                            size: 18,
                          ),
                          const SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              _formatAlarm(_alarmAt!),
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: ink,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton(
                  tooltip: 'Clear alarm',
                  onPressed: () => setState(() => _alarmAt = null),
                  icon: const Icon(
                    Icons.close_rounded,
                    color: muted,
                    size: 20,
                  ),
                ),
              ],
            ),
          const SizedBox(height: 20),
          SizedBox(
            height: 52,
            child: FilledButton(
              onPressed: _submitting || effectiveCategory == null
                  ? null
                  : () => _submit(effectiveCategory),
              style: FilledButton.styleFrom(
                backgroundColor: primary,
                foregroundColor: ink,
                disabledBackgroundColor: primary.withValues(alpha: 0.5),
                disabledForegroundColor: ink,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: _submitting
                  ? const SizedBox(
                      height: 22,
                      width: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.5,
                        color: ink,
                      ),
                    )
                  : Text(
                      isEditing ? 'Save changes' : 'Add it',
                      style: const TextStyle(
                          fontSize: 16, fontWeight: FontWeight.w700),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({super.key});

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _bobCtrl;

  @override
  void initState() {
    super.initState();
    _bobCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _bobCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Spacer(flex: 2),
              AnimatedBuilder(
                animation: _bobCtrl,
                builder: (context, child) {
                  // Gentle vertical bob + slight rotation, like a hovering bee.
                  final t = Curves.easeInOut.transform(_bobCtrl.value);
                  final dy = -8 * t;
                  final angle = (t - 0.5) * 0.06; // ~±3.4°
                  return Transform.translate(
                    offset: Offset(0, dy),
                    child: Transform.rotate(angle: angle, child: child),
                  );
                },
                child: const Text(
                  '🐝',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 120),
                ),
              ),
              const SizedBox(height: 24),
              Text(
                'Busy Bee',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.displayMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: const Color(0xFF3D2E1F),
                    ),
              ),
              const SizedBox(height: 12),
              Text(
                'A gentle coach for busy brains.',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: const Color(0xFF6B5D4F),
                    ),
              ),
              const Spacer(flex: 3),
              FilledButton(
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const AuthChoiceScreen(),
                    ),
                  );
                },
                child: const Text(
                  "Let's get started",
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'No pressure. No shame. Just momentum.',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: const Color(0xFF8B7B6B),
                    ),
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }
}

class AuthChoiceScreen extends StatefulWidget {
  const AuthChoiceScreen({super.key});

  @override
  State<AuthChoiceScreen> createState() => _AuthChoiceScreenState();
}

class _AuthChoiceScreenState extends State<AuthChoiceScreen> {
  bool _isGoogleLoading = false;

  Future<void> _signInWithGoogle() async {
    if (_isGoogleLoading) return;
    setState(() => _isGoogleLoading = true);
    try {
      final account = await GoogleSignIn.instance.authenticate();
      final idToken = account.authentication.idToken;
      if (idToken == null) {
        throw StateError('No ID token from Google');
      }
      final credential = GoogleAuthProvider.credential(idToken: idToken);
      await FirebaseAuth.instance.signInWithCredential(credential);
      if (!mounted) return;
      Navigator.of(context).popUntil((route) => route.isFirst);
    } on GoogleSignInException catch (e) {
      if (!mounted) return;
      if (e.code == GoogleSignInExceptionCode.canceled) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("Google sign-in hiccup: ${e.description ?? e.code.name}"),
          duration: const Duration(seconds: 3),
        ),
      );
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.message ?? 'Firebase refused the Google token.'),
          duration: const Duration(seconds: 3),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Unexpected: $e'),
          duration: const Duration(seconds: 3),
        ),
      );
    } finally {
      if (mounted) setState(() => _isGoogleLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: const Color(0xFF3D2E1F),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 16),
              Text(
                'Welcome in.',
                style: Theme.of(context).textTheme.displaySmall?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: const Color(0xFF3D2E1F),
                    ),
              ),
              const SizedBox(height: 8),
              Text(
                'Pick how to sign in. No wrong answer.',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: const Color(0xFF6B5D4F),
                    ),
              ),
              const Spacer(),
              _AuthButton(
                icon: Icons.g_mobiledata_rounded,
                label: 'Continue with Google',
                background: Colors.white,
                foreground: const Color(0xFF3D2E1F),
                borderColor: const Color(0xFFE0D6C4),
                loading: _isGoogleLoading,
                onPressed: _isGoogleLoading ? null : _signInWithGoogle,
              ),
              const SizedBox(height: 12),
              _AuthButton(
                icon: Icons.mail_outline_rounded,
                label: 'Use email & password',
                background: const Color(0xFFFFB84D),
                foreground: const Color(0xFF3D2E1F),
                borderColor: Colors.transparent,
                onPressed: _isGoogleLoading
                    ? null
                    : () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const EmailAuthScreen(),
                          ),
                        );
                      },
              ),
              const Spacer(flex: 2),
              Text(
                'Takes under 30 seconds. Your data stays yours.',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: const Color(0xFF8B7B6B),
                    ),
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }
}

class EmailAuthScreen extends StatefulWidget {
  const EmailAuthScreen({super.key});

  @override
  State<EmailAuthScreen> createState() => _EmailAuthScreenState();
}

class _EmailAuthScreenState extends State<EmailAuthScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isSignUp = true;
  bool _obscurePassword = true;
  bool _isSubmitting = false;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  String _friendlyError(FirebaseAuthException e) {
    switch (e.code) {
      case 'email-already-in-use':
        return 'That email already has an account. Try signing in instead?';
      case 'invalid-email':
        return "That email doesn't look quite right.";
      case 'weak-password':
        return 'Password needs at least 8 characters.';
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return "Email or password doesn't match. Try again?";
      case 'user-disabled':
        return 'This account is disabled.';
      case 'too-many-requests':
        return 'Too many tries. Take a breath and retry in a minute.';
      case 'network-request-failed':
        return 'No internet — check your connection?';
      default:
        return e.message ?? 'Something went sideways. Try again?';
    }
  }

  Future<void> _submit() async {
    if (_isSubmitting) return;
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();

    setState(() => _isSubmitting = true);
    final email = _emailController.text.trim();
    final password = _passwordController.text;
    final name = _nameController.text.trim();

    try {
      final auth = FirebaseAuth.instance;
      if (_isSignUp) {
        final cred = await auth.createUserWithEmailAndPassword(
          email: email,
          password: password,
        );
        if (name.isNotEmpty) {
          await cred.user?.updateDisplayName(name);
          await cred.user?.reload();
        }
      } else {
        await auth.signInWithEmailAndPassword(email: email, password: password);
      }
      if (!mounted) return;
      Navigator.of(context).popUntil((route) => route.isFirst);
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_friendlyError(e)),
          duration: const Duration(seconds: 3),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Unexpected error: $e'),
          duration: const Duration(seconds: 3),
        ),
      );
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final primary = const Color(0xFFFFB84D);
    final ink = const Color(0xFF3D2E1F);
    final muted = const Color(0xFF6B5D4F);

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: ink,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 8),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  _isSignUp ? 'Create your hive.' : 'Welcome back.',
                  style: Theme.of(context).textTheme.displaySmall?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: ink,
                      ),
                ),
                const SizedBox(height: 8),
                Text(
                  _isSignUp
                      ? 'Email + password. That’s it.'
                      : 'Glad you’re back.',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: muted,
                      ),
                ),
                const SizedBox(height: 32),
                _ModeToggle(
                  isSignUp: _isSignUp,
                  onChanged: (v) => setState(() => _isSignUp = v),
                ),
                const SizedBox(height: 24),
                if (_isSignUp) ...[
                  TextFormField(
                    controller: _nameController,
                    keyboardType: TextInputType.name,
                    textCapitalization: TextCapitalization.words,
                    autofillHints: const [AutofillHints.givenName],
                    textInputAction: TextInputAction.next,
                    decoration: _fieldDecoration(
                      label: 'What should we call you?',
                      icon: Icons.emoji_emotions_outlined,
                    ),
                    validator: (v) {
                      if (!_isSignUp) return null;
                      final value = (v ?? '').trim();
                      if (value.isEmpty) return 'A name helps us say hi';
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                ],
                TextFormField(
                  controller: _emailController,
                  keyboardType: TextInputType.emailAddress,
                  autofillHints: const [AutofillHints.email],
                  textInputAction: TextInputAction.next,
                  decoration: _fieldDecoration(
                    label: 'Email',
                    icon: Icons.mail_outline_rounded,
                  ),
                  validator: (v) {
                    final value = (v ?? '').trim();
                    if (value.isEmpty) return 'Email is required';
                    if (!value.contains('@') || !value.contains('.')) {
                      return 'That doesn’t look like an email';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _passwordController,
                  obscureText: _obscurePassword,
                  autofillHints: _isSignUp
                      ? const [AutofillHints.newPassword]
                      : const [AutofillHints.password],
                  textInputAction: TextInputAction.done,
                  onFieldSubmitted: (_) => _submit(),
                  decoration: _fieldDecoration(
                    label: 'Password',
                    icon: Icons.lock_outline_rounded,
                    suffix: IconButton(
                      icon: Icon(_obscurePassword
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined),
                      color: muted,
                      onPressed: () => setState(
                        () => _obscurePassword = !_obscurePassword,
                      ),
                    ),
                  ),
                  validator: (v) {
                    final value = v ?? '';
                    if (value.isEmpty) return 'Password is required';
                    if (_isSignUp && value.length < 8) {
                      return 'At least 8 characters, please';
                    }
                    return null;
                  },
                ),
                if (!_isSignUp) ...[
                  const SizedBox(height: 8),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: () {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Password reset coming soon.'),
                            duration: Duration(seconds: 2),
                          ),
                        );
                      },
                      child: Text(
                        'Forgot password?',
                        style: TextStyle(color: muted),
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 24),
                SizedBox(
                  height: 56,
                  child: FilledButton(
                    onPressed: _isSubmitting ? null : _submit,
                    style: FilledButton.styleFrom(
                      backgroundColor: primary,
                      foregroundColor: ink,
                      disabledBackgroundColor: primary.withValues(alpha: 0.5),
                      disabledForegroundColor: ink,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    child: _isSubmitting
                        ? const SizedBox(
                            height: 24,
                            width: 24,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.5,
                              color: Color(0xFF3D2E1F),
                            ),
                          )
                        : Text(
                            _isSignUp ? 'Create account' : 'Sign in',
                            style: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  _isSignUp
                      ? 'By creating an account you agree to be kind to yourself.'
                      : 'No shame about forgetting passwords.',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: const Color(0xFF8B7B6B),
                      ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  InputDecoration _fieldDecoration({
    required String label,
    required IconData icon,
    Widget? suffix,
  }) {
    return InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon, color: const Color(0xFF6B5D4F)),
      suffixIcon: suffix,
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: Color(0xFFE0D6C4), width: 1.5),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: Color(0xFFE0D6C4), width: 1.5),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: Color(0xFFFFB84D), width: 2),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: Color(0xFFD97F4A), width: 1.5),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: Color(0xFFD97F4A), width: 2),
      ),
    );
  }
}

class _ModeToggle extends StatelessWidget {
  const _ModeToggle({required this.isSignUp, required this.onChanged});

  final bool isSignUp;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE0D6C4), width: 1.5),
      ),
      child: Row(
        children: [
          Expanded(child: _segment('Create account', selected: isSignUp, onTap: () => onChanged(true))),
          Expanded(child: _segment('Sign in', selected: !isSignUp, onTap: () => onChanged(false))),
        ],
      ),
    );
  }

  Widget _segment(String label, {required bool selected, required VoidCallback onTap}) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOut,
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFFFFB84D) : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: TextStyle(
            fontWeight: FontWeight.w700,
            color: selected ? const Color(0xFF3D2E1F) : const Color(0xFF6B5D4F),
          ),
        ),
      ),
    );
  }
}

class _AuthButton extends StatelessWidget {
  const _AuthButton({
    required this.icon,
    required this.label,
    required this.background,
    required this.foreground,
    required this.borderColor,
    required this.onPressed,
    this.loading = false,
  });

  final IconData icon;
  final String label;
  final Color background;
  final Color foreground;
  final Color borderColor;
  final VoidCallback? onPressed;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 56,
      child: FilledButton.icon(
        onPressed: onPressed,
        icon: loading
            ? SizedBox(
                height: 22,
                width: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  color: foreground,
                ),
              )
            : Icon(icon, size: 26),
        label: Text(
          label,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
        style: FilledButton.styleFrom(
          backgroundColor: background,
          foregroundColor: foreground,
          disabledBackgroundColor: background.withValues(alpha: 0.6),
          disabledForegroundColor: foreground,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(color: borderColor, width: 1.5),
          ),
        ),
      ),
    );
  }
}
