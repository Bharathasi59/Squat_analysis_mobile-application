import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
 
import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
 
import '../theme/app_theme.dart';
 
// ── Skeleton painter ───────────────────────────────────────────────────────────
class SkeletonPainter extends CustomPainter {
  final List<dynamic> landmarks; // normalized [x,y] 0.0–1.0
  final bool mirrorX; // true = flip X (back camera on Android needs this)
 
  static const List<List<int>> connections = [
    [11, 12],           // shoulders
    [11, 23], [12, 24], // shoulder → hip
    [23, 24],           // hips
    [23, 25], [24, 26], // hip → knee
    [25, 27], [26, 28], // knee → ankle
    [11, 13], [12, 14], // shoulder → elbow
    [13, 15], [14, 16], // elbow → wrist
  ];
 
  const SkeletonPainter({
    required this.landmarks,
    this.mirrorX = true, // ✅ default true — fixes inverted skeleton on Android
  });
 
  @override
  void paint(Canvas canvas, Size size) {
    if (landmarks.isEmpty) return;
 
    final bonePaint = Paint()
      ..color       = Colors.greenAccent.withOpacity(0.9)
      ..strokeWidth = 3.0
      ..strokeCap   = StrokeCap.round;
 
    final jointFill = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.fill;
 
    final jointRing = Paint()
      ..color       = Colors.greenAccent
      ..style       = PaintingStyle.stroke
      ..strokeWidth = 2.0;
 
    // ✅ If mirrorX: flip x so (1 - x) * width mirrors the skeleton
    // This corrects the inversion caused by camera frame vs preview mismatch
    Offset pt(int i) {
      final x = (landmarks[i][0] as num).toDouble();
      final y = (landmarks[i][1] as num).toDouble();
      return Offset(
        (mirrorX ? (1.0 - x) : x) * size.width,
        y * size.height,
      );
    }
 
    for (final conn in connections) {
      final i = conn[0], j = conn[1];
      if (i >= landmarks.length || j >= landmarks.length) continue;
      canvas.drawLine(pt(i), pt(j), bonePaint);
    }
 
    for (int i = 0; i < landmarks.length; i++) {
      canvas.drawCircle(pt(i), 5.0, jointFill);
      canvas.drawCircle(pt(i), 5.0, jointRing);
    }
  }
 
  @override
  bool shouldRepaint(SkeletonPainter old) =>
      old.landmarks != landmarks || old.mirrorX != mirrorX;
}
 
// ── Screen ─────────────────────────────────────────────────────────────────────
class LiveCamera extends StatefulWidget {
  const LiveCamera({Key? key}) : super(key: key);
 
  @override
  State<LiveCamera> createState() => _LiveCameraState();
}
 
class _LiveCameraState extends State<LiveCamera> with WidgetsBindingObserver {
  CameraController? _controller;
  bool    _isInitialising = true;
  String? _initError;
  bool    _isBackCamera   = true; // track which camera is active
 
  bool _isProcessing = false;
  int  _frameIndex   = 0;
  static const int _frameSkip = 5;
 
  int    _repCount  = 0;
  String _form      = 'WAITING';
  int    _kneeAngle = 0;
  List   _landmarks = [];
  List<String> _feedback = [];
 
