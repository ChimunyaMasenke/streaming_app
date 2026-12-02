import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/movie_provider.dart';
import '../providers/profile_provider.dart';
import '../widgets/movie_widgets.dart';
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

          return SingleChildScrollView(
            child: Column(
              children: [
                if (provider.trendingMovies.isNotEmpty)
                  HeroBanner(
                    movie: provider.trendingMovies[0],
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => MovieDetailsScreen(movie: provider.trendingMovies[0]),
                      ),
                    ),
                    onPlay: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => VideoPlayerScreen(
                            movie: provider.trendingMovies[0],
                          ),
                        ),
                      );
                    },
                  ),
                const SizedBox(height: 20),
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
