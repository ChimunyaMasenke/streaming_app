import 'dart:io';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/movie.dart';
import '../providers/download_provider.dart';
import '../widgets/movie_widgets.dart';
import 'download_progress_screen.dart';
import 'copper_media_player.dart';

class DownloadsScreen extends StatefulWidget {
  const DownloadsScreen({super.key});

  @override
  State<DownloadsScreen> createState() => _DownloadsScreenState();
}

class _DownloadsScreenState extends State<DownloadsScreen> {
  bool _showFilesView = false;
  int? _selectedTaskId;

  Movie _movieFromTask(DownloadTask task) {
    return Movie(
      id: task.tmdbId ?? task.id,
      title: task.movieTitle,
      overview: task.overview,
      posterPath: task.posterPath,
      backdropPath: task.backdropPath,
      voteAverage: 0,
      releaseDate: task.releaseDate,
      genreIds: const [],
    );
  }

  bool _isPlayableFile(String path) {
    final lower = path.toLowerCase();
    return lower.endsWith('.mp4') ||
        lower.endsWith('.mkv') ||
        lower.endsWith('.avi') ||
        lower.endsWith('.mov') ||
        lower.endsWith('.m4v') ||
        lower.endsWith('.webm');
  }

  List<FileSystemEntity> _filesForTask(DownloadTask task) {
    final dir = Directory(task.savePath);
    if (!dir.existsSync()) return const [];
    final entities = dir.listSync(recursive: true)
      ..sort((a, b) => a.path.toLowerCase().compareTo(b.path.toLowerCase()));
    return entities;
  }

