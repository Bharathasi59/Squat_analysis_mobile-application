import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({Key? key}) : super(key: key);

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late final TextEditingController _urlCtrl;
  bool    _testing      = false;
  bool    _audioEnabled = true;   // read/write via SharedPreferences
  String? _statusMsg;
  bool    _statusOk = false;

  @override
  void initState() {
    super.initState();
    _urlCtrl = TextEditingController(text: ApiService.baseUrl);
    _loadAudioPref();
  }

  Future<void> _loadAudioPref() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() => _audioEnabled = prefs.getBool('audio_alert') ?? true);
  }

  Future<void> _saveAudioPref(bool val) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('audio_alert', val);
  }

  Future<void> _testConnection() async {
    setState(() { _testing = true; _statusMsg = null; });
    final ok = await ApiService.testConnection(_urlCtrl.text.trim());
    setState(() {
      _testing   = false;
      _statusOk  = ok;
      _statusMsg = ok
          ? '✓  Connected successfully'
          : '✗  Cannot reach server — check IP and Wi-Fi';
    });
  }

  Future<void> _saveUrl() async {
    await ApiService.setBaseUrl(_urlCtrl.text.trim());
    setState(() { _statusOk = true; _statusMsg = 'URL saved!'; });
  }

  @override
  void dispose() {
    _urlCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        backgroundColor: AppColors.bg,
        title: const Text('Settings'),
        iconTheme: const IconThemeData(color: AppColors.textPrimary),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [

          // ── Section: Network ──────────────────────────────────────────────
          _sectionLabel('NETWORK'),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: _cardDecor(),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [

              const Text('Backend Server URL',
                  style: TextStyle(color: AppColors.textPrimary,
                      fontSize: 14, fontWeight: FontWeight.w700)),
              const SizedBox(height: 4),
              const Text(
                'Phone and PC must be on the same Wi-Fi.\n'
                'Run start.sh on your PC — it prints the IP to use here.',
                style: TextStyle(color: AppColors.textSecondary,
                    fontSize: 12, height: 1.5),
              ),
              const SizedBox(height: 14),

              // URL field
              TextField(
                controller: _urlCtrl,
                style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 14,
                    fontFamily: 'monospace'),
                decoration: InputDecoration(
                  hintText: 'http://192.168.x.x:8000',
                  hintStyle: const TextStyle(color: AppColors.textMuted),
                  filled: true,
                  fillColor: AppColors.bg,
                  contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14, vertical: 12),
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
                  prefixIcon: const Icon(Icons.dns_rounded,
                      color: AppColors.textMuted, size: 18),
                ),
                keyboardType: TextInputType.url,
              ),

              const SizedBox(height: 12),

              // Test + Save buttons
              Row(children: [
                Expanded(
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: AppColors.cardBorder),
                      foregroundColor: AppColors.textPrimary,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10)),
                    ),
                    icon: _testing
                        ? const SizedBox(width: 14, height: 14,
                            child: CircularProgressIndicator(
                                color: AppColors.cyan, strokeWidth: 2))
                        : const Icon(Icons.wifi_find_rounded, size: 18),
                    label: const Text('Test', style: TextStyle(fontSize: 13)),
                    onPressed: _testing ? null : _testConnection,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.cyan,
                      foregroundColor: Colors.black,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10)),
                    ),
                    icon: const Icon(Icons.save_rounded, size: 18),
                    label: const Text('Save', style: TextStyle(
                        fontSize: 13, fontWeight: FontWeight.w700)),
                    onPressed: _saveUrl,
                  ),
                ),
              ]),

              // Status message
              if (_statusMsg != null) ...[
                const SizedBox(height: 10),
                Text(_statusMsg!,
                    style: TextStyle(
                        color: _statusOk ? AppColors.green : AppColors.red,
                        fontSize: 13,
                        fontWeight: FontWeight.w600)),
              ],
            ]),
          ),

          const SizedBox(height: 24),

          // ── Section: Audio ────────────────────────────────────────────────
          _sectionLabel('AUDIO'),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: _cardDecor(),
            child: Row(children: [
              Container(
                width: 40, height: 40,
                decoration: BoxDecoration(
                  color: AppColors.cyan.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.volume_up_rounded,
                    color: AppColors.cyan, size: 20),
              ),
              const SizedBox(width: 14),
              const Expanded(child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Audio Alert',
                      style: TextStyle(color: AppColors.textPrimary,
                          fontSize: 14, fontWeight: FontWeight.w700)),
                  SizedBox(height: 2),
                  Text('Beep when posture is incorrect',
                      style: TextStyle(color: AppColors.textSecondary,
                          fontSize: 12)),
                ],
              )),
              Switch(
                value: _audioEnabled,
                activeColor: AppColors.cyan,
                inactiveThumbColor: AppColors.textMuted,
                inactiveTrackColor: AppColors.cardBorder,
                onChanged: (v) {
                  setState(() => _audioEnabled = v);
                  _saveAudioPref(v);
                },
              ),
            ]),
          ),

          const SizedBox(height: 24),

          // ── Section: Setup guide ──────────────────────────────────────────
          _sectionLabel('QUICK SETUP GUIDE'),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: _cardDecor(),
            child: Column(children: [
              _step('1', 'Run ', 'start.sh', ' on your PC'),
              _step('2', 'Note the ', 'Mobile IP', ' printed in the terminal'),
              _step('3', 'Paste it in the URL field above (e.g. ', 'http://192.168.1.42:8000', ')'),
              _step('4', 'Tap ', 'Test', ' → ', extra: 'Save'),
            ]),
          ),

          const SizedBox(height: 32),
        ],
      ),
    );
  }

  BoxDecoration _cardDecor() => BoxDecoration(
    color: AppColors.card,
    borderRadius: BorderRadius.circular(16),
    border: Border.all(color: AppColors.cardBorder),
  );

  Widget _sectionLabel(String t) => Text(t,
      style: const TextStyle(color: AppColors.textMuted, fontSize: 11,
          fontWeight: FontWeight.w700, letterSpacing: 2));

  Widget _step(String num, String pre, String bold, String post,
      {String? extra, String? extra2}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(
          width: 24, height: 24,
          decoration: BoxDecoration(
            color: AppColors.cyan.withOpacity(0.12),
            shape: BoxShape.circle,
          ),
          child: Center(child: Text(num,
              style: const TextStyle(color: AppColors.cyan, fontSize: 11,
                  fontWeight: FontWeight.w800))),
        ),
        const SizedBox(width: 10),
        Expanded(child: RichText(text: TextSpan(
          style: const TextStyle(color: AppColors.textSecondary,
              fontSize: 13, height: 1.5),
          children: [
            TextSpan(text: pre),
            TextSpan(text: bold,
                style: const TextStyle(color: AppColors.cyan,
                    fontWeight: FontWeight.w700)),
            TextSpan(text: post),
            if (extra != null) ...[
              TextSpan(text: extra,
                  style: const TextStyle(color: AppColors.cyan,
                      fontWeight: FontWeight.w700)),
              TextSpan(text: extra2 ?? ''),
            ],
          ],
        ))),
      ]),
    );
  }
}
