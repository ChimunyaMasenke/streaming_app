import '../models/movie.dart';

class MockMovieService {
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
    },
    {
      "id": 3,
      "title": "Godzilla x Kong: The New Empire",
      "overview": "Following their explosive showdown, Godzilla and Kong must reunite against a colossal undiscovered threat hidden within our world, challenging their very existence – and our own.",
      "poster_path": "/tMefBv7RSTCSTUb6v92un0unqCO.jpg",
      "backdrop_path": "/sR0nd6m_Xl98MvW247SByU616l_V.jpg",
      "vote_average": 7.2,
      "release_date": "2024-03-27",
      "genre_ids": [28, 878, 12]
    },
    {
      "id": 4,
      "title": "Kung Fu Panda 4",
      "overview": "Po is tapped to become the Spiritual Leader of the Valley of Peace, but first he must find and train a new Dragon Warrior.",
      "poster_path": "/kDp1vUBnMpepSzuZkpfjtDYuZPt.jpg",
      "backdrop_path": "/1X7v3ORvWR9S3uD3UFiZmyQo6Ky.jpg",
      "vote_average": 7.1,
      "release_date": "2024-03-02",
      "genre_ids": [16, 10751, 28, 35]
    },
    {
      "id": 5,
      "title": "The Beekeeper",
      "overview": "One man's campaign for vengeance takes on national stakes after he is revealed to be a former operative of a powerful and clandestine organization known as Beekeepers.",
      "poster_path": "/A7Esuu0vmiBasefyIqZ2h9pU1pA.jpg",
      "backdrop_path": "/hI9rDcB9ST9v9uD_978G6Y1n9Z.jpg",
      "vote_average": 7.4,
      "release_date": "2024-01-08",
      "genre_ids": [28, 53, 18]
    },
    {
      "id": 6,
      "title": "Spider-Man: Across the Spider-Verse",
      "overview": "After reuniting with Gwen Stacy, Brooklyn’s full-time, friendly neighborhood Spider-Man is catapulted across the Multiverse, where he encounters a team of Spider-People charged with protecting its very existence.",
      "poster_path": "/8vt4rl7AI67pS4ZsHn2uImsDfwZ.jpg",
      "backdrop_path": "/ctM8wP8v28WNM0S7CfvS_8Br_Y8.jpg",
      "vote_average": 8.4,
      "release_date": "2023-05-31",
      "genre_ids": [16, 28, 12, 878]
    }
  ];

  Future<List<Movie>> getTrendingMovies() async {
    await Future.delayed(const Duration(seconds: 1)); // Simulate network delay
    return _mockMoviesData.map((json) => Movie.fromJson(json)).toList();
  }

  Future<List<Movie>> getPopularMovies() async {
    await Future.delayed(const Duration(seconds: 1));
    return _mockMoviesData.reversed.map((json) => Movie.fromJson(json)).toList();
  }

  Future<List<Movie>> getTopRatedMovies() async {
    await Future.delayed(const Duration(seconds: 1));
    // Sort by vote average (mock)
    var sorted = List<Map<String, dynamic>>.from(_mockMoviesData)
      ..sort((a, b) => b['vote_average'].compareTo(a['vote_average']));
    return sorted.map((json) => Movie.fromJson(json)).toList();
  }

  Future<List<Movie>> getUpcomingMovies() async {
    await Future.delayed(const Duration(seconds: 1));
    return _mockMoviesData.take(3).map((json) => Movie.fromJson(json)).toList();
  }
}
