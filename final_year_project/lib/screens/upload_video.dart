import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'package:image_picker/image_picker.dart';

import '../services/api_service.dart';

class UploadVideo extends StatefulWidget {
  const UploadVideo({Key? key}) : super(key: key);

  @override
  State<UploadVideo> createState() => _UploadVideoState();
}

class _UploadVideoState extends State<UploadVideo> {
  File?   _video;
  bool    _isUploading = false;
  Map<String, dynamic>? _result;
  String? _error;

  // ── Pick video ──────────────────────────────────────────────────────────────
  Future<void> _pickVideo() async {
    final picked = await ImagePicker().pickVideo(source: ImageSource.gallery);
    if (picked == null) return;
    setState(() {
      _video  = File(picked.path);
      _result = null;
      _error  = null;
    });
  }

  // ── Upload & analyse ────────────────────────────────────────────────────────
  Future<void> _uploadVideo() async {
    if (_video == null) return;
    setState(() { _isUploading = true; _result = null; _error = null; });

    try {
      final request = http.MultipartRequest(
        'POST',
        Uri.parse('${ApiService.baseUrl}/upload'),
      );
      request.files.add(await http.MultipartFile.fromPath(
        'file',
        _video!.path,
        contentType: MediaType('video', 'mp4'),
      ));

      final streamed = await request.send().timeout(const Duration(seconds: 120));
      final body     = await streamed.stream.bytesToString();

      if (streamed.statusCode == 200) {
        setState(() => _result = jsonDecode(body) as Map<String, dynamic>);
      } else {
        setState(() => _error = 'Server error (${streamed.statusCode})');
      }
    } catch (e) {
      setState(() => _error = 'Upload failed — check your network connection');
    } finally {
      setState(() => _isUploading = false);
    }
  }

