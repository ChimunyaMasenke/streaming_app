import 'package:flutter_test/flutter_test.dart';
import 'package:streaming_app/models/movie.dart';
import 'package:streaming_app/providers/movie_provider.dart';
import 'package:streaming_app/services/movie_service.dart';

class _FakeMovieService implements MovieService {
  final List<Movie> trending;
  final List<Movie> popular;
  final List<Movie> topRated;
  final List<Movie> upcoming;

  _FakeMovieService({
    this.trending = const [],
    this.popular = const [],
    this.topRated = const [],
    this.upcoming = const [],
  });

  @override
  Future<List<Movie>> getTrendingMovies() async => trending;

  @override
  Future<List<Movie>> getPopularMovies() async => popular;

  @override
  Future<List<Movie>> getTopRatedMovies() async => topRated;

  @override
  Future<List<Movie>> getUpcomingMovies() async => upcoming;

  @override
  Future<String?> getMovieTrailer(int movieId) async => null;

  @override
  Future<List<Movie>> searchMovies(String query) async => [];

  @override
  Future<String?> getImdbId(int tmdbId) async => null;
}

Movie _movie(int id, String title, String releaseDate) => Movie(
      id: id,
      title: title,
      overview: '',
      posterPath: '/p.jpg',
      backdropPath: '/b.jpg',
      voteAverage: 7.5,
      releaseDate: releaseDate,
      genreIds: const [28],
    );

void main() {
  group('MovieProvider.heroMovie', () {
    test('skips movies present in upcomingMovies', () async {
      final upcomingMovie = _movie(10, 'Upcoming Hit', '2024-01-01');
      final releasedMovie = _movie(20, 'Released Hit', '2024-01-01');

      final provider = MovieProvider(
        movieService: _FakeMovieService(
          trending: [upcomingMovie, releasedMovie],
          upcoming: [upcomingMovie],
        ),
      );

      await provider.fetchAllMovies();
      expect(provider.heroMovie?.id, 20);
    });

    test('skips movies with a future release date even if not in upcoming',
        () async {
      final futureDate =
          DateTime.now().add(const Duration(days: 30)).toIso8601String().split('T').first;
      final futureMovie = _movie(1, 'Future Film', futureDate);
      final popularReleased = _movie(2, 'Popular Film', '2023-05-01');

      final provider = MovieProvider(
        movieService: _FakeMovieService(
          trending: [futureMovie],
          popular: [popularReleased],
          upcoming: const [],
        ),
      );

      await provider.fetchAllMovies();
      expect(provider.heroMovie?.id, 2);
    });

    test('returns null when only upcoming or future movies exist', () async {
      final upcomingMovie = _movie(10, 'Upcoming Only', '2024-01-01');
      final provider = MovieProvider(
        movieService: _FakeMovieService(
          trending: [upcomingMovie],
          upcoming: [upcomingMovie],
        ),
      );

      await provider.fetchAllMovies();
      expect(provider.heroMovie, isNull);
    });
  });
}
