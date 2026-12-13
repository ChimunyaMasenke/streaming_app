import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/movie.dart';
import '../models/torrent.dart';
import '../providers/download_provider.dart';
import '../services/yts_service.dart';
import '../services/movie_service.dart';
import '../screens/download_progress_screen.dart';

class DownloadBottomSheet extends StatefulWidget {
  final Movie movie;
  final MovieService movieService;

  const DownloadBottomSheet({
    super.key,
    required this.movie,
    required this.movieService,
  });

  static Future<void> show(
    BuildContext context,
    Movie movie,
    MovieService movieService,
  ) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => DownloadBottomSheet(
        movie: movie,
        movieService: movieService,
      ),
    );
  }

  @override
  State<DownloadBottomSheet> createState() => _DownloadBottomSheetState();
}

class _DownloadBottomSheetState extends State<DownloadBottomSheet> {
  final _yts = YtsService();

  late Future<List<YtsTorrent>> _torrentsFuture;
  bool _startingDownload = false;

  @override
  void initState() {
    super.initState();
    _torrentsFuture = _fetchTorrents();
  }

  Future<List<YtsTorrent>> _fetchTorrents() async {
    final year = widget.movie.releaseDate.isNotEmpty
        ? widget.movie.releaseDate.split('-')[0]
        : '';
    final imdbId = await widget.movieService.getImdbId(widget.movie.id);
    return _yts.getTorrents(
      widget.movie.title,
      year,
      imdbId: imdbId,
    );
  }

  Future<void> _startDownload(YtsTorrent torrent) async {
    setState(() => _startingDownload = true);

    final provider = context.read<DownloadProvider>();
    if (!provider.initialized) {
      await provider.init();
    }

    final taskId = provider.startDownload(
      magnetUrl: torrent.magnetUrl,
      movieTitle: widget.movie.title,
      quality: torrent.qualityLabel,
      tmdbId: widget.movie.id,
      overview: widget.movie.overview,
      posterPath: widget.movie.posterPath,
      backdropPath: widget.movie.backdropPath,
      releaseDate: widget.movie.releaseDate,
    );

    if (!mounted) return;
    Navigator.pop(context);

    if (taskId > 0) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => DownloadProgressScreen(taskId: taskId),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Color(0xFF111111),
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.white24,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              const Icon(Icons.download_rounded, color: Colors.amber, size: 22),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Download — ${widget.movie.title}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          const Text(
            'Powered by YTS \u00b7 Select a quality to download',
            style: TextStyle(color: Colors.white38, fontSize: 12),
          ),
          const SizedBox(height: 16),
          FutureBuilder<List<YtsTorrent>>(
            future: _torrentsFuture,
            builder: (context, snapshot) {
              if (snapshot.connectionState != ConnectionState.done) {
                return const Padding(
                  padding: EdgeInsets.symmetric(vertical: 40),
                  child: Center(
                    child: Column(
                      children: [
                        CircularProgressIndicator(color: Colors.amber),
                        SizedBox(height: 12),
                        Text(
                          'Finding torrents\u2026',
                          style: TextStyle(color: Colors.white54),
                        ),
                      ],
                    ),
                  ),
                );
              }

              final torrents = snapshot.data ?? [];

              if (torrents.isEmpty) {
                return const Padding(
                  padding: EdgeInsets.symmetric(vertical: 40),
                  child: Center(
                    child: Column(
                      children: [
                        Icon(Icons.search_off, color: Colors.white38, size: 48),
                        SizedBox(height: 12),
                        Text(
                          'No torrents found on YTS for this title.',
                          style: TextStyle(color: Colors.white54),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                );
              }

              return ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: torrents.length,
                separatorBuilder: (_, __) => const SizedBox(height: 10),
                itemBuilder: (_, i) => _TorrentCard(
                  torrent: torrents[i],
                  onStartDownload: () => _startDownload(torrents[i]),
                  isLoading: _startingDownload,
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _TorrentCard extends StatelessWidget {
  final YtsTorrent torrent;
  final VoidCallback onStartDownload;
  final bool isLoading;

  const _TorrentCard({
    required this.torrent,
    required this.onStartDownload,
    required this.isLoading,
  });

  @override
  Widget build(BuildContext context) {
    final healthColor = torrent.isHealthy ? Colors.greenAccent : Colors.orange;

    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF1E1E1E),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white10),
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _QualityBadge(label: torrent.qualityLabel),
              const SizedBox(width: 8),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: Colors.white10,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  torrent.typeLabel,
                  style: const TextStyle(
                    color: Colors.white60,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const Spacer(),
              Text(
                torrent.size,
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Icon(Icons.circle, color: healthColor, size: 8),
              const SizedBox(width: 6),
              Text(
                '${torrent.seeds} seeds \u00b7 ${torrent.peers} peers',
                style: TextStyle(color: healthColor, fontSize: 12),
              ),
            ],
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: isLoading ? null : onStartDownload,
              icon: isLoading
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.black,
                      ),
                    )
                  : const Icon(Icons.download, size: 18),
              label: Text(isLoading ? 'Starting\u2026' : 'Start Download'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.amber,
                foregroundColor: Colors.black,
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                textStyle: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _QualityBadge extends StatelessWidget {
  final String label;
  const _QualityBadge({required this.label});

  Color get _bg {
    switch (label) {
      case '2160P':
        return const Color(0xFF8B5CF6);
      case '1080P':
        return Colors.amber;
      default:
        return const Color(0xFF22C55E);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: _bg,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: Colors.black,
          fontSize: 12,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.5,
        ),
      ),
    );
  }
}