  // ── Build ───────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F0F0F),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0F0F0F),
        title: const Text('Video Analysis',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _videoPickerCard(),
            const SizedBox(height: 16),
            _uploadButton(),
            const SizedBox(height: 20),
            if (_error != null)     _errorCard(_error!),
            if (_isUploading)       _loadingCard(),
            if (_result != null)    _resultsSection(_result!),
          ],
        ),
      ),
    );
  }

  // ── Video picker card ───────────────────────────────────────────────────────
  Widget _videoPickerCard() {
    return GestureDetector(
      onTap: _pickVideo,
      child: Container(
        height: 140,
        decoration: BoxDecoration(
          color: const Color(0xFF1C1C1C),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: _video != null ? Colors.greenAccent : Colors.white24,
            width: 1.5,
          ),
        ),
        child: _video == null
            ? const Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.video_library_outlined,
                      size: 44, color: Colors.white38),
                  SizedBox(height: 10),
                  Text('Tap to pick a video',
                      style: TextStyle(color: Colors.white38, fontSize: 14)),
                ],
              )
            : Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.check_circle_outline,
                      size: 36, color: Colors.greenAccent),
                  const SizedBox(height: 8),
                  Text(
                    _video!.path.split('/').last,
                    style: const TextStyle(color: Colors.white70, fontSize: 13),
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 4),
                  const Text('Tap to change',
                      style: TextStyle(color: Colors.white30, fontSize: 11)),
                ],
              ),
      ),
    );
  }

  // ── Upload button ───────────────────────────────────────────────────────────
  Widget _uploadButton() {
    return ElevatedButton.icon(
      onPressed: (_video == null || _isUploading) ? null : _uploadVideo,
      icon: const Icon(Icons.analytics_outlined),
      label: const Text('Analyse Squat', style: TextStyle(fontSize: 16)),
      style: ElevatedButton.styleFrom(
        backgroundColor: Colors.greenAccent,
        foregroundColor: Colors.black,
        disabledBackgroundColor: Colors.white12,
        disabledForegroundColor: Colors.white30,
        padding: const EdgeInsets.symmetric(vertical: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  // ── Loading card ────────────────────────────────────────────────────────────
  Widget _loadingCard() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: const Color(0xFF1C1C1C),
        borderRadius: BorderRadius.circular(16),
      ),
      child: const Column(
        children: [
          CircularProgressIndicator(color: Colors.greenAccent),
          SizedBox(height: 16),
          Text('Analysing your squat...',
              style: TextStyle(color: Colors.white70, fontSize: 14)),
          SizedBox(height: 4),
          Text('This may take up to 30 seconds',
              style: TextStyle(color: Colors.white30, fontSize: 12)),
        ],
      ),
    );
  }

  // ── Error card ──────────────────────────────────────────────────────────────
  Widget _errorCard(String msg) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.red.shade900.withOpacity(0.4),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.redAccent.withOpacity(0.5)),
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline, color: Colors.redAccent),
          const SizedBox(width: 10),
          Expanded(child: Text(msg,
              style: const TextStyle(color: Colors.white70, fontSize: 13))),
        ],
      ),
    );
  }

  // ── Full results section ────────────────────────────────────────────────────
  Widget _resultsSection(Map<String, dynamic> r) {
    final score    = r['score']   as int? ?? 0;
    final grade    = r['grade']   as String? ?? '';
    final posture  = r['posture'] as String? ?? '';
    final reps     = r['reps_detected'] as int? ?? 0;
    final pct      = r['correct_frames_pct'] as double? ?? 0.0;
    final corrections = List<String>.from(r['corrections'] ?? []);
    final stats    = r['stats']   as Map<String, dynamic>? ?? {};

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Score ring
        _scoreCard(score, grade, posture),
        const SizedBox(height: 12),

        // Quick stats row
        Row(children: [
          Expanded(child: _statChip('REPS',    '$reps',       Icons.repeat)),
          const SizedBox(width: 8),
          Expanded(child: _statChip('CORRECT', '${pct.toStringAsFixed(0)}%', Icons.verified_outlined)),
          const SizedBox(width: 8),
          Expanded(child: _statChip('FRAMES',  '${r['frames_analysed']}', Icons.video_file_outlined)),
        ]),
        const SizedBox(height: 12),

        // Detailed stats
        if (stats.isNotEmpty) _statsCard(stats),
        const SizedBox(height: 12),

        // Corrections
        _correctionsCard(corrections),
      ],
    );
  }

  // ── Score ring card ─────────────────────────────────────────────────────────
  Widget _scoreCard(int score, String grade, String posture) {
    Color scoreColor;
    if (score >= 85)      scoreColor = Colors.greenAccent;
    else if (score >= 70) scoreColor = Colors.lightGreenAccent;
    else if (score >= 50) scoreColor = Colors.orangeAccent;
    else                  scoreColor = Colors.redAccent;

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 20),
      decoration: BoxDecoration(
        color: const Color(0xFF1C1C1C),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: scoreColor.withOpacity(0.4), width: 1.5),
      ),
      child: Row(
        children: [
          // Score circle
          SizedBox(
            width: 90, height: 90,
            child: Stack(
              alignment: Alignment.center,
              children: [
                SizedBox(
                  width: 90, height: 90,
                  child: CircularProgressIndicator(
                    value: score / 100,
                    strokeWidth: 7,
                    backgroundColor: Colors.white12,
                    valueColor: AlwaysStoppedAnimation(scoreColor),
                  ),
                ),
                Text('$score',
                    style: TextStyle(
                      color: scoreColor,
                      fontSize: 26,
                      fontWeight: FontWeight.bold,
                    )),
              ],
            ),
          ),
          const SizedBox(width: 20),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(grade,
                  style: TextStyle(
                      color: scoreColor, fontSize: 22,
                      fontWeight: FontWeight.bold)),
              const SizedBox(height: 4),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                decoration: BoxDecoration(
                  color: posture == 'CORRECT'
                      ? Colors.green.withOpacity(0.2)
                      : Colors.red.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: posture == 'CORRECT' ? Colors.greenAccent : Colors.redAccent,
                  ),
                ),
                child: Text(posture,
                    style: TextStyle(
                      color: posture == 'CORRECT' ? Colors.greenAccent : Colors.redAccent,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    )),
              ),
              const SizedBox(height: 6),
              const Text('Overall squat score',
                  style: TextStyle(color: Colors.white38, fontSize: 12)),
            ],
          ),
        ],
      ),
    );
  }

  // ── Quick stat chip ─────────────────────────────────────────────────────────
  Widget _statChip(String label, String value, IconData icon) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0xFF1C1C1C),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Icon(icon, color: Colors.white38, size: 18),
          const SizedBox(height: 4),
          Text(value,
              style: const TextStyle(
                  color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
          Text(label,
              style: const TextStyle(color: Colors.white38, fontSize: 10,
                  letterSpacing: 1)),
        ],
      ),
    );
  }

  // ── Detailed stats card ─────────────────────────────────────────────────────
  Widget _statsCard(Map<String, dynamic> stats) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF1C1C1C),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('DETAILED STATS',
              style: TextStyle(
                  color: Colors.white38, fontSize: 11, letterSpacing: 1.5)),
          const SizedBox(height: 12),
          _statRow('Avg knee angle',  '${stats['avg_knee_angle']}°',  _kneeColor(stats['avg_knee_angle'])),
          _statRow('Min knee angle',  '${stats['min_knee_angle']}°',  Colors.white70),
          _statRow('Max knee angle',  '${stats['max_knee_angle']}°',  Colors.white70),
          _statRow('Spine angle',     '${stats['avg_spine_angle']}°', _spineColor(stats['avg_spine_angle'])),
          _statRow('L/R symmetry',    '${stats['avg_symmetry']}°',    _symColor(stats['avg_symmetry'])),
          _statRow('Knee lateral',    '${stats['avg_knee_lateral']}px', _lateralColor(stats['avg_knee_lateral'])),
        ],
      ),
    );
  }

  Widget _statRow(String label, String value, Color valueColor) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: Colors.white54, fontSize: 13)),
          Text(value, style: TextStyle(
              color: valueColor, fontSize: 13, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }

  Color _kneeColor(dynamic v)    => (v >= 70 && v <= 100) ? Colors.greenAccent : Colors.orangeAccent;
  Color _spineColor(dynamic v)   => (v >= 80 && v <= 95)  ? Colors.greenAccent : Colors.orangeAccent;
  Color _symColor(dynamic v)     => (v < 10) ? Colors.greenAccent : (v < 20 ? Colors.orangeAccent : Colors.redAccent);
  Color _lateralColor(dynamic v) => (v < 25) ? Colors.greenAccent : (v < 45 ? Colors.orangeAccent : Colors.redAccent);

  // ── Corrections card ────────────────────────────────────────────────────────
  Widget _correctionsCard(List<String> corrections) {
    final isGood = corrections.length == 1 &&
        corrections[0].startsWith('Great');

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF1C1C1C),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isGood
              ? Colors.greenAccent.withOpacity(0.3)
              : Colors.orangeAccent.withOpacity(0.3),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Icon(
              isGood ? Icons.check_circle_outline : Icons.tips_and_updates_outlined,
              color: isGood ? Colors.greenAccent : Colors.orangeAccent,
              size: 18,
            ),
            const SizedBox(width: 8),
            Text(
              isGood ? 'FEEDBACK' : 'CORRECTIONS',
              style: TextStyle(
                color: isGood ? Colors.greenAccent : Colors.orangeAccent,
                fontSize: 11,
                fontWeight: FontWeight.bold,
                letterSpacing: 1.5,
              ),
            ),
          ]),
          const SizedBox(height: 12),
          ...corrections.asMap().entries.map((e) => Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  margin: const EdgeInsets.only(top: 3),
                  width: 20,
                  height: 20,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: isGood
                        ? Colors.greenAccent.withOpacity(0.15)
                        : Colors.orangeAccent.withOpacity(0.15),
                    shape: BoxShape.circle,
                  ),
                  child: Text(
                    '${e.key + 1}',
                    style: TextStyle(
                      color: isGood ? Colors.greenAccent : Colors.orangeAccent,
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(e.value,
                      style: const TextStyle(
                          color: Colors.white70, fontSize: 13, height: 1.4)),
                ),
              ],
            ),
          )),
        ],
      ),
    );
  }
}