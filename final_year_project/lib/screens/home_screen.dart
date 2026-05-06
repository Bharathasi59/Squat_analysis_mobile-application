import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import 'live_camera.dart';
import 'upload_video.dart';
import 'nutrition_chat.dart';
import 'rehab_chat.dart';
import 'settings_screen.dart';
import 'progress_screen.dart'; // ← added

// ─────────────────────────────────────────────────────────────────────────────
// HomeScreen — bottom nav shell
// ─────────────────────────────────────────────────────────────────────────────
class HomeScreen extends StatefulWidget {
  const HomeScreen({Key? key}) : super(key: key);

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _tab = 0;
  String _chatType = 'nutrition';

  void _switchTab(int index, {String? chatType}) {
    setState(() {
      _tab = index;
      if (chatType != null) _chatType = chatType;
    });
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      _Dashboard(onNavigate: _switchTab),
      const LiveCamera(),
      const UploadVideo(),
      _ChatShell(chatType: _chatType),
      const ProgressScreen(), // ← added (index 4)
    ];

    return Scaffold(
      backgroundColor: AppColors.bg,
      body: IndexedStack(index: _tab, children: pages),
      bottomNavigationBar: _BottomBar(
        current: _tab,
        onTap: (i) => setState(() => _tab = i),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Bottom navigation bar
// ─────────────────────────────────────────────────────────────────────────────
class _BottomBar extends StatelessWidget {
  final int current;
  final ValueChanged<int> onTap;

  const _BottomBar({required this.current, required this.onTap});

  @override
  Widget build(BuildContext context) {
    const items = [
      _NavItem(Icons.home_rounded,           Icons.home_outlined,            'Home'),
      _NavItem(Icons.videocam_rounded,       Icons.videocam_outlined,        'Live'),
      _NavItem(Icons.analytics_rounded,      Icons.analytics_outlined,       'Analyse'),
      _NavItem(Icons.chat_bubble_rounded,    Icons.chat_bubble_outline,      'AI Chat'),
      _NavItem(Icons.bar_chart_rounded,      Icons.bar_chart_outlined,       'Progress'), // ← added
    ];

    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.cardBorder)),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 58,
          child: Row(
            children: List.generate(items.length, (i) {
              final sel  = i == current;
              final item = items[i];
              return Expanded(
                child: GestureDetector(
                  onTap: () => onTap(i),
                  behavior: HitTestBehavior.opaque,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 250),
                        height: 2,
                        width: sel ? 22 : 0,
                        margin: const EdgeInsets.only(bottom: 5),
                        decoration: BoxDecoration(
                          color: AppColors.cyan,
                          borderRadius: BorderRadius.circular(1),
                          boxShadow: sel
                              ? [BoxShadow(
                                  color: AppColors.cyan.withOpacity(0.7),
                                  blurRadius: 8, spreadRadius: 1)]
                              : null,
                        ),
                      ),
                      Icon(sel ? item.activeIcon : item.icon,
                          size: 22,
                          color: sel ? AppColors.cyan : AppColors.textMuted),
                      const SizedBox(height: 3),
                      Text(item.label,
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: sel ? FontWeight.w700 : FontWeight.normal,
                            color: sel ? AppColors.cyan : AppColors.textMuted,
                          )),
                    ],
                  ),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}

class _NavItem {
  final IconData activeIcon;
  final IconData icon;
  final String label;
  const _NavItem(this.activeIcon, this.icon, this.label);
}

// ─────────────────────────────────────────────────────────────────────────────
// Dashboard — Home tab content
// ─────────────────────────────────────────────────────────────────────────────
class _Dashboard extends StatelessWidget {
  final void Function(int index, {String? chatType}) onNavigate;

  const _Dashboard({required this.onNavigate});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(child: _buildHeader(context)),

            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              sliver: SliverToBoxAdapter(
                child: Row(children: [
                  Expanded(child: _HeroCard(
                    label: 'LIVE',
                    sublabel: 'Real-time\nsquat coach',
                    icon: Icons.videocam_rounded,
                    color: AppColors.cyan,
                    onTap: () => onNavigate(1),
                  )),
                  const SizedBox(width: 12),
                  Expanded(child: _HeroCard(
                    label: 'ANALYSE',
                    sublabel: 'Score your\nvideo form',
                    icon: Icons.analytics_rounded,
                    color: AppColors.green,
                    onTap: () => onNavigate(2),
                  )),
                ]),
              ),
            ),

            SliverToBoxAdapter(child: const SizedBox(height: 16)),

            // ── Progress tracker card ────────────────────────────────────────
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              sliver: SliverToBoxAdapter(
                child: GestureDetector(
                  onTap: () => onNavigate(4), // ← navigates to Progress tab
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 14),
                    decoration: BoxDecoration(
                      color: AppColors.card,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                          color: AppColors.cyan.withOpacity(0.22), width: 1.5),
                      boxShadow: [BoxShadow(
                          color: AppColors.cyan.withOpacity(0.07),
                          blurRadius: 20, offset: const Offset(0, 8))],
                    ),
                    child: Row(children: [
                      Container(
                        width: 50, height: 50,
                        decoration: BoxDecoration(
                          color: AppColors.cyan.withOpacity(0.12),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: const Icon(Icons.bar_chart_rounded,
                            color: AppColors.cyan, size: 26),
                      ),
                      const SizedBox(width: 14),
                      const Expanded(child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(children: [
                            Text('Progress Tracker',
                                style: TextStyle(
                                    color: AppColors.textPrimary,
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700)),
                            SizedBox(width: 8),
                            _Badge(label: 'LIFTS', color: AppColors.cyan),
                          ]),
                          SizedBox(height: 3),
                          Text('1RM, BMI & lift history charts',
                              style: TextStyle(
                                  color: AppColors.textSecondary,
                                  fontSize: 12)),
                        ],
                      )),
                      const Icon(Icons.arrow_forward_ios_rounded,
                          size: 14, color: AppColors.textMuted),
                    ]),
                  ),
                ),
              ),
            ),

            SliverToBoxAdapter(child: const SizedBox(height: 28)),

            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              sliver: SliverToBoxAdapter(child: _sectionLabel('AI ASSISTANTS')),
            ),

            SliverToBoxAdapter(child: const SizedBox(height: 12)),

            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              sliver: SliverList(delegate: SliverChildListDelegate([
                _AssistantCard(
                  icon: Icons.restaurant_menu_rounded,
                  color: AppColors.amber,
                  title: 'Nutrition Assistant',
                  subtitle: 'Diet plans, macros & meal advice',
                  tag: 'NUTRITION',
                  onTap: () => onNavigate(3, chatType: 'nutrition'),
                ),
                const SizedBox(height: 10),
                _AssistantCard(
                  icon: Icons.self_improvement_rounded,
                  color: AppColors.purple,
                  title: 'Rehab Assistant',
                  subtitle: 'Physiotherapy & injury recovery',
                  tag: 'REHAB',
                  onTap: () => onNavigate(3, chatType: 'rehab'),
                ),
              ])),
            ),

            SliverToBoxAdapter(child: const SizedBox(height: 28)),

            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              sliver: SliverToBoxAdapter(child: _sectionLabel('QUICK TIPS')),
            ),
            SliverToBoxAdapter(child: const SizedBox(height: 12)),
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              sliver: SliverToBoxAdapter(child: _TipsRow()),
            ),

            SliverToBoxAdapter(child: const SizedBox(height: 32)),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 22, 20, 24),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          RichText(text: const TextSpan(children: [
            TextSpan(text: 'Form',
                style: TextStyle(color: AppColors.textPrimary, fontSize: 30,
                    fontWeight: FontWeight.w900, letterSpacing: -1)),
            TextSpan(text: 'AI',
                style: TextStyle(color: AppColors.cyan, fontSize: 30,
                    fontWeight: FontWeight.w900, letterSpacing: -1)),
          ])),
          Row(children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: AppColors.green.withOpacity(0.1),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AppColors.green.withOpacity(0.3)),
              ),
              child: Row(children: [
                Container(width: 6, height: 6,
                    decoration: const BoxDecoration(
                        color: AppColors.green, shape: BoxShape.circle)),
                const SizedBox(width: 6),
                const Text('AI READY',
                    style: TextStyle(color: AppColors.green, fontSize: 10,
                        fontWeight: FontWeight.w800, letterSpacing: 1.2)),
              ]),
            ),
            const SizedBox(width: 10),
            GestureDetector(
              onTap: () => Navigator.push(context,
                  MaterialPageRoute(builder: (_) => const SettingsScreen())),
              child: Container(
                width: 36, height: 36,
                decoration: BoxDecoration(
                  color: AppColors.card,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppColors.cardBorder),
                ),
                child: const Icon(Icons.settings_rounded,
                    color: AppColors.textSecondary, size: 18),
              ),
            ),
          ]),
        ]),
        const SizedBox(height: 6),
        const Text('Your AI-powered squat coach',
            style: TextStyle(color: AppColors.textSecondary, fontSize: 14)),
      ]),
    );
  }

  Widget _sectionLabel(String t) => Text(t,
      style: const TextStyle(color: AppColors.textMuted, fontSize: 11,
          fontWeight: FontWeight.w700, letterSpacing: 2));
}

