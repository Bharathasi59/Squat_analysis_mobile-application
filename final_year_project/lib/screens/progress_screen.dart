import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/supabase_db_service.dart'; // ✅ Supabase — no more http/ApiService
import '../theme/app_theme.dart';

// ── Models ────────────────────────────────────────────────────────────────────
class LiftEntry {
  final String date;
  final double orm;
  final double weightKg;
  final int    reps;
  final int    sets;
  final String? notes;

  LiftEntry({
    required this.date, required this.orm, required this.weightKg,
    required this.reps, required this.sets, this.notes,
  });

  factory LiftEntry.fromJson(Map<String, dynamic> j) => LiftEntry(
    date:     j['date']      as String,
    orm:      (j['orm']      as num).toDouble(),
    weightKg: (j['weight_kg'] as num).toDouble(),
    reps:     j['reps']      as int,
    sets:     j['sets']      as int,
    notes:    j['notes']     as String?,
  );
}

// ── Main screen ───────────────────────────────────────────────────────────────
class ProgressScreen extends StatefulWidget {
  const ProgressScreen({Key? key}) : super(key: key);

  @override
  State<ProgressScreen> createState() => _ProgressScreenState();
}

class _ProgressScreenState extends State<ProgressScreen>
    with SingleTickerProviderStateMixin {

  late TabController _tab;
  bool _loading = true;

  // Profile
  final _nameCtrl   = TextEditingController();
  final _ageCtrl    = TextEditingController();
  final _heightCtrl = TextEditingController();
  final _weightCtrl = TextEditingController();
  double? _bmi;

  // Session log
  String _selExercise = 'squat';
  final _liftWeightCtrl = TextEditingController();
  final _repsCtrl       = TextEditingController();
  final _setsCtrl       = TextEditingController();
  final _notesCtrl      = TextEditingController();
  double? _calcOrm;

  // Data
  Map<String, List<LiftEntry>> _history = {
    'squat': [], 'bench': [], 'deadlift': [],
  };
  Map<String, dynamic> _summary = {};

  static const _exercises = ['squat', 'bench', 'deadlift'];
  static const _exLabels  = {
    'squat': 'Squat', 'bench': 'Bench Press', 'deadlift': 'Deadlift',
  };
  static const _exIcons = {
    'squat':    Icons.arrow_downward_rounded,
    'bench':    Icons.fitness_center_rounded,
    'deadlift': Icons.arrow_upward_rounded,
  };
  static const _exColors = {
    'squat':    AppColors.cyan,
    'bench':    AppColors.amber,
    'deadlift': AppColors.purple,
  };

  @override
  void initState() {
    super.initState();
    _tab = TabController(length: 3, vsync: this);
    _loadAll();
    _liftWeightCtrl.addListener(_updateOrm);
    _repsCtrl.addListener(_updateOrm);
  }

  @override
  void dispose() {
    _tab.dispose();
    _nameCtrl.dispose(); _ageCtrl.dispose();
    _heightCtrl.dispose(); _weightCtrl.dispose();
    _liftWeightCtrl.dispose(); _repsCtrl.dispose();
    _setsCtrl.dispose(); _notesCtrl.dispose();
    super.dispose();
  }

  // ── Data loading ────────────────────────────────────────────────────────────

  Future<void> _loadAll() async {
    setState(() => _loading = true);
    await Future.wait([_loadProfile(), _loadHistory(), _loadSummary()]);
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _loadProfile() async {
    final d = await SupabaseDBService.getProfile();
    if (d != null && mounted) {
      setState(() {
        _nameCtrl.text   = d['name']       as String? ?? '';
        _ageCtrl.text    = '${d['age']     ?? ''}';
        _heightCtrl.text = '${d['height_cm'] ?? ''}';
        _weightCtrl.text = '${d['weight_kg'] ?? ''}';
        _bmi = d['bmi'] != null ? (d['bmi'] as num).toDouble() : null;
      });
    }
  }

  Future<void> _loadHistory() async {
    final raw = await SupabaseDBService.getHistory();
    if (mounted) {
      setState(() {
        _history = {
          'squat':    raw['squat']!.map(LiftEntry.fromJson).toList(),
          'bench':    raw['bench']!.map(LiftEntry.fromJson).toList(),
          'deadlift': raw['deadlift']!.map(LiftEntry.fromJson).toList(),
        };
      });
    }
  }

  Future<void> _loadSummary() async {
    final s = await SupabaseDBService.getSummary();
    if (mounted) setState(() => _summary = s);
  }

  // ── Save profile ────────────────────────────────────────────────────────────

  Future<void> _saveProfile() async {
    final bmi = await SupabaseDBService.saveProfile(
      name:   _nameCtrl.text.trim(),
      age:    int.tryParse(_ageCtrl.text),
      height: double.tryParse(_heightCtrl.text),
      weight: double.tryParse(_weightCtrl.text),
    );
    if (!mounted) return;
    if (bmi != null || _bmi != null) {
      setState(() => _bmi = bmi ?? _bmi);
      _snack('Profile saved ✓', AppColors.green);
    } else {
      _snack('Error saving profile', AppColors.red);
    }
  }

  // ── Log session ─────────────────────────────────────────────────────────────

  Future<void> _logSession() async {
    final w = double.tryParse(_liftWeightCtrl.text);
    final r = int.tryParse(_repsCtrl.text);
    final s = int.tryParse(_setsCtrl.text);

    if (w == null || r == null || s == null) {
      _snack('Fill in weight, reps and sets', AppColors.orange);
      return;
    }

    final orm = await SupabaseDBService.logSession(
      exercise: _selExercise,
      weight:   w,
      reps:     r,
      sets:     s,
      notes:    _notesCtrl.text.trim().isEmpty ? null : _notesCtrl.text.trim(),
    );

    if (!mounted) return;
    if (orm != null) {
      _snack('Logged! 1RM: ${orm.toStringAsFixed(1)} kg ✓', AppColors.green);
      _liftWeightCtrl.clear();
      _repsCtrl.clear();
      _setsCtrl.clear();
      _notesCtrl.clear();
      setState(() => _calcOrm = null);
      await _loadAll();
    } else {
      _snack('Error logging session', AppColors.red);
    }
  }

  void _updateOrm() {
    final w = double.tryParse(_liftWeightCtrl.text);
    final r = int.tryParse(_repsCtrl.text);
    if (w != null && r != null && r > 0) {
      setState(() => _calcOrm = r == 1
          ? w
          : double.parse((w * (1 + r / 30)).toStringAsFixed(1)));
    } else {
      setState(() => _calcOrm = null);
    }
  }

  void _snack(String msg, Color color) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg,
          style: const TextStyle(color: Colors.black, fontWeight: FontWeight.w700)),
      backgroundColor: color,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ));
  }

  String _bmiCategory(double bmi) {
    if (bmi < 18.5) return 'Underweight';
    if (bmi < 25)   return 'Normal';
    if (bmi < 30)   return 'Overweight';
    return 'Obese';
  }

  Color _bmiColor(double bmi) {
    if (bmi < 18.5) return AppColors.amber;
    if (bmi < 25)   return AppColors.green;
    if (bmi < 30)   return AppColors.orange;
    return AppColors.red;
  }

  // ── Build ───────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        backgroundColor: AppColors.bg,
        title: const Text('Progress Tracker',
            style: TextStyle(color: AppColors.textPrimary,
                fontWeight: FontWeight.w800)),
        bottom: TabBar(
          controller: _tab,
          indicatorColor: AppColors.cyan,
          indicatorWeight: 2,
          labelColor: AppColors.cyan,
          unselectedLabelColor: AppColors.textMuted,
          labelStyle: const TextStyle(
              fontSize: 12, fontWeight: FontWeight.w700),
          tabs: const [
            Tab(text: 'PROFILE'),
            Tab(text: 'LOG'),
            Tab(text: 'PROGRESS'),
          ],
        ),
      ),
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(color: AppColors.cyan))
          : TabBarView(
              controller: _tab,
              children: [_profileTab(), _logTab(), _progressTab()],
            ),
    );
  }

  // ── Tab 1: Profile ──────────────────────────────────────────────────────────

  Widget _profileTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        if (_bmi != null) ...[_bmiCard(_bmi!), const SizedBox(height: 20)],

        _label('PERSONAL INFO'),
        const SizedBox(height: 10),
        _card(Column(children: [
          _field('Name', _nameCtrl, Icons.person_rounded, TextInputType.name),
          const SizedBox(height: 12),
          _field('Age', _ageCtrl, Icons.cake_rounded, TextInputType.number),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(child: _field('Height (cm)', _heightCtrl,
                Icons.height_rounded, TextInputType.number)),
            const SizedBox(width: 12),
            Expanded(child: _field('Weight (kg)', _weightCtrl,
                Icons.monitor_weight_rounded, TextInputType.number)),
          ]),
        ])),

        const SizedBox(height: 20),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.cyan,
              foregroundColor: Colors.black,
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14)),
            ),
            onPressed: _saveProfile,
            child: const Text('Save Profile',
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
          ),
        ),

        const SizedBox(height: 28),
        _label('YOUR BEST LIFTS'),
        const SizedBox(height: 10),
        ..._exercises.map((ex) => _bestCard(ex)),
      ]),
    );
  }

  Widget _bmiCard(double bmi) {
    final cat   = _bmiCategory(bmi);
    final color = _bmiColor(bmi);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: color.withOpacity(0.08),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Row(children: [
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('BMI', style: TextStyle(color: AppColors.textMuted,
              fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 2)),
          const SizedBox(height: 4),
          Text(bmi.toStringAsFixed(1),
              style: TextStyle(color: color, fontSize: 36,
                  fontWeight: FontWeight.w900)),
          Text(cat, style: TextStyle(color: color, fontSize: 14,
              fontWeight: FontWeight.w700)),
        ]),
        const Spacer(),
        _bmiGauge(bmi, color),
      ]),
    );
  }

  Widget _bmiGauge(double bmi, Color color) {
    final pct = ((bmi - 10) / 30).clamp(0.0, 1.0);
    return SizedBox(
      width: 80, height: 80,
      child: Stack(alignment: Alignment.center, children: [
        CircularProgressIndicator(
          value: pct,
          strokeWidth: 8,
          backgroundColor: AppColors.cardBorder,
          valueColor: AlwaysStoppedAnimation(color),
        ),
        Icon(Icons.person_rounded, color: color, size: 28),
      ]),
    );
  }

  Widget _bestCard(String ex) {
    final lifts    = _summary['lifts'] as Map? ?? {};
    final data     = lifts[ex] as Map?;
    final color    = _exColors[ex]!;
    final bestOrm  = data != null && data['best_orm'] != null
        ? (data['best_orm'] as num).toDouble()
        : null;
    final sessions = data != null ? data['sessions'] as int : 0;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Row(children: [
        Container(
          width: 44, height: 44,
          decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(_exIcons[ex], color: color, size: 22),
        ),
        const SizedBox(width: 14),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start,
            children: [
          Text(_exLabels[ex]!, style: const TextStyle(
              color: AppColors.textPrimary, fontWeight: FontWeight.w700)),
          Text('$sessions sessions logged',
              style: const TextStyle(
                  color: AppColors.textMuted, fontSize: 12)),
        ])),
        Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Text(bestOrm != null
                  ? '${bestOrm.toStringAsFixed(1)}kg'
                  : '--',
              style: TextStyle(color: color, fontSize: 20,
                  fontWeight: FontWeight.w900)),
          const Text('best 1RM', style: TextStyle(
              color: AppColors.textMuted, fontSize: 11)),
        ]),
      ]),
    );
  }

  // ── Tab 2: Log Session ──────────────────────────────────────────────────────

  Widget _logTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [

        _label('EXERCISE'),
        const SizedBox(height: 10),
        Row(children: _exercises.map((ex) {
          final sel   = _selExercise == ex;
          final color = _exColors[ex]!;
          return Expanded(child: GestureDetector(
            onTap: () => setState(() => _selExercise = ex),
            child: Container(
              margin: EdgeInsets.only(right: ex != 'deadlift' ? 8 : 0),
              padding: const EdgeInsets.symmetric(vertical: 14),
              decoration: BoxDecoration(
                color: sel ? color.withOpacity(0.15) : AppColors.card,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                    color: sel ? color : AppColors.cardBorder,
                    width: sel ? 2 : 1),
              ),
              child: Column(children: [
                Icon(_exIcons[ex],
                    color: sel ? color : AppColors.textMuted, size: 22),
                const SizedBox(height: 4),
                Text(_exLabels[ex]!, style: TextStyle(
                    color: sel ? color : AppColors.textMuted,
                    fontSize: 10, fontWeight: FontWeight.w700)),
              ]),
            ),
          ));
        }).toList()),

        const SizedBox(height: 24),
        _label('SET DETAILS'),
        const SizedBox(height: 10),
        _card(Column(children: [
          Row(children: [
            Expanded(child: _field('Weight (kg)', _liftWeightCtrl,
                Icons.fitness_center_rounded, TextInputType.number)),
            const SizedBox(width: 12),
            Expanded(child: _field('Reps', _repsCtrl,
                Icons.repeat_rounded, TextInputType.number)),
            const SizedBox(width: 12),
            Expanded(child: _field('Sets', _setsCtrl,
                Icons.layers_rounded, TextInputType.number)),
          ]),
          if (_calcOrm != null) ...[
            const SizedBox(height: 16),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.green.withOpacity(0.08),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                    color: AppColors.green.withOpacity(0.3)),
              ),
              child: Row(children: [
                const Icon(Icons.emoji_events_rounded,
                    color: AppColors.green, size: 20),
                const SizedBox(width: 10),
                Column(crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                  const Text('Estimated 1RM (Epley)',
                      style: TextStyle(
                          color: AppColors.textMuted, fontSize: 11)),
                  Text('$_calcOrm kg',
                      style: const TextStyle(color: AppColors.green,
                          fontSize: 22, fontWeight: FontWeight.w900)),
                ]),
              ]),
            ),
          ],
          const SizedBox(height: 12),
          _field('Notes (optional)', _notesCtrl,
              Icons.note_rounded, TextInputType.text),
        ])),

        const SizedBox(height: 20),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: _exColors[_selExercise],
              foregroundColor: Colors.black,
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14)),
            ),
            icon: const Icon(Icons.add_rounded, size: 20),
            label: Text('Log ${_exLabels[_selExercise]} Session',
                style: const TextStyle(
                    fontWeight: FontWeight.w800, fontSize: 15)),
            onPressed: _logSession,
          ),
        ),

        const SizedBox(height: 28),
        _label('RECENT SESSIONS'),
        const SizedBox(height: 10),
        ..._recentSessions(),
      ]),
    );
  }

  List<Widget> _recentSessions() {
    final all = <Map<String, dynamic>>[];
    for (final ex in _exercises) {
      for (final e in _history[ex]!) {
        all.add({'ex': ex, 'entry': e});
      }
    }
    all.sort((a, b) => (b['entry'] as LiftEntry).date
        .compareTo((a['entry'] as LiftEntry).date));
    final recent = all.take(5).toList();

    if (recent.isEmpty) {
      return [Center(child: Padding(
        padding: const EdgeInsets.all(20),
        child: Text('No sessions yet — log your first lift!',
            style: const TextStyle(color: AppColors.textMuted)),
      ))];
    }

    return recent.map((item) {
      final ex    = item['ex'] as String;
      final e     = item['entry'] as LiftEntry;
      final color = _exColors[ex]!;
      return Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.cardBorder),
        ),
        child: Row(children: [
          Icon(_exIcons[ex], color: color, size: 18),
          const SizedBox(width: 10),
          Expanded(child: Column(
              crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(_exLabels[ex]!, style: const TextStyle(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w600, fontSize: 13)),
            Text('${e.weightKg}kg × ${e.reps} reps '
                '× ${e.sets} sets  •  ${e.date}',
                style: const TextStyle(
                    color: AppColors.textMuted, fontSize: 11)),
          ])),
          Text('${e.orm.toStringAsFixed(1)}kg',
              style: TextStyle(
                  color: color, fontWeight: FontWeight.w800)),
        ]),
      );
    }).toList();
  }

  // ── Tab 3: Progress Charts ──────────────────────────────────────────────────

  Widget _progressTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start,
          children: _exercises.map((ex) => _ormChart(ex)).toList()),
    );
  }

  Widget _ormChart(String ex) {
    final entries = _history[ex]!;
    final color   = _exColors[ex]!;

    return Container(
      margin: const EdgeInsets.only(bottom: 24),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(_exIcons[ex], color: color, size: 18),
          const SizedBox(width: 8),
          Text(_exLabels[ex]!, style: TextStyle(color: color,
              fontWeight: FontWeight.w800, fontSize: 15)),
          const Spacer(),
          if (entries.isNotEmpty)
            Text(
                'Best: ${entries.map((e) => e.orm).reduce((a, b) => a > b ? a : b).toStringAsFixed(1)}kg',
                style: TextStyle(color: color, fontSize: 12,
                    fontWeight: FontWeight.w700)),
        ]),
        const SizedBox(height: 16),
        entries.isEmpty
            ? Container(
                height: 80,
                alignment: Alignment.center,
                child: Text(
                    'No data yet — log a ${_exLabels[ex]} session',
                    style: const TextStyle(
                        color: AppColors.textMuted, fontSize: 13)),
              )
            : _simpleChart(entries, color),
      ]),
    );
  }

  Widget _simpleChart(List<LiftEntry> entries, Color color) {
    final maxOrm = entries.map((e) => e.orm).reduce((a, b) => a > b ? a : b);
    final minOrm = entries.map((e) => e.orm).reduce((a, b) => a < b ? a : b);
    final range  = (maxOrm - minOrm).clamp(1.0, double.infinity);

    return SizedBox(
      height: 120,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: entries.map((e) {
          final pct = (e.orm - minOrm) / range;
          final h   = 20.0 + (pct * 80);
          return Expanded(child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Text('${e.orm.toInt()}',
                    style: TextStyle(color: color, fontSize: 8,
                        fontWeight: FontWeight.w700)),
                const SizedBox(height: 2),
                Container(
                  height: h,
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.7),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                const SizedBox(height: 4),
                Text(e.date.substring(5),
                    style: const TextStyle(
                        color: AppColors.textMuted, fontSize: 8)),
              ],
            ),
          ));
        }).toList(),
      ),
    );
  }

  // ── Helpers ─────────────────────────────────────────────────────────────────

  Widget _label(String t) => Text(t,
      style: const TextStyle(color: AppColors.textMuted, fontSize: 11,
          fontWeight: FontWeight.w700, letterSpacing: 2));

  Widget _card(Widget child) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: AppColors.card,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: AppColors.cardBorder),
    ),
    child: child,
  );

  Widget _field(String hint, TextEditingController ctrl,
      IconData icon, TextInputType type) {
    return TextField(
      controller: ctrl,
      keyboardType: type,
      style: const TextStyle(color: AppColors.textPrimary, fontSize: 14),
      inputFormatters: type == TextInputType.number
          ? [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))]
          : [],
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(
            color: AppColors.textMuted, fontSize: 13),
        prefixIcon: Icon(icon, color: AppColors.textMuted, size: 18),
        filled: true,
        fillColor: AppColors.bg,
        contentPadding: const EdgeInsets.symmetric(
            horizontal: 12, vertical: 12),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: AppColors.cardBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: AppColors.cardBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: AppColors.cyan),
        ),
      ),
    );
  }
}