  String _formatBytes(int bytes) {
    if (bytes >= 1024 * 1024 * 1024) {
      return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(2)} GB';
    } else if (bytes >= 1024 * 1024) {
      return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
    } else if (bytes >= 1024) {
      return '${(bytes / 1024).toStringAsFixed(0)} KB';
    }
    return '$bytes B';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        iconTheme: const IconThemeData(color: Colors.white),
        title: const Text(
          'Downloads',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
      ),
      body: Consumer<DownloadProvider>(
        builder: (context, provider, _) {
          final tasks = provider.tasks;
          if (tasks.isEmpty) {
            return const Center(
              child: Text(
                'No downloads yet.',
                style: TextStyle(color: Colors.white54, fontSize: 16),
              ),
            );
          }

          final selectedTask = tasks.cast<DownloadTask?>().firstWhere(
                (t) => t?.id == _selectedTaskId,
                orElse: () => null,
              );

          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                child: Row(
                  children: [
                    _ViewToggleChip(
                      label: 'Library',
                      selected: !_showFilesView,
                      onTap: () => setState(() => _showFilesView = false),
                    ),
                    const SizedBox(width: 10),
                    _ViewToggleChip(
                      label: 'Files',
                      selected: _showFilesView,
                      onTap: () => setState(() => _showFilesView = true),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: _showFilesView
                    ? _buildFilesView(tasks, selectedTask)
                    : _buildLibraryView(tasks),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildLibraryView(List<DownloadTask> tasks) {
    final ready = tasks.where((t) => t.state == DownloadState.done).toList();
    final downloading = tasks
        .where((t) =>
            t.state == DownloadState.downloading ||
            t.state == DownloadState.queued ||
            t.state == DownloadState.seeding ||
            t.state == DownloadState.paused ||
            t.state == DownloadState.error)
        .toList();

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (ready.isNotEmpty)
            _DownloadSection(
              title: 'Ready to Watch',
              tasks: ready,
              movieFromTask: _movieFromTask,
              onTap: (task) {
                setState(() {
                  _selectedTaskId = task.id;
                  _showFilesView = true;
                });
              },
              badgeBuilder: (_) => const _StatusBadge(
                label: 'Ready',
                color: Colors.greenAccent,
              ),
            ),
          if (downloading.isNotEmpty)
            _DownloadSection(
              title: 'Downloading',
              tasks: downloading,
              movieFromTask: _movieFromTask,
              onTap: (task) {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => DownloadProgressScreen(taskId: task.id),
                  ),
                );
              },
              badgeBuilder: (task) => _StatusBadge(
                label: task.state == DownloadState.downloading
                    ? task.progressPercent
                    : task.state == DownloadState.paused
                        ? 'Paused'
                        : task.state == DownloadState.error
                            ? 'Error'
                            : task.state == DownloadState.seeding
                                ? 'Seeding'
                                : 'Queued',
                color: task.state == DownloadState.error
                    ? Colors.redAccent
                    : Colors.amber,
              ),
            ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _buildFilesView(List<DownloadTask> tasks, DownloadTask? selectedTask) {
    final task = selectedTask ?? tasks.first;
    final files = _filesForTask(task)
        .whereType<File>()
        .toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        const Text(
          'Selected download',
          style: TextStyle(color: Colors.white54, fontSize: 12),
        ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: const Color(0xFF1A1A1A),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: Colors.white12),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<int>(
              value: task.id,
              isExpanded: true,
              dropdownColor: const Color(0xFF1A1A1A),
              iconEnabledColor: Colors.amber,
              style: const TextStyle(color: Colors.white),
              items: tasks
                  .map(
                    (t) => DropdownMenuItem<int>(
                      value: t.id,
                      child: Text(
                        '${t.movieTitle} (${t.quality})',
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  )
                  .toList(),
              onChanged: (value) {
                if (value == null) return;
                setState(() => _selectedTaskId = value);
              },
            ),
          ),
        ),
        const SizedBox(height: 16),
        Text(
          task.movieTitle,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          task.savePath,
          style: const TextStyle(color: Colors.white54, fontSize: 12),
        ),
        const SizedBox(height: 16),
        const Text(
          'Files',
          style: TextStyle(
            color: Colors.white,
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 10),
        if (files.isEmpty)
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFF1A1A1A),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.white10),
            ),
            child: const Text(
              'No files found in this download folder yet.',
              style: TextStyle(color: Colors.white54),
            ),
          )
        else
          ...files.map((file) {
            final name = file.path.split(Platform.pathSeparator).last;
            final size = file.existsSync() ? file.lengthSync() : 0;
            final playable = _isPlayableFile(file.path);
            return Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFF1A1A1A),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.white10),
              ),
              child: Row(
                children: [
                  Icon(
                    playable ? Icons.movie : Icons.insert_drive_file,
                    color: playable ? Colors.amber : Colors.white38,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          name,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _formatBytes(size),
                          style: const TextStyle(
                            color: Colors.white54,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (playable)
                    TextButton.icon(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => CopperMediaPlayer(
                              initialSource: file.path,
                              title: task.movieTitle,
                            ),
                          ),
                        );
                      },
                      icon: const Icon(Icons.play_arrow, color: Colors.black),
                      label: const Text(
                        'Play',
                        style: TextStyle(
                          color: Colors.black,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      style: TextButton.styleFrom(
                        backgroundColor: Colors.amber,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                    ),
                ],
              ),
            );
          }),
      ],
    );
  }
}

class _DownloadSection extends StatelessWidget {
  final String title;
  final List<DownloadTask> tasks;
  final Movie Function(DownloadTask) movieFromTask;
  final void Function(DownloadTask) onTap;
  final Widget Function(DownloadTask) badgeBuilder;

  const _DownloadSection({
    required this.title,
    required this.tasks,
    required this.movieFromTask,
    required this.onTap,
    required this.badgeBuilder,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Text(
            title,
            style: Theme.of(context).textTheme.titleLarge,
          ),
        ),
        SizedBox(
          height: 230,
          child: ListView.builder(
            padding: const EdgeInsets.only(left: 16),
            scrollDirection: Axis.horizontal,
            itemCount: tasks.length,
            itemBuilder: (context, index) {
              final task = tasks[index];
              final movie = movieFromTask(task);
              return SizedBox(
                width: 142,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      height: 190,
                      child: MovieCard(
                        movie: movie,
                        onTap: () => onTap(task),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Padding(
                      padding: const EdgeInsets.only(right: 12),
                      child: badgeBuilder(task),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _StatusBadge extends StatelessWidget {
  final String label;
  final Color color;

  const _StatusBadge({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _ViewToggleChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _ViewToggleChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? Colors.amber : const Color(0xFF1A1A1A),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected ? Colors.amber : Colors.white24,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? Colors.black : Colors.white,
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}
