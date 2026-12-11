import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/movie.dart';
import '../providers/download_provider.dart';
import '../providers/movie_provider.dart';
import '../providers/profile_provider.dart';
import '../widgets/movie_widgets.dart';
import 'download_progress_screen.dart';
import 'downloads_screen.dart';
import 'movie_details_screen.dart';
import 'profile_selection_screen.dart';
import 'video_player_screen.dart';
import 'search_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      if (!mounted) return;
      context.read<MovieProvider>().fetchAllMovies();
      context.read<DownloadProvider>().init();
    });
  }

  @override
  Widget build(BuildContext context) {
    final activeProfile = context.watch<ProfileProvider>().selectedProfile;

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: Text(
          activeProfile?.name.toUpperCase() ?? 'COPPER STREAM',
          style: TextStyle(
            color: Theme.of(context).primaryColor,
            fontWeight: FontWeight.w900,
            letterSpacing: 2,
            fontSize: 16,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.search),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const SearchScreen()),
              );
            },
          ),
          const SizedBox(width: 8),
          GestureDetector(
            onTap: () {
              context.read<ProfileProvider>().logout();
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(builder: (context) => const ProfileSelectionScreen()),
              );
            },
            child: CircleAvatar(
              radius: 15,
              backgroundColor: activeProfile?.color ?? Colors.amber,
              backgroundImage: activeProfile != null
                  ? NetworkImage(activeProfile.avatarUrl)
                  : null,
              child: activeProfile == null
                  ? const Icon(Icons.person, size: 20, color: Colors.black)
                  : null,
            ),
          ),
          const SizedBox(width: 16),
        ],
      ),
      body: Consumer<MovieProvider>(
        builder: (context, provider, child) {
          if (provider.isLoading && provider.trendingMovies.isEmpty) {
            return const Center(child: CircularProgressIndicator());
          }

          if (provider.errorMessage.isNotEmpty) {
            return Center(child: Text(provider.errorMessage));
          }

          final heroMovie = provider.heroMovie;

          return SingleChildScrollView(
            child: Column(
              children: [
                if (heroMovie != null)
                  HeroBanner(
                    movie: heroMovie,
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => MovieDetailsScreen(movie: heroMovie),
                      ),
                    ),
                    onPlay: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => VideoPlayerScreen(
                            movie: heroMovie,
                          ),
                        ),
                      );
                    },
                  ),
                const SizedBox(height: 20),
                Consumer<DownloadProvider>(
                  builder: (context, downloads, _) {
                    final items = downloads.tasks;
                    if (items.isEmpty) return const SizedBox.shrink();

                    final movies = items
                        .map(
                          (task) => Movie(
                            id: task.tmdbId ?? task.id,
                            title: task.movieTitle,
                            overview: task.overview,
                            posterPath: task.posterPath,
                            backdropPath: task.backdropPath,
                            voteAverage: 0,
                            releaseDate: task.releaseDate,
                            genreIds: const [],
                          ),
                        )
                        .toList();

                    return MovieRow(
                      title: "My Downloads",
                      movies: movies,
                      onSeeAll: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const DownloadsScreen(),
                          ),
                        );
                      },
                      onMovieTap: (movie) {
                        final task = items.firstWhere(
                          (t) => (t.tmdbId ?? t.id) == movie.id,
                          orElse: () => items.first,
                        );
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) =>
                                DownloadProgressScreen(taskId: task.id),
                          ),
                        );
                      },
                    );
                  },
                ),
                MovieRow(
                  title: "Trending Now",
                  movies: provider.trendingMovies,
                  onMovieTap: (movie) => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => MovieDetailsScreen(movie: movie),
                    ),
                  ),
                ),
                MovieRow(
                  title: "Popular on Stream",
                  movies: provider.popularMovies,
                  onMovieTap: (movie) => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => MovieDetailsScreen(movie: movie),
                    ),
                  ),
                ),
                MovieRow(
                  title: "Top Rated",
                  movies: provider.topRatedMovies,
                  onMovieTap: (movie) => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => MovieDetailsScreen(movie: movie),
                    ),
                  ),
                ),
                MovieRow(
                  title: "Coming Soon",
                  movies: provider.upcomingMovies,
                  onMovieTap: (movie) => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => MovieDetailsScreen(movie: movie),
                    ),
                  ),
                ),
                const SizedBox(height: 40),
              ],
            ),
          );
        },
      ),
    );
  }
}
