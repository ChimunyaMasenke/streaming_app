import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/movie.dart';
import '../core/api_config.dart';

abstract class MovieService {
  Future<List<Movie>> getTrendingMovies();
  Future<List<Movie>> getPopularMovies();
  Future<List<Movie>> getTopRatedMovies();
  Future<List<Movie>> getUpcomingMovies();
  Future<String?> getMovieTrailer(int movieId);
  Future<List<Movie>> searchMovies(String query);
  /// Returns the IMDB ID (e.g. "tt1234567") for a given TMDB movie id, or null.
  Future<String?> getImdbId(int tmdbId);
}

class TMDBService implements MovieService {
  final http.Client _client = http.Client();

  Future<List<Movie>> _getMovies(String endpoint) async {
    final url = Uri.parse('${ApiConfig.baseUrl}$endpoint?api_key=${ApiConfig.apiKey}');
    final response = await _client.get(url);

    if (response.statusCode == 200) {
      final data = json.decode(response.body);
      final List<dynamic> results = data['results'];
      return results.map((json) => Movie.fromJson(json)).toList();
    } else {
      throw Exception('Failed to load movies: ${response.statusCode}');
    }
  }

  @override
  Future<String?> getMovieTrailer(int movieId) async {
    final url = Uri.parse('${ApiConfig.baseUrl}/movie/$movieId/videos?api_key=${ApiConfig.apiKey}');
    final response = await _client.get(url);

    if (response.statusCode == 200) {
      final data = json.decode(response.body);
      final List<dynamic> results = data['results'];
      
      // Look for a YouTube trailer
      final trailer = results.firstWhere(
        (v) => v['site'] == 'YouTube' && v['type'] == 'Trailer',
        orElse: () => results.firstWhere(
          (v) => v['site'] == 'YouTube',
          orElse: () => null,
        ),
      );

      return trailer?['key'];
    }
    return null;
  }

  @override
  Future<List<Movie>> getTrendingMovies() => _getMovies('/trending/movie/day');

  @override
  Future<List<Movie>> getPopularMovies() => _getMovies('/movie/popular');

  @override
  Future<List<Movie>> getTopRatedMovies() => _getMovies('/movie/top_rated');

  @override
  Future<List<Movie>> getUpcomingMovies() => _getMovies('/movie/upcoming');

  @override
  Future<List<Movie>> searchMovies(String query) async {
    final url = Uri.parse(
        '${ApiConfig.baseUrl}/search/movie?api_key=${ApiConfig.apiKey}&query=${Uri.encodeComponent(query)}');
    final response = await _client.get(url);
    if (response.statusCode == 200) {
      final data = json.decode(response.body);
      final List<dynamic> results = data['results'];
      return results.map((json) => Movie.fromJson(json)).toList();
    } else {
      throw Exception('Failed to search movies: ${response.statusCode}');
    }
  }

  @override
  Future<String?> getImdbId(int tmdbId) async {
    try {
      final url = Uri.parse(
          '${ApiConfig.baseUrl}/movie/$tmdbId/external_ids?api_key=${ApiConfig.apiKey}');
      final response = await _client.get(url);
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return data['imdb_id'] as String?;
      }
    } catch (_) {}
    return null;
  }
}


class MockMovieService implements MovieService {
  static final List<Map<String, dynamic>> _mockMoviesData = [
    {
      "id": 1,
      "title": "Dune: Part Two",
      "overview": "Follow the mythic journey of Paul Atreides as he unites with Chani and the Fremen while on a path of revenge against the conspirators who destroyed his family.",
      "poster_path": "/1pdf313tg9iavB7akTRMose9PM8.jpg",
      "backdrop_path": "/xOMo8NETsQwSTsZ2BBSSTvvdRs6.jpg",
      "vote_average": 8.3,
      "release_date": "2024-02-27",
      "genre_ids": [12, 28, 878]
    },
    {
      "id": 2,
      "title": "Oppenheimer",
      "overview": "The story of J. Robert Oppenheimer's role in the development of the atomic bomb during World War II.",
      "poster_path": "/8GxvB0gO1EnJp9pPnoP0XCOYjuz.jpg",
      "backdrop_path": "/fm6sQYnrYOe9ge9qznqH1ZqZ2Z2.jpg",
      "vote_average": 8.1,
      "release_date": "2023-07-19",
      "genre_ids": [18, 36]
    }
  ];

  @override
  Future<List<Movie>> getTrendingMovies() async {
    await Future.delayed(const Duration(seconds: 1));
    return _mockMoviesData.map((json) => Movie.fromJson(json)).toList();
  }

  @override
  Future<List<Movie>> getPopularMovies() async {
    await Future.delayed(const Duration(seconds: 1));
    return _mockMoviesData.reversed.map((json) => Movie.fromJson(json)).toList();
  }

  @override
  Future<List<Movie>> getTopRatedMovies() async {
    await Future.delayed(const Duration(seconds: 1));
    return _mockMoviesData.map((json) => Movie.fromJson(json)).toList();
  }

  @override
  Future<List<Movie>> getUpcomingMovies() async {
    await Future.delayed(const Duration(seconds: 1));
    return _mockMoviesData.take(1).map((json) => Movie.fromJson(json)).toList();
  }

  @override
  Future<String?> getMovieTrailer(int movieId) async {
    return 'dQw4w9WgXcQ'; // Never Gonna Give You Up (classic mock trailer)
  }

  @override
  Future<List<Movie>> searchMovies(String query) async {
    await Future.delayed(const Duration(milliseconds: 500));
    return _mockMoviesData.where((m) => m['title'].toString().toLowerCase().contains(query.toLowerCase()))
        .map((json) => Movie.fromJson(json)).toList();
  }

  @override
  Future<String?> getImdbId(int tmdbId) async => null;
}
