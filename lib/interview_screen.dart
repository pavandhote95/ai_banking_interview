import 'package:flutter/material.dart';
import 'package:speech_to_text/speech_to_text.dart';
import 'ai_service.dart';
import 'main.dart';
import 'voice_service.dart';

class InterviewScreen extends StatefulWidget {
  const InterviewScreen({super.key, required this.title, required this.topic});
  final String title, topic;

  @override
  State<InterviewScreen> createState() => _InterviewScreenState();
}

class _InterviewScreenState extends State<InterviewScreen> {
  final _speech = SpeechToText();
  final _voice = VoiceService();
  final _answer = TextEditingController();
  final _asked = <String>[];
  String _question = '';
  String? _error;
  Map<String, dynamic>? _result;
  bool _busy = false, _listening = false;

  @override
  void initState() {
    super.initState();
    _next();
  }

  @override
  void dispose() {
    _speech.cancel();
    _voice.dispose();
    _answer.dispose();
    super.dispose();
  }

  Future<void> _run(Future<void> Function() task) async {
    if (!mounted) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await task();
    } catch (e) {
      _error = '$e';
    }
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _stop() async {
    await _speech.stop();
    if (mounted) setState(() => _listening = false);
  }

  Future<void> _next() => _run(() async {
        await _stop();
        await _voice.stop();
        final q = await AiService.question(widget.topic, _asked);
        if (!mounted) return;
        _asked.add(q);
        _question = q;
        _answer.clear();
        _result = null;
        _voice.speak(q);
      });

  Future<void> _toggleMic() async {
    if (_listening) return _stop();
    await _voice.stop();
    final ok = await _speech.initialize(onStatus: (s) {
      if (mounted) setState(() => _listening = s == 'listening');
    });
    if (!mounted) return;
    if (!ok) {
      setState(() => _error = 'Microphone permission or speech service is not available');
      return;
    }
    final before = _answer.text;
    setState(() => _listening = true);
    await _speech.listen(
      localeId: 'en_IN',
      listenOptions: SpeechListenOptions(listenMode: ListenMode.dictation),
      onResult: (r) => _answer.text = '$before ${r.recognizedWords}'.trim(),
    );
  }

  Future<void> _evaluate() => _run(() async {
        await _stop();
        if (_answer.text.trim().isEmpty) throw Exception('Please speak your answer first');
        _result = await AiService.evaluate(_question, _answer.text);
      });

  Widget _card(Widget child, {Color color = Colors.white}) => Container(
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: 14),
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(18),
          border: Border(left: BorderSide(color: marigold, width: 5)),
        ),
        child: child,
      );

  Widget _bar(String label, Object? value) {
    final n = (num.tryParse('$value') ?? 0).clamp(0, 10);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('$label  $n/10', style: const TextStyle(fontWeight: FontWeight.w700)),
        const SizedBox(height: 6),
        LinearProgressIndicator(
            value: n / 10,
            minHeight: 10,
            borderRadius: BorderRadius.circular(8),
            color: ink,
            backgroundColor: paper),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    final r = _result;
    return Scaffold(
      appBar: AppBar(title: Text(widget.title)),
      body: CustomPaint(
        painter: _RupeeBackground(),
        child: Column(children: [
          if (_busy) const LinearProgressIndicator(color: marigold),
          Expanded(
            child: ListView(padding: const EdgeInsets.all(16), children: [
              ValueListenableBuilder<bool>(
                valueListenable: _voice.speaking,
                builder: (_, on, __) => Row(children: [
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    padding: const EdgeInsets.all(3),
                    decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: on ? marigold : Colors.transparent, width: 3)),
                    child: const CircleAvatar(
                        radius: 24,
                        backgroundColor: ink,
                        child: Icon(Icons.account_balance, color: marigold)),
                  ),
                  const SizedBox(width: 12),
                  Text(on ? 'Interviewer is speaking...' : 'Interview panel'),
                  const Spacer(),
                  IconButton(
                      tooltip: 'Listen again',
                      onPressed: _question.isEmpty ? null : () => _voice.speak(_question),
                      icon: const Icon(Icons.replay)),
                ]),
              ),
              const SizedBox(height: 10),
              _card(
                  Text(_question.isEmpty ? 'Loading question...' : _question,
                      style: const TextStyle(color: Colors.white, fontSize: 19, height: 1.35)),
                  color: ink),
              _card(TextField(
                controller: _answer,
                minLines: 4,
                maxLines: 8,
                decoration: const InputDecoration(
                    border: InputBorder.none, hintText: 'Your answer will appear here'),
              )),
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
                ),
              if (r != null) ...[
                _card(Column(children: [
                  _bar('Technical', r['technical']),
                  _bar('English', r['english']),
                ])),
                for (final (title, key) in const [
                  ('Feedback', 'feedback'),
                  ('Corrected English', 'corrected_english'),
                  ('Model answer', 'ideal_answer'),
                ])
                  _card(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(title, style: const TextStyle(fontWeight: FontWeight.w800, color: ink)),
                    const SizedBox(height: 6),
                    Text('${r[key]}'),
                  ])),
              ],
            ]),
          ),
          Container(
            padding: EdgeInsets.fromLTRB(
                16, 10, 16, 10 + MediaQuery.paddingOf(context).bottom),
            decoration: const BoxDecoration(color: Colors.white),
            child: Row(children: [
              Expanded(
                  child: OutlinedButton(
                      onPressed: _busy ? null : _next, child: const Text('Next'))),
              const SizedBox(width: 12),
              SizedBox.square(
                dimension: 68,
                child: FilledButton(
                  onPressed: _busy ? null : _toggleMic,
                  style: FilledButton.styleFrom(
                    padding: EdgeInsets.zero,
                    backgroundColor: _listening ? Colors.redAccent : marigold,
                    foregroundColor: ink,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
                  ),
                  child: Icon(_listening ? Icons.stop : Icons.mic, size: 34),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                  child: FilledButton(
                      onPressed: _busy || _question.isEmpty ? null : _evaluate,
                      child: const Text('Check'))),
            ]),
          ),
        ]),
      ),
    );
  }
}

// Halka faded background: bada rupee sign aur gold coins
class _RupeeBackground extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final coin = Paint()..color = marigold.withAlpha(28);
    canvas.drawCircle(Offset(size.width * 0.9, size.height * 0.12), 70, coin);
    canvas.drawCircle(Offset(size.width * 0.78, size.height * 0.2), 36, coin);
    final tp = TextPainter(
      text: TextSpan(
          text: '\u20B9',
          style: TextStyle(fontSize: 340, fontWeight: FontWeight.w900, color: ink.withAlpha(16))),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, Offset(size.width - tp.width * 0.8, size.height - tp.height * 0.9));
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
