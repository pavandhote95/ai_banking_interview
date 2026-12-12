import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'ai_service.dart';
import 'main.dart';

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _input = TextEditingController();
  final _messages = <(bool, String)>[]; // (user ka hai?, text)
  bool _busy = false;

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  // Pichhle 14 din ki IT banking job headlines
  Future<String> _news() async {
    try {
      final res = await http
          .get(Uri.https('news.google.com', '/rss/search', {
            'q': 'bank jobs recruitment IBPS SBI RBI banking news India when:14d',
            'hl': 'en-IN',
            'gl': 'IN',
            'ceid': 'IN:en',
          }))
          .timeout(const Duration(seconds: 15));
      if (res.statusCode != 200) return '';
      return RegExp(r'<item>.*?<title>(.*?)</title>.*?<pubDate>(.*?)</pubDate>', dotAll: true)
          .allMatches(utf8.decode(res.bodyBytes))
          .take(12)
          .map((m) => '- ${m[1]} (${m[2]})')
          .join('\n');
    } catch (_) {
      return '';
    }
  }

  Future<void> _send(String text) async {
    if (text.trim().isEmpty || _busy) return;
    setState(() {
      _messages.add((true, text.trim()));
      _busy = true;
      _input.clear();
    });
    String reply;
    try {
      final news = await _news();
      final chat = _messages.map((m) => '${m.$1 ? "User" : "Assistant"}: ${m.$2}').join('\n');
      reply = await AiService.ask('''
You are a banking career assistant for a candidate preparing for bank interviews in India. Reply in short, simple English, plain text.
For market news use ONLY these headlines and mention source and date. Never invent news.
Headlines:
${news.isEmpty ? "(news could not load; say that latest news is unavailable)" : news}

Conversation:
$chat''');
    } catch (e) {
      reply = '$e';
    }
    if (!mounted) return;
    setState(() {
      _messages.add((false, reply));
      _busy = false;
    });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Banking assistant')),
        body: Column(children: [
          Expanded(
            child: ListView(reverse: true, padding: const EdgeInsets.all(16), children: [
              for (final (mine, text) in _messages.reversed)
                Align(
                  alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(14),
                    constraints: const BoxConstraints(maxWidth: 300),
                    decoration: BoxDecoration(
                        color: mine ? ink : Colors.white,
                        borderRadius: BorderRadius.circular(18)),
                    child: SelectableText(text,
                        style: TextStyle(color: mine ? Colors.white : Colors.black87)),
                  ),
                ),
            ]),
          ),
          if (_busy) const LinearProgressIndicator(color: marigold),
          Wrap(spacing: 8, children: [
            for (final q in const ['Latest bank job news', 'SBI PO interview tips', 'Banking awareness basics'])
              ActionChip(label: Text(q), onPressed: () => _send(q)),
          ]),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: TextField(
                controller: _input,
                onSubmitted: _send,
                decoration: InputDecoration(
                  hintText: 'Ask about bank jobs or exams',
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(30)),
                  suffixIcon: IconButton(
                      icon: const Icon(Icons.send), onPressed: () => _send(_input.text)),
                ),
              ),
            ),
          ),
        ]),
      );
}
