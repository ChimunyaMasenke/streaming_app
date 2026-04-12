import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

class ScraperService {
  String get _scraperBaseUrl {
    if (kIsWeb) {
      return 'http://127.0.0.1:5000';
    }
    if (defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:5000';
    }
    return 'http://127.0.0.1:5000';
  }

  Future<String?> getMovieVideoUrl(String title, String year, int tmdbId) async {
    try {
      final url = Uri.parse('$_scraperBaseUrl/api/stream?title=${Uri.encodeComponent(title)}&year=$year&tmdbId=$tmdbId');
      final response = await http.get(url);

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final sources = data['sources'] as List<dynamic>?;
        if (sources != null && sources.isNotEmpty) {
          return sources[0]['url'] as String?;
        }
      }
      return null;
    } catch (e) {
      debugPrint('Error calling scraper API: $e');
      return null;
    }
  }
}