// ─────────────────────────────────────────────────────────────────────────────
// Small badge widget used in the Progress card
// ─────────────────────────────────────────────────────────────────────────────
class _Badge extends StatelessWidget {
  final String label;
  final Color color;
  const _Badge({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(label,
          style: TextStyle(
              color: color, fontSize: 8,
              fontWeight: FontWeight.w800, letterSpacing: 1)),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Hero card  (unchanged)
// ─────────────────────────────────────────────────────────────────────────────
class _HeroCard extends StatelessWidget {
  final String label;
  final String sublabel;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _HeroCard({
    required this.label, required this.sublabel, required this.icon,
    required this.color, required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 155,
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: color.withOpacity(0.22), width: 1.5),
          boxShadow: [BoxShadow(color: color.withOpacity(0.07),
              blurRadius: 20, offset: const Offset(0, 8))],
        ),
        child: Stack(children: [
          Positioned(right: -25, bottom: -25,
              child: Container(width: 110, height: 110,
                  decoration: BoxDecoration(shape: BoxShape.circle,
                      color: color.withOpacity(0.07)))),
          Padding(
            padding: const EdgeInsets.all(18),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                        color: color.withOpacity(0.13),
                        borderRadius: BorderRadius.circular(12)),
                    child: Icon(icon, color: color, size: 24),
                  ),
                  const Spacer(),
                  Text(label, style: TextStyle(color: color, fontSize: 11,
                      fontWeight: FontWeight.w800, letterSpacing: 2.5)),
                  const SizedBox(height: 3),
                  Text(sublabel, style: const TextStyle(
                      color: AppColors.textPrimary, fontSize: 15,
                      fontWeight: FontWeight.w700, height: 1.25)),
                ]),
          ),
        ]),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Assistant card  (unchanged)
