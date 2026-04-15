import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../models/torrent.dart';

/// Service that fetches torrent listings from the YTS API (yts.mx / yts.bz).
///
/// Docs: https://yts.mx/api
class YtsService {
  static const String _apiBase = 'https://yts.mx/api/v2';

  /// Standard YTS announce trackers used when building magnet links.
  static const List<String> _trackers = [
    'udp://open.demonii.com:1337/announce',
    'udp://tracker.openbittorrent.com:80',
    'udp://tracker.coppersurfer.tk:6969',
    'udp://glotorrents.pw:6969/announce',
    'udp://tracker.opentrackr.org:1337/announce',
    'udp://torrent.gresille.org:80/announce',
    'udp://p4p.arenabg.com:1337',
    'udp://tracker.leechers-paradise.org:6969',
  ];

  /// Returns all available YTS torrents for [title] (released in [year]).
  ///
  /// If an [imdbId] is supplied it is used as the search term for the
  /// most accurate match; otherwise the plain title is used.
  Future<List<YtsTorrent>> getTorrents(
    String title,
    String year, {
    String? imdbId,
  }) async {
    try {
      // Prefer IMDB ID for accurate lookups; fall back to title + year.
      final queryTerm = imdbId != null && imdbId.isNotEmpty
          ? imdbId
          : '${Uri.encodeComponent(title)} $year';

      final url = Uri.parse(
        '$_apiBase/list_movies.json'
        '?query_term=${Uri.encodeComponent(queryTerm)}'
        '&limit=5'
        '&sort_by=seeds',
      );

      final response = await http.get(
        url,
        headers: {'User-Agent': 'StreamApp/1.0'},
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode != 200) return [];

      final body = json.decode(response.body) as Map<String, dynamic>;
      final data = body['data'] as Map<String, dynamic>?;
      if (data == null) return [];

      final movieCount = (data['movie_count'] ?? 0) as int;
      if (movieCount == 0) return [];

      final movies = data['movies'] as List<dynamic>?;
      if (movies == null || movies.isEmpty) return [];

      // Pick the best-matching movie (first result is closest to query)
      final movie = movies.first as Map<String, dynamic>;
      final torrents = movie['torrents'] as List<dynamic>?;
      if (torrents == null || torrents.isEmpty) return [];

      final movieTitleLong = (movie['title_long'] ?? title) as String;

      final result = torrents.map((t) {
        final map = t as Map<String, dynamic>;
        final hash = (map['hash'] ?? '') as String;
        return YtsTorrent(
          quality: (map['quality'] ?? '?') as String,
          type: (map['type'] ?? 'web') as String,
          size: (map['size'] ?? '?') as String,
          seeds: (map['seeds'] ?? 0) as int,
          peers: (map['peers'] ?? 0) as int,
          hash: hash,
          magnetUrl: _buildMagnet(hash, movieTitleLong),
          torrentUrl: (map['url'] ?? '') as String,
          movieTitle: movieTitleLong,
        );
      }).toList();

      // Sort: 1080p first, then 2160p, then 720p
      const order = ['1080p', '2160p', '720p'];
      result.sort((a, b) {
        final ai = order.indexOf(a.quality);
        final bi = order.indexOf(b.quality);
        final av = ai == -1 ? 99 : ai;
        final bv = bi == -1 ? 99 : bi;
        return av.compareTo(bv);
      });

      return result;
    } catch (e) {
      debugPrint('[YtsService] Error: $e');
      return [];
    }
  }

  String _buildMagnet(String hash, String title) {
    final dn = Uri.encodeComponent(title);
    final trackerStr =
        _trackers.map((t) => 'tr=${Uri.encodeComponent(t)}').join('&');
    return 'magnet:?xt=urn:btih:$hash&dn=$dn&$trackerStr';
  }
}
