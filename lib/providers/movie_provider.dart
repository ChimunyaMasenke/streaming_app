import 'package:flutter/material.dart';
import '../models/movie.dart';
import '../services/movie_service.dart';
import '../services/scraper_service.dart';

class MovieProvider with ChangeNotifier {
  final MovieService _movieService = TMDBService();
  final ScraperService _scraperService = ScraperService();

  /// Exposes the underlying [MovieService] for use in widgets (e.g. download sheet).
  MovieService get movieService => _movieService;

  List<Movie> _trendingMovies = [];
  List<Movie> _popularMovies = [];
  List<Movie> _topRatedMovies = [];
  List<Movie> _upcomingMovies = [];
  List<Movie> _searchResults = [];

  bool _isLoading = false;
  bool _isSearching = false;
  String _errorMessage = '';

  List<Movie> get trendingMovies => _trendingMovies;
  List<Movie> get popularMovies => _popularMovies;
  List<Movie> get topRatedMovies => _topRatedMovies;
  List<Movie> get upcomingMovies => _upcomingMovies;
  List<Movie> get searchResults => _searchResults;

  bool get isLoading => _isLoading;
  bool get isSearching => _isSearching;
  String get errorMessage => _errorMessage;

  Future<void> fetchAllMovies() async {
    _isLoading = true;
    _errorMessage = '';
    notifyListeners();

    try {
      final results = await Future.wait([
        _movieService.getTrendingMovies(),
        _movieService.getPopularMovies(),
        _movieService.getTopRatedMovies(),
        _movieService.getUpcomingMovies(),
      ]);

      _trendingMovies = results[0];
      _popularMovies = results[1];
      _topRatedMovies = results[2];
      _upcomingMovies = results[3];
    } catch (e) {
      _errorMessage = 'Failed to load movies. Please try again.';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> search(String query) async {
    if (query.isEmpty) {
      _searchResults = [];
      _isSearching = false;
      notifyListeners();
      return;
    }

    _isSearching = true;
    _errorMessage = '';
    notifyListeners();

    try {
      _searchResults = await _movieService.searchMovies(query);
    } catch (e) {
      _errorMessage = e.toString();
    } finally {
      _isSearching = false;
      notifyListeners();
    }
  }

  void clearSearch() {
    _searchResults = [];
    _isSearching = false;
    notifyListeners();
  }

  Future<String?> resolveStreamUrl(Movie movie) async {
    final year = movie.releaseDate.split('-')[0];
    return await _scraperService.getMovieVideoUrl(movie.title, year, movie.id);
  }

  Future<String?> fetchTrailerKey(int movieId) async {
    return await _movieService.getMovieTrailer(movieId);
  }
}
