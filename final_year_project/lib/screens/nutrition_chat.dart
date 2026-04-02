import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';
 
class NutritionChat extends StatefulWidget {
  const NutritionChat({Key? key}) : super(key: key);
 
  @override
  State<NutritionChat> createState() => _NutritionChatState();
}
 
class _NutritionChatState extends State<NutritionChat> {
  final TextEditingController _input  = TextEditingController();
  final ScrollController       _scroll = ScrollController();
 
  final List<_Msg> _messages = [];
  bool _loading = false;
 
  static const _suggestions = [
    'Best foods for muscle gain',
    'How much protein do I need?',
    'Pre-workout meal ideas',
    'Foods to avoid for fat loss',
  ];
 
  @override
  void dispose() {
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }
 
  Future<void> _send([String? preset]) async {
    final text = (preset ?? _input.text).trim();
    if (text.isEmpty || _loading) return;
    _input.clear();
 
    setState(() {
      _messages.add(_Msg(text: text, isUser: true));
      _loading = true;
    });
    _scrollDown();
 
    // ✅ passes type:'nutrition'
    final reply = await ApiService.sendMessage(text, type: 'nutrition');
 
    setState(() {
      _messages.add(_Msg(text: reply, isUser: false));
      _loading = false;
    });
    _scrollDown();
  }
 
  void _scrollDown() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(_scroll.position.maxScrollExtent,
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeOut);
      }
    });
  }
 
  @override
  Widget build(BuildContext context) {
    return Column(children: [
      Expanded(
        child: _messages.isEmpty
            ? _emptyState()
            : ListView.builder(
                controller: _scroll,
                padding: const EdgeInsets.symmetric(
                    horizontal: 16, vertical: 10),
                itemCount: _messages.length + (_loading ? 1 : 0),
                itemBuilder: (_, i) {
                  if (i == _messages.length) return _typingBubble();
                  return _bubble(_messages[i]);
                },
              ),
      ),
      _inputBar(),
    ]);
  }
 
  Widget _emptyState() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(children: [
        const SizedBox(height: 20),
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: AppColors.amber.withOpacity(0.08),
            shape: BoxShape.circle,
          ),
          child: const Icon(Icons.restaurant_menu_rounded,
              color: AppColors.amber, size: 38),
        ),
        const SizedBox(height: 16),
        const Text('Nutrition Assistant',
            style: TextStyle(color: AppColors.textPrimary,
                fontSize: 18, fontWeight: FontWeight.w700)),
        const SizedBox(height: 6),
        const Text('Ask about diet, macros, meal timing\nor supplements.',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.textSecondary,
                fontSize: 13, height: 1.5)),
        const SizedBox(height: 28),
        const Align(alignment: Alignment.centerLeft,
            child: Text('TRY ASKING',
                style: TextStyle(color: AppColors.textMuted, fontSize: 10,
                    fontWeight: FontWeight.w700, letterSpacing: 2))),
        const SizedBox(height: 10),
        ..._suggestions.map((s) => GestureDetector(
          onTap: () => _send(s),
          child: Container(
            width: double.infinity,
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.symmetric(
                horizontal: 14, vertical: 11),
            decoration: BoxDecoration(
              color: AppColors.card,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.cardBorder),
            ),
            child: Row(children: [
              const Icon(Icons.bolt_rounded,
                  color: AppColors.amber, size: 16),
              const SizedBox(width: 8),
              Text(s, style: const TextStyle(
                  color: AppColors.textSecondary, fontSize: 13)),
            ]),
          ),
        )),
      ]),
    );
  }
 
  Widget _bubble(_Msg msg) {
    final isUser = msg.isUser;
    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 4),
        constraints: BoxConstraints(
            maxWidth: MediaQuery.of(context).size.width * 0.76),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: isUser
              ? AppColors.amber.withOpacity(0.14)
              : AppColors.card,
          borderRadius: BorderRadius.only(
            topLeft:     const Radius.circular(16),
            topRight:    const Radius.circular(16),
            bottomLeft:  Radius.circular(isUser ? 16 : 4),
            bottomRight: Radius.circular(isUser ? 4  : 16),
          ),
          border: Border.all(
            color: isUser
                ? AppColors.amber.withOpacity(0.3)
                : AppColors.cardBorder,
          ),
        ),
        child: Text(msg.text,
            style: TextStyle(
              color: isUser ? AppColors.amber : AppColors.textSecondary,
              fontSize: 14, height: 1.45,
            )),
      ),
    );
  }
 
  Widget _typingBubble() {
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.cardBorder),
        ),
        child: const SizedBox(width: 36,
            child: LinearProgressIndicator(minHeight: 2,
                backgroundColor: AppColors.cardBorder,
                color: AppColors.amber)),
      ),
    );
  }
 
  Widget _inputBar() {
    return Container(
      padding: EdgeInsets.fromLTRB(12, 10, 12,
          MediaQuery.of(context).viewInsets.bottom + 10),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.cardBorder)),
      ),
      child: Row(children: [
        Expanded(
          child: TextField(
            controller: _input,
            onSubmitted: (_) => _send(),
            style: const TextStyle(
                color: AppColors.textPrimary, fontSize: 14),
            decoration: InputDecoration(
              hintText: 'Ask about nutrition...',
              hintStyle: const TextStyle(
                  color: AppColors.textMuted, fontSize: 14),
              filled: true,
              fillColor: AppColors.card,
              contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16, vertical: 12),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(24),
                borderSide: const BorderSide(color: AppColors.cardBorder),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(24),
                borderSide: const BorderSide(color: AppColors.cardBorder),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(24),
                borderSide: BorderSide(
                    color: AppColors.amber.withOpacity(0.6)),
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        GestureDetector(
          onTap: _send,
          child: Container(
            width: 44, height: 44,
            decoration: BoxDecoration(
              color: AppColors.amber,
              shape: BoxShape.circle,
              boxShadow: [BoxShadow(
                  color: AppColors.amber.withOpacity(0.4),
                  blurRadius: 12, offset: const Offset(0, 4))],
            ),
            child: const Icon(Icons.send_rounded,
                color: Colors.black, size: 18),
          ),
        ),
      ]),
    );
  }
}
 
class _Msg {
  final String text;
  final bool isUser;
  const _Msg({required this.text, required this.isUser});
}