import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:libtorrent_flutter/libtorrent_flutter.dart';
import 'package:path_provider/path_provider.dart';

//Status enum for downloads
enum DownloadState { queued, downloading, seeding, paused, done, error }

class DownloadTask {
  final int id;
  final int? tmdbId;
  final String movieTitle;
  final String overview;
  final String posterPath;
  final String backdropPath;
  final String releaseDate;
  final String quality;
  final String magnetUrl;
  final String savePath;
  DownloadState state;
  double progress;
  int downloadRate;
  int uploadRate;
  int numPeers;
  int numSeeds;
  int totalDone;
  int totalWanted;
  String? errorMessage;

  DownloadTask({
    required this.id,
    this.tmdbId,
    required this.movieTitle,
    this.overview = '',
    this.posterPath = '',
    this.backdropPath = '',
    this.releaseDate = '',
    required this.quality,
    required this.magnetUrl,
    required this.savePath,
    this.state = DownloadState.queued,
    this.progress = 0,
    this.downloadRate = 0,
    this.uploadRate = 0,
    this.numPeers = 0,
    this.numSeeds = 0,
    this.totalDone = 0,
    this.totalWanted = 0,
    this.errorMessage,
  });

  String get progressPercent => '${(progress * 100).toStringAsFixed(1)}%';
  String get downloadSpeed => _formatSpeed(downloadRate);
  String get uploadSpeed => _formatSpeed(uploadRate);
  String get downloadedFormatted => _formatBytes(totalDone);
  String get totalFormatted => _formatBytes(totalWanted);

  static String _formatSpeed(int bytesPerSec) {
    if (bytesPerSec >= 1024 * 1024) {
      return '${(bytesPerSec / (1024 * 1024)).toStringAsFixed(1)} MB/s';
    } else if (bytesPerSec >= 1024) {
      return '${(bytesPerSec / 1024).toStringAsFixed(0)} KB/s';
    }
    return '${bytesPerSec} B/s';
  }

  static String _formatBytes(int bytes) {
    if (bytes >= 1024 * 1024 * 1024) {
      return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(2)} GB';
    } else if (bytes >= 1024 * 1024) {
      return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
    } else if (bytes >= 1024) {
      return '${(bytes / 1024).toStringAsFixed(0)} KB';
    }
    return '$bytes B';
  }
}

class DownloadProvider with ChangeNotifier {
  LibtorrentFlutter? _engine;
  bool _initialized = false;
  final Map<int, DownloadTask> _tasks = {};
  int _nextId = 1;
  String _defaultSavePath = '';

  bool get initialized => _initialized;
  List<DownloadTask> get tasks => _tasks.values.toList();
  List<DownloadTask> get activeTasks => _tasks.values
      .where((t) =>
          t.state == DownloadState.downloading ||
          t.state == DownloadState.queued ||
          t.state == DownloadState.seeding ||
          t.state == DownloadState.paused)
      .toList();
  List<DownloadTask> get completedTasks =>
      _tasks.values.where((t) => t.state == DownloadState.done).toList();

  Future<void> init() async {
    if (_initialized) return;
    try {
      final appDir = await getApplicationSupportDirectory();
      _defaultSavePath = '${appDir.path}/Downloads';
      final dir = Directory(_defaultSavePath);
      if (!dir.existsSync()) {
        dir.createSync(recursive: true);
      }

      debugPrint('[DownloadProvider] Save path: $_defaultSavePath');

      await LibtorrentFlutter.init(
        defaultSavePath: _defaultSavePath,
        fetchTrackers: true,
      );

      _engine = LibtorrentFlutter.instance;
      _initialized = true;

      _engine!.torrentUpdates.listen(_onTorrentUpdates);
      debugPrint('[DownloadProvider] Engine initialized successfully');
      notifyListeners();
    } catch (e) {
      debugPrint('[DownloadProvider] Init failed: $e');
      if (e is Error) {
        debugPrint('[DownloadProvider] Stack: ${e.stackTrace}');
      }
    }
  }

  void _onTorrentUpdates(Map<int, TorrentInfo> torrents) {
    bool changed = false;
    for (final entry in torrents.entries) {
      final task = _tasks[entry.key];
      if (task == null) continue;

      final info = entry.value;
      task.progress = info.progress;
      task.downloadRate = info.downloadRate;
      task.uploadRate = info.uploadRate;
      task.numPeers = info.numPeers;
      task.numSeeds = info.numSeeds;
      task.totalDone = info.totalDone;
      task.totalWanted = info.totalWanted;

      if (info.isPaused) {
        task.state = DownloadState.paused;
      } else {
        switch (info.state) {
          case TorrentState.checkingFiles:
          case TorrentState.downloadingMetadata:
          case TorrentState.allocating:
          case TorrentState.checkingResume:
            task.state = DownloadState.queued;
          case TorrentState.downloading:
            task.state = DownloadState.downloading;
          case TorrentState.seeding:
            task.state = DownloadState.seeding;
          case TorrentState.finished:
            task.state = DownloadState.done;
          case TorrentState.error:
            task.state = DownloadState.error;
            task.errorMessage = info.errorMsg.isNotEmpty
                ? info.errorMsg
                : 'Torrent engine error';
          case TorrentState.unknown:
            break;
        }
      }

      if (info.isFinished) {
        task.state = DownloadState.done;
      }

      changed = true;
    }
    if (changed) notifyListeners();
  }

  int startDownload({
    required String magnetUrl,
    required String movieTitle,
    required String quality,
    int? tmdbId,
    String overview = '',
    String posterPath = '',
    String backdropPath = '',
    String releaseDate = '',
  }) {
    if (_engine == null) {
      debugPrint('[DownloadProvider] Engine not initialized');
      return -1;
    }

    final id = _nextId++;
    final saveDir = '$_defaultSavePath/$movieTitle ($quality)';

    _tasks[id] = DownloadTask(
      id: id,
      tmdbId: tmdbId,
      movieTitle: movieTitle,
      overview: overview,
      posterPath: posterPath,
      backdropPath: backdropPath,
      releaseDate: releaseDate,
      quality: quality,
      magnetUrl: magnetUrl,
      savePath: saveDir,
    );

    try {
      debugPrint('[DownloadProvider] Adding magnet: $magnetUrl');
      _engine!.addMagnet(magnetUrl, saveDir);
      debugPrint('[DownloadProvider] Magnet added, id=$id');
      notifyListeners();
    } catch (e) {
      debugPrint('[DownloadProvider] addMagnet failed: $e');
      _tasks[id]!.state = DownloadState.error;
      _tasks[id]!.errorMessage = e.toString();
      notifyListeners();
    }

    return id;
  }

  void pauseDownload(int id) {
    _engine?.pauseTorrent(id);
  }

  void resumeDownload(int id) {
    _engine?.resumeTorrent(id);
  }

  void removeDownload(int id, {bool deleteFiles = false}) {
    _engine?.removeTorrent(id, deleteFiles: deleteFiles);
    _tasks.remove(id);
    notifyListeners();
  }

  void disposeAll() {
    _engine?.disposeAll();
    _tasks.clear();
    notifyListeners();
  }

  @override
  void dispose() {
    _engine?.dispose();
    super.dispose();
  }
}
