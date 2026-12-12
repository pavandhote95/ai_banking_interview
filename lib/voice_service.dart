import 'dart:convert';
import 'dart:typed_data';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:http/http.dart' as http;

/// Gemini ki natural voice. Fail ho to phone ki voice.
class VoiceService {
  static const _key = String.fromEnvironment('API_KEY');
  final _player = AudioPlayer();
  final _tts = FlutterTts();
  final speaking = ValueNotifier(false);
  final _cache = <String, Uint8List>{};
  int _turn = 0;

  VoiceService() {
    _player.onPlayerComplete.listen((_) => speaking.value = false);
    _tts.setCompletionHandler(() => speaking.value = false);
  }

  Future<void> speak(String text) async {
    if (text.isEmpty) return;
    await stop();
    final turn = _turn;
    speaking.value = true;
    try {
      final audio = _cache[text] ??= await _generate(text);
      if (turn != _turn) return;
      await _player.play(BytesSource(audio, mimeType: 'audio/wav'));
    } catch (e) {
      debugPrint('Gemini voice error: $e');
      if (turn != _turn) return;
      await _tts.setLanguage('en-IN');
      await _tts.setSpeechRate(0.45);
      await _tts.speak(text);
    }
  }

  Future<void> stop() async {
    _turn++;
    speaking.value = false;
    await _player.stop();
    await _tts.stop();
  }

  Future<void> dispose() async {
    await stop();
    await _player.dispose();
  }

  Future<Uint8List> _generate(String text) async {
    final res = await http
        .post(
          Uri.parse('https://generativelanguage.googleapis.com/v1beta/'
              'models/gemini-3.8-flash-lite-tts:generateContent'),
          headers: {'content-type': 'application/json', 'x-goog-api-key': _key},
          body: jsonEncode({
            'contents': [
              {
                'parts': [
                  {'text': text}
                ]
              }
            ],
            'generationConfig': {
              'responseModalities': ['AUDIO'],
              'speechConfig': {
                'voiceConfig': {
                  'prebuiltVoiceConfig': {'voiceName': 'Charon'}
                }
              },
            },
          }),
        )
        .timeout(const Duration(seconds: 30));
    if (res.statusCode != 200) throw Exception('${res.statusCode}: ${res.body}');
    final data = jsonDecode(res.body);
    final bytes = base64Decode(
        data['candidates'][0]['content']['parts'][0]['inlineData']['data']);
    // Pehle se WAV ho to waise hi, warna raw PCM par WAV header lagayein
    if (String.fromCharCodes(bytes.take(4)) == 'RIFF') return bytes;
    final h = ByteData(44);
    void str(int at, String s) {
      for (var i = 0; i < s.length; i++) {
        h.setUint8(at + i, s.codeUnitAt(i));
      }
    }

    str(0, 'RIFF');
    h.setUint32(4, 36 + bytes.length, Endian.little);
    str(8, 'WAVEfmt ');
    h.setUint32(16, 16, Endian.little);
    h.setUint16(20, 1, Endian.little);
    h.setUint16(22, 1, Endian.little);
    h.setUint32(24, 24000, Endian.little);
    h.setUint32(28, 48000, Endian.little);
    h.setUint16(32, 2, Endian.little);
    h.setUint16(34, 16, Endian.little);
    str(36, 'data');
    h.setUint32(40, bytes.length, Endian.little);
    return Uint8List.fromList([...h.buffer.asUint8List(), ...bytes]);
  }
}