  // ⚠️ Your PC's LAN IP
  static const String _backendUrl = 'http://172.31.67.229:8000/live';
 
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
    WidgetsBinding.instance.addPostFrameCallback((_) => _initCamera());
  }
 
  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller?.stopImageStream();
    _controller?.dispose();
    SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
    super.dispose();
  }
 
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (_controller == null || !_controller!.value.isInitialized) return;
    if (state == AppLifecycleState.inactive) {
      _controller?.stopImageStream();
    } else if (state == AppLifecycleState.resumed) {
      _startImageStream();
    }
  }
 
  Future<void> _initCamera({bool useBack = true}) async {
    if (!mounted) return;
    setState(() { _isInitialising = true; _initError = null; });
 
    try {
      final cameras = await availableCameras().timeout(
        const Duration(seconds: 10),
        onTimeout: () => throw Exception('Camera timed out. Tap Retry.'),
      );
      if (cameras.isEmpty) throw Exception('No cameras found.');
 
      // Pick requested camera direction
      final direction = useBack
          ? CameraLensDirection.back
          : CameraLensDirection.front;
 
      final camera = cameras.firstWhere(
        (c) => c.lensDirection == direction,
        orElse: () => cameras[0],
      );
 
      _isBackCamera = camera.lensDirection == CameraLensDirection.back;
 
      final controller = CameraController(
        camera,
        ResolutionPreset.medium,
        enableAudio: false,
        imageFormatGroup: ImageFormatGroup.jpeg,
      );
 
      await controller.initialize().timeout(
        const Duration(seconds: 10),
        onTimeout: () => throw Exception('Camera took too long to open.'),
      );
 
      await controller.lockCaptureOrientation(DeviceOrientation.portraitUp);
 
      if (!mounted) { controller.dispose(); return; }
 
      // Dispose old controller cleanly
      await _controller?.stopImageStream();
      await _controller?.dispose();
 
      setState(() {
        _controller     = controller;
        _isInitialising = false;
      });
 
      _startImageStream();
 
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isInitialising = false;
        _initError = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }
 
  void _startImageStream() {
    _controller?.startImageStream((CameraImage image) {
      _frameIndex++;
      if (_frameIndex % _frameSkip != 0) return;
      if (_isProcessing) return;
      _isProcessing = true;
      _processFrame(image).whenComplete(() => _isProcessing = false);
    });
  }
 
  Future<void> _processFrame(CameraImage image) async {
    try {
      final Uint8List bytes = image.planes[0].bytes;
      final request = http.MultipartRequest('POST', Uri.parse(_backendUrl));
      request.files.add(http.MultipartFile.fromBytes(
        'file', bytes,
        filename: 'frame.jpg',
        contentType: MediaType('image', 'jpeg'),
      ));
 
      final streamed = await request.send()
          .timeout(const Duration(seconds: 2));
      if (streamed.statusCode != 200) return;
 
      final body = await streamed.stream.bytesToString();
      final data = jsonDecode(body) as Map<String, dynamic>;
 
      if (!mounted) return;
      setState(() {
        _repCount  = data['rep_count']  ?? _repCount;
        _form      = data['form']       ?? _form;
        _kneeAngle = data['knee_angle'] ?? _kneeAngle;
        _landmarks = data['landmarks']  ?? [];
        _feedback  = List<String>.from(data['feedback'] ?? []);
      });
    } catch (_) {}
  }
 
  Future<void> _resetCounter() async {
    try {
      await http.post(Uri.parse('$_backendUrl/reset'));
      if (!mounted) return;
      setState(() { _repCount = 0; _form = 'WAITING'; });
    } catch (_) {}
  }
 
  @override
  Widget build(BuildContext context) {
    if (_isInitialising)                              return _loadingView();
    if (_initError != null)                           return _errorView(_initError!);
    if (!(_controller?.value.isInitialized ?? false)) return _loadingView();
 
    final formColor = switch (_form) {
      'CORRECT'   => AppColors.green,
      'INCORRECT' => AppColors.red,
      'NO_PERSON' => AppColors.orange,
      _           => AppColors.textMuted,
    };
 
    // ✅ Back camera needs mirrorX=true to fix inverted skeleton
    // Front camera is already mirrored by the preview so mirrorX=false
    final bool mirrorSkeleton = _isBackCamera;
 
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        title: const Text('AI Squat Trainer',
            style: TextStyle(color: AppColors.textPrimary)),
        iconTheme: const IconThemeData(color: AppColors.textPrimary),
        actions: [
          // Camera flip button
          IconButton(
            icon: const Icon(Icons.flip_camera_android_rounded,
                color: AppColors.cyan),
            tooltip: 'Flip camera',
            onPressed: () => _initCamera(useBack: !_isBackCamera),
          ),
          // Reset reps button
          IconButton(
            icon: const Icon(Icons.refresh_rounded, color: AppColors.green),
            tooltip: 'Reset reps',
            onPressed: _resetCounter,
          ),
        ],
      ),
      body: Stack(
        fit: StackFit.expand,
        children: [
          CameraPreview(_controller!),
 
          // ✅ mirrorX flips skeleton X to match camera preview orientation
          if (_landmarks.isNotEmpty)
            LayoutBuilder(builder: (_, constraints) => CustomPaint(
              size: Size(constraints.maxWidth, constraints.maxHeight),
              painter: SkeletonPainter(
                landmarks: _landmarks,
                mirrorX: mirrorSkeleton,
              ),
            )),
 
          // HUD
          Positioned(
            top: 12, left: 12, right: 12,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _hudBadge('REPS',  '$_repCount',  AppColors.cyan),
                _hudBadge('FORM',  _form,          formColor),
                _hudBadge('ANGLE', '$_kneeAngle°', AppColors.orange),
              ],
            ),
          ),
 
          // Feedback
          if (_feedback.isNotEmpty)
            Positioned(
              bottom: 24, left: 16, right: 16,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: _feedback.map(_feedbackChip).toList(),
              ),
            ),
        ],
      ),
    );
  }
 
  Widget _loadingView() => Scaffold(
    backgroundColor: AppColors.bg,
    body: Center(child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
              color: AppColors.cyan.withOpacity(0.1),
              shape: BoxShape.circle),
          child: const Icon(Icons.videocam_rounded,
              color: AppColors.cyan, size: 40),
        ),
        const SizedBox(height: 24),
        const CircularProgressIndicator(color: AppColors.cyan, strokeWidth: 2),
        const SizedBox(height: 20),
        const Text('Starting camera...',
            style: TextStyle(color: AppColors.textSecondary, fontSize: 14)),
        const SizedBox(height: 6),
        const Text('This may take a few seconds',
            style: TextStyle(color: AppColors.textMuted, fontSize: 12)),
      ],
    )),
  );
 
  Widget _errorView(String message) => Scaffold(
    backgroundColor: AppColors.bg,
    body: Center(child: Padding(
      padding: const EdgeInsets.all(32),
      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        const Icon(Icons.videocam_off_rounded,
            color: AppColors.red, size: 52),
        const SizedBox(height: 20),
        const Text('Camera Error', style: TextStyle(
            color: AppColors.textPrimary,
            fontSize: 18, fontWeight: FontWeight.w700)),
        const SizedBox(height: 10),
        Text(message, textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.textSecondary,
                fontSize: 13, height: 1.5)),
        const SizedBox(height: 28),
        ElevatedButton.icon(
          onPressed: _initCamera,
          icon: const Icon(Icons.refresh_rounded),
          label: const Text('Retry'),
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.cyan,
            foregroundColor: Colors.black,
            padding: const EdgeInsets.symmetric(
                horizontal: 28, vertical: 13),
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12)),
          ),
        ),
      ]),
    )),
  );
 
  Widget _hudBadge(String label, String value, Color color) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
    decoration: BoxDecoration(
      color: Colors.black.withOpacity(0.65),
      border: Border.all(color: color, width: 1.5),
      borderRadius: BorderRadius.circular(20),
    ),
    child: Column(children: [
      Text(label, style: TextStyle(color: color, fontSize: 10,
          fontWeight: FontWeight.bold, letterSpacing: 1.2)),
      Text(value, style: const TextStyle(color: Colors.white,
          fontSize: 18, fontWeight: FontWeight.bold)),
    ]),
  );
 
  Widget _feedbackChip(String text) => Container(
    margin: const EdgeInsets.only(bottom: 6),
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
    decoration: BoxDecoration(
      color: Colors.black.withOpacity(0.7),
      border: Border.all(color: AppColors.orange.withOpacity(0.6)),
      borderRadius: BorderRadius.circular(8),
    ),
    child: Row(children: [
      const Icon(Icons.warning_amber_rounded,
          color: AppColors.orange, size: 16),
      const SizedBox(width: 8),
      Expanded(child: Text(text,
          style: const TextStyle(color: Colors.white, fontSize: 13))),
    ]),
  );
}