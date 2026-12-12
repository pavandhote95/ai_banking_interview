import 'dart:convert';
import 'package:http/http.dart' as http;

class AiService {
  // Sirf testing ke liye. Release app me apna backend use karein.
  static const _key = String.fromEnvironment('API_KEY');

  static Future<String> _ask(String prompt) async {
    if (_key.isEmpty) throw Exception('API_KEY missing (--dart-define)');
    // Model busy (503) ho to ruk kar dusra model try karein
    const models = ['gemini-3.8-flash', 'gemini-3.5-flash-lite', 'gemini-3.1-flash-lite'];
    late http.Response res;
    for (final model in models) {
      res = await http
        .post(
          Uri.parse('https://generativelanguage.googleapis.com/v1beta/'
              'models/$model:generateContent'),
          headers: {
            'content-type': 'application/json',
            'x-goog-api-key': _key,
          },
          body: jsonEncode({
            'contents': [
              {
                'parts': [
                  {'text': prompt}
                ]
              }
            ],
          }),
        )
        .timeout(const Duration(seconds: 60));
      // 503 = busy, 429 = limit: dono me agla model try karein (har model ki alag limit)
      if (res.statusCode != 503 && res.statusCode != 429) break;
      await Future.delayed(const Duration(seconds: 1));
    }
    if (res.statusCode == 503) {
      throw Exception('The AI server is busy. Try again in 1-2 minutes');
    }
    if (res.statusCode == 429) {
      throw Exception('Free limit reached. Please try again later');
    }
    if (res.statusCode != 200) {
      throw Exception('API error ${res.statusCode}: ${res.body}');
    }
    final data = jsonDecode(utf8.decode(res.bodyBytes));
    return (data['candidates'][0]['content']['parts'] as List)
        .where((p) => p['text'] != null && p['thought'] != true)
        .map((p) => p['text'])
        .join()
        .trim();
  }

  static Future<String> ask(String prompt) => _ask(prompt);

  static Future<String> question(String topic, List<String> asked) => _ask(
      'You are an interviewer. Topic: $topic. Ask ONE new short question. '
      'Do not repeat: ${asked.join(" | ")}. Reply with the question only.');

  static Future<Map<String, dynamic>> evaluate(String q, String a) async {
    final text = await _ask('''
Evaluate this spoken interview answer. It came from speech-to-text, so ignore punctuation.
Question: $q
Answer: $a
Reply with JSON only:
{"technical": 0-10, "english": 0-10,
 "feedback": "short feedback in simple English",
 "corrected_english": "the candidate's answer in correct English",
 "ideal_answer": "short model answer"}''');
    final start = text.indexOf('{'), end = text.lastIndexOf('}');
    if (start < 0 || end < start) throw Exception('Could not read the AI reply. Please try again');
    return jsonDecode(text.substring(start, end + 1));
  }
}