// ─────────────────────────────────────────────────────────────────────────────
class _AssistantCard extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final String tag;
  final VoidCallback onTap;

  const _AssistantCard({
    required this.icon, required this.color, required this.title,
    required this.subtitle, required this.tag, required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.cardBorder),
        ),
        child: Row(children: [
          Container(width: 50, height: 50,
              decoration: BoxDecoration(color: color.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(14)),
              child: Icon(icon, color: color, size: 25)),
          const SizedBox(width: 14),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  Text(title, style: const TextStyle(
                      color: AppColors.textPrimary, fontSize: 15,
                      fontWeight: FontWeight.w700)),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 7, vertical: 2),
                    decoration: BoxDecoration(
                        color: color.withOpacity(0.12),
                        borderRadius: BorderRadius.circular(6)),
                    child: Text(tag, style: TextStyle(color: color,
                        fontSize: 8, fontWeight: FontWeight.w800,
                        letterSpacing: 1)),
                  ),
                ]),
                const SizedBox(height: 3),
                Text(subtitle, style: const TextStyle(
                    color: AppColors.textSecondary, fontSize: 12)),
              ])),
          const Icon(Icons.arrow_forward_ios_rounded,
              size: 14, color: AppColors.textMuted),
        ]),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Quick tips row  (unchanged)
