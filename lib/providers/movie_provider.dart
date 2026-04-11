import 'package:flutter/material.dart';
import '../models/movie.dart';
import '../services/movie_service.dart';

class MovieProvider with ChangeNotifier {
  final MockMovieService _movieService = MockMovieService();

  List<Movie> _trendingMovies = [];
  List<Movie> _popularMovies = [];
  List<Movie> _topRatedMovies = [];
  List<Movie> _upcomingMovies = [];

  bool _isLoading = false;
  String _errorMessage = '';

  List<Movie> get trendingMovies => _trendingMovies;
  List<Movie> get popularMovies => _popularMovies;
  List<Movie> get topRatedMovies => _topRatedMovies;
  List<Movie> get upcomingMovies => _upcomingMovies;

  bool get isLoading => _isLoading;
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
}
