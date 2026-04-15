/// Represents a single torrent entry returned by the YTS API.
class YtsTorrent {
  final String quality;     // e.g. "720p", "1080p", "2160p"
  final String type;        // e.g. "bluray", "web"
  final String size;        // human-readable, e.g. "1.42 GB"
  final int seeds;
  final int peers;
  final String hash;        // info-hash for magnet link
  final String magnetUrl;   // ready-to-use magnet: URI
  final String torrentUrl;  // direct .torrent file download URL
  final String movieTitle;  // full title (used in magnet dn= param)

  const YtsTorrent({
    required this.quality,
    required this.type,
    required this.size,
    required this.seeds,
    required this.peers,
    required this.hash,
    required this.magnetUrl,
    required this.torrentUrl,
    required this.movieTitle,
  });

  /// Badge label shown on the quality card.
  String get qualityLabel => quality.toUpperCase();

  /// Icon label for the torrent type.
  String get typeLabel {
    switch (type.toLowerCase()) {
      case 'bluray':
        return 'BluRay';
      case 'web':
        return 'WEB';
      default:
        return type;
    }
  }

  /// Whether this torrent has enough seeds to be considered healthy.
  bool get isHealthy => seeds >= 10;
}