// ─────────────────────────────────────────────────────────────────────────────
class _TipsRow extends StatelessWidget {
  final _tips = const [
    _Tip(Icons.straighten,                         AppColors.cyan,   'Keep knees\nover toes'),
    _Tip(Icons.airline_seat_recline_normal_rounded, AppColors.green,  'Hip below\nparallel'),
    _Tip(Icons.accessibility_new_rounded,           AppColors.amber,  'Chest\nupright'),
    _Tip(Icons.monitor_heart_rounded,               AppColors.purple, 'Breathe\nsteadily'),
  ];

  @override
  Widget build(BuildContext context) {
    return Row(
      children: _tips.asMap().entries.map((e) => Expanded(
        child: Container(
          margin: EdgeInsets.only(right: e.key < _tips.length - 1 ? 8 : 0),
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
          decoration: BoxDecoration(
            color: AppColors.card,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: e.value.color.withOpacity(0.18)),
          ),
          child: Column(children: [
            Icon(e.value.icon, color: e.value.color, size: 20),
            const SizedBox(height: 6),
            Text(e.value.label, textAlign: TextAlign.center,
                style: const TextStyle(color: AppColors.textSecondary,
                    fontSize: 10, height: 1.3)),
          ]),
        ),
      )).toList(),
    );
  }
}

class _Tip {
  final IconData icon;
  final Color color;
  final String label;
  const _Tip(this.icon, this.color, this.label);
}

// ─────────────────────────────────────────────────────────────────────────────
// Chat shell — Nutrition + Rehab toggle  (unchanged)
// ─────────────────────────────────────────────────────────────────────────────
class _ChatShell extends StatefulWidget {
  final String chatType;
  const _ChatShell({required this.chatType});

  @override
  State<_ChatShell> createState() => _ChatShellState();
}

class _ChatShellState extends State<_ChatShell> {
  late String _type;

  @override
  void initState() {
    super.initState();
    _type = widget.chatType;
  }

  @override
  void didUpdateWidget(_ChatShell old) {
    super.didUpdateWidget(old);
    if (old.chatType != widget.chatType) {
      setState(() => _type = widget.chatType);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        child: Column(children: [
          Container(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
            decoration: const BoxDecoration(
              color: AppColors.surface,
              border: Border(bottom: BorderSide(color: AppColors.cardBorder)),
            ),
            child: Column(children: [
              const Text('AI Assistant',
                  style: TextStyle(color: AppColors.textPrimary,
                      fontSize: 18, fontWeight: FontWeight.w700)),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  color: AppColors.card,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: AppColors.cardBorder),
                ),
                child: Row(children: [
                  _pill('🥗  Nutrition', 'nutrition', AppColors.amber),
                  _pill('🩺  Rehab',     'rehab',     AppColors.purple),
                ]),
              ),
            ]),
          ),
          Expanded(
            child: _type == 'nutrition'
                ? const NutritionChat()
                : const RehabChat(),
          ),
        ]),
      ),
    );
  }

  Widget _pill(String label, String type, Color color) {
    final sel = _type == type;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _type = type),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 9),
          decoration: BoxDecoration(
            color: sel ? color.withOpacity(0.15) : Colors.transparent,
            borderRadius: BorderRadius.circular(20),
            border: sel ? Border.all(color: color.withOpacity(0.4)) : null,
          ),
          child: Text(label, textAlign: TextAlign.center,
              style: TextStyle(
                color: sel ? color : AppColors.textMuted,
                fontSize: 13,
                fontWeight: sel ? FontWeight.w700 : FontWeight.normal,
              )),
        ),
      ),
    );
  }
}