import 'dart:convert';
import 'package:http/http.dart' as http;

class TranslateService {
  static const String _baseUrl =
      'https://translate.googleapis.com/translate_a/single';

  static Future<TranslationResult> translate({
    required String text,
    required String sourceLang,
    required String targetLang,
  }) async {
    if (text.trim().isEmpty) {
      throw const TranslationException('Input text is empty.');
    }

    final uri = Uri.parse(_baseUrl).replace(queryParameters: {
      'client': 'gtx',
      'sl': sourceLang,
      'tl': targetLang,
      'dt': 't',
      'q': text,
    });

    try {
      final response = await http.get(uri).timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body);
        final List<dynamic> sentences = decoded[0];
        final translated = sentences
            .map((s) => s[0]?.toString() ?? '')
            .join();

        String? detectedLang;
        if (sourceLang == 'auto' && decoded.length > 2) {
          detectedLang = decoded[2]?.toString();
        }

        return TranslationResult(
          translatedText: translated,
          detectedSourceLang: detectedLang,
        );
      } else if (response.statusCode == 429) {
        throw const TranslationException(
            'Rate limit reached. Please wait a moment and try again.');
      } else {
        throw TranslationException(
            'Translation failed (HTTP ${response.statusCode}).');
      }
    } on TranslationException {
      rethrow;
    } catch (e) {
      if (e.toString().contains('SocketException') ||
          e.toString().contains('Failed host lookup')) {
        throw const TranslationException(
            'No internet connection. This app requires an active internet connection.');
      }
      throw TranslationException('Unexpected error: $e');
    }
  }
}

class TranslationResult {
  final String translatedText;
  final String? detectedSourceLang;

  const TranslationResult({
    required this.translatedText,
    this.detectedSourceLang,
  });
}

class TranslationException implements Exception {
  final String message;
  const TranslationException(this.message);

  @override
  String toString() => message;
}