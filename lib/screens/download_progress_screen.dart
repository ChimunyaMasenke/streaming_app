import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/download_provider.dart';

class DownloadProgressScreen extends StatelessWidget {
  final int taskId;

  const DownloadProgressScreen({super.key, required this.taskId});

  @override
  Widget build(BuildContext context) {
    return Consumer<DownloadProvider>(
      builder: (context, provider, _) {
        final task = provider.tasks.cast<DownloadTask?>().firstWhere(
              (t) => t?.id == taskId,
              orElse: () => null,
            );

        if (task == null) {
          return Scaffold(
            backgroundColor: Colors.black,
            appBar: AppBar(
              title: const Text('Download', style: TextStyle(color: Colors.white)),
              backgroundColor: Colors.black,
              iconTheme: const IconThemeData(color: Colors.white),
            ),
            body: const Center(
              child: Text('Download not found.',
                  style: TextStyle(color: Colors.white54)),
            ),
          );
        }

        final isActive = task.state == DownloadState.downloading ||
            task.state == DownloadState.seeding;
        final isPaused = task.state == DownloadState.paused;
        final isDone = task.state == DownloadState.done;
        final isError = task.state == DownloadState.error;

        return Scaffold(
          backgroundColor: Colors.black,
          appBar: AppBar(
            title: const Text('Download', style: TextStyle(color: Colors.white)),
            backgroundColor: Colors.black,
            iconTheme: const IconThemeData(color: Colors.white),
          ),
          body: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 20),
                Center(
                  child: Icon(
                    isDone
                        ? Icons.check_circle
                        : isError
                            ? Icons.error
                            : Icons.download_rounded,
                    size: 64,
                    color: isDone
                        ? Colors.greenAccent
                        : isError
                            ? Colors.redAccent
                            : Colors.amber,
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  task.movieTitle,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.amber.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    task.quality,
                    style: const TextStyle(
                      color: Colors.amber,
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                    ),
                  ),
                ),
                const SizedBox(height: 32),

                // Progress bar
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(
                    value: task.progress,
                    minHeight: 10,
                    backgroundColor: Colors.white12,
                    valueColor: AlwaysStoppedAnimation<Color>(
                      isDone ? Colors.greenAccent : Colors.amber,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  task.progressPercent,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 24),

                // Stats
                _StatRow(
                    icon: Icons.speed,
                    label: 'Speed',
                    value: task.downloadSpeed),
                const SizedBox(height: 12),
                _StatRow(
                    icon: Icons.cloud_download,
                    label: 'Downloaded',
                    value:
                        '${task.downloadedFormatted} / ${task.totalFormatted}'),
                const SizedBox(height: 12),
                _StatRow(
                    icon: Icons.people,
                    label: 'Peers / Seeds',
                    value: '${task.numPeers} / ${task.numSeeds}'),
                const SizedBox(height: 12),
                _StatRow(
                  icon: Icons.info_outline,
                  label: 'Status',
                  value: isDone
                      ? 'Complete'
                      : isPaused
                          ? 'Paused'
                          : isError
                              ? 'Error'
                              : isActive
                                  ? 'Downloading'
                                  : 'Queued',
                  valueColor: isDone
                      ? Colors.greenAccent
                      : isError
                          ? Colors.redAccent
                          : null,
                ),

                if (isError && task.errorMessage != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    task.errorMessage!,
                    style: const TextStyle(color: Colors.redAccent, fontSize: 13),
                  ),
                ],

                const Spacer(),

                // Actions
                Row(
                  children: [
                    if (isActive)
                      Expanded(
                        child: _ActionBtn(
                          icon: Icons.pause,
                          label: 'Pause',
                          onTap: () =>
                              context.read<DownloadProvider>().pauseDownload(taskId),
                        ),
                      ),
                    if (isPaused)
                      Expanded(
                        child: _ActionBtn(
                          icon: Icons.play_arrow,
                          label: 'Resume',
                          onTap: () =>
                              context.read<DownloadProvider>().resumeDownload(taskId),
                        ),
                      ),
                    if (isDone || isError)
                      Expanded(
                        child: _ActionBtn(
                          icon: Icons.folder_open,
                          label: 'Open Folder',
                          onTap: () {
                            // TODO: open file location
                          },
                        ),
                      ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _ActionBtn(
                        icon: Icons.delete_outline,
                        label: 'Remove',
                        color: Colors.redAccent,
                        onTap: () {
                          context
                              .read<DownloadProvider>()
                              .removeDownload(taskId, deleteFiles: true);
                          Navigator.pop(context);
                        },
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _StatRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color? valueColor;

  const _StatRow({
    required this.icon,
    required this.label,
    required this.value,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, color: Colors.white38, size: 18),
        const SizedBox(width: 10),
        Text(
          label,
          style: const TextStyle(color: Colors.white54, fontSize: 14),
        ),
        const Spacer(),
        Text(
          value,
          style: TextStyle(
            color: valueColor ?? Colors.white,
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

class _ActionBtn extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color? color;

  const _ActionBtn({
    required this.icon,
    required this.label,
    required this.onTap,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final c = color ?? Colors.amber;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: c.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: c.withValues(alpha: 0.4)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: c, size: 18),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                color: c,
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
