import 'package:flutter/material.dart';
import '../models/song.dart';

class SongCard extends StatelessWidget {
  final Song song;
  final VoidCallback? onTap;
  final VoidCallback onDelete;

  const SongCard({
    super.key,
    required this.song,
    this.onTap,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: _buildLeading(context),
        title: Text(song.title, maxLines: 1, overflow: TextOverflow.ellipsis),
        subtitle: _buildSubtitle(context),
        trailing: PopupMenuButton<String>(
          onSelected: (value) {
            if (value == 'delete') onDelete();
          },
          itemBuilder: (_) => [
            const PopupMenuItem(value: 'delete', child: Text('Delete')),
          ],
        ),
        onTap: onTap,
      ),
    );
  }

  Widget _buildLeading(BuildContext context) {
    return Container(
      width: 52,
      height: 52,
      decoration: BoxDecoration(
        color: _statusColor(context).withOpacity(0.15),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Icon(_statusIcon, color: _statusColor(context), size: 28),
    );
  }

  Widget? _buildSubtitle(BuildContext context) {
    switch (song.status) {
      case SongStatus.processing:
        return Row(
          children: [
            SizedBox(
              width: 12,
              height: 12,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: Theme.of(context).colorScheme.primary,
              ),
            ),
            const SizedBox(width: 6),
            const Text('Processing…'),
          ],
        );
      case SongStatus.ready:
        return Text(
          song.youtubeUrl != null ? 'YouTube' : 'Local file',
          style: TextStyle(color: Theme.of(context).colorScheme.onSurface.withOpacity(0.5)),
        );
      case SongStatus.failed:
        return Text(
          'Processing failed',
          style: TextStyle(color: Theme.of(context).colorScheme.error),
        );
      default:
        return null;
    }
  }

  Color _statusColor(BuildContext context) {
    switch (song.status) {
      case SongStatus.ready:
        return Theme.of(context).colorScheme.primary;
      case SongStatus.processing:
        return Theme.of(context).colorScheme.tertiary;
      case SongStatus.failed:
        return Theme.of(context).colorScheme.error;
      default:
        return Theme.of(context).colorScheme.onSurface;
    }
  }

  IconData get _statusIcon {
    switch (song.status) {
      case SongStatus.ready:
        return Icons.music_note;
      case SongStatus.processing:
        return Icons.hourglass_top;
      case SongStatus.failed:
        return Icons.error_outline;
      default:
        return Icons.music_note;
    }
  }
}
