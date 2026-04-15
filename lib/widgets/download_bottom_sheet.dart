import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/movie.dart';
import '../models/torrent.dart';
import '../services/yts_service.dart';
import '../services/movie_service.dart';

/// A modal bottom sheet that lets the user pick a torrent quality and either
/// open the magnet link (system torrent client) or download the .torrent file.
class DownloadBottomSheet extends StatefulWidget {
  final Movie movie;
  final MovieService movieService;

  const DownloadBottomSheet({
    super.key,
    required this.movie,
    required this.movieService,
  });

  /// Convenience helper — call this instead of manually pushing the sheet.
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

  @override
  void initState() {
    super.initState();
    _torrentsFuture = _fetchTorrents();
  }

  Future<List<YtsTorrent>> _fetchTorrents() async {
    final year = widget.movie.releaseDate.isNotEmpty
        ? widget.movie.releaseDate.split('-')[0]
        : '';
    // Try to get IMDB ID for more precise YTS matching.
    final imdbId = await widget.movieService.getImdbId(widget.movie.id);
    return _yts.getTorrents(
      widget.movie.title,
      year,
      imdbId: imdbId,
    );
  }

  // ─────────────── helpers ───────────────

  Future<void> _launchMagnet(String magnetUrl) async {
    final uri = Uri.parse(magnetUrl);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'No torrent client found. Install one to open magnet links.',
            ),
          ),
        );
      }
    }
  }

  Future<void> _openTorrentFile(String torrentUrl) async {
    final uri = Uri.parse(torrentUrl);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  // ─────────────── build ───────────────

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
          // Drag handle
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

          // Header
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
            'Powered by YTS · Select a quality to download',
            style: TextStyle(color: Colors.white38, fontSize: 12),
          ),
          const SizedBox(height: 16),

          // Torrent list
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
                          'Finding torrents…',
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
                  onMagnet: () => _launchMagnet(torrents[i].magnetUrl),
                  onTorrentFile: () => _openTorrentFile(torrents[i].torrentUrl),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────
//  Single quality card
// ─────────────────────────────────────────

class _TorrentCard extends StatelessWidget {
  final YtsTorrent torrent;
  final VoidCallback onMagnet;
  final VoidCallback onTorrentFile;

  const _TorrentCard({
    required this.torrent,
    required this.onMagnet,
    required this.onTorrentFile,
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
          // Quality badge + type + size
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

          // Seeds / peers
          Row(
            children: [
              Icon(Icons.circle, color: healthColor, size: 8),
              const SizedBox(width: 6),
              Text(
                '${torrent.seeds} seeds · ${torrent.peers} peers',
                style: TextStyle(color: healthColor, fontSize: 12),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Action buttons
          Row(
            children: [
              Expanded(
                child: _ActionButton(
                  icon: Icons.link,
                  label: 'Magnet Link',
                  color: Colors.amber,
                  onTap: onMagnet,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _ActionButton(
                  icon: Icons.file_download_outlined,
                  label: '.torrent File',
                  color: const Color(0xFF3D8EDB),
                  onTap: onTorrentFile,
                ),
              ),
            ],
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
        return const Color(0xFF8B5CF6); // purple for 4K
      case '1080P':
        return Colors.amber;
      default:
        return const Color(0xFF22C55E); // green for 720p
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

class _ActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _ActionButton({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 11),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: color.withValues(alpha: 0.4)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: color, size: 16),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                color: color,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
