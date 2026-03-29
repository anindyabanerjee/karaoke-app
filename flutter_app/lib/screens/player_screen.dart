import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/song.dart';
import '../services/audio_service.dart';
import '../widgets/waveform_progress.dart';
import '../widgets/stem_mixer.dart';

class PlayerScreen extends StatefulWidget {
  final Song song;
  const PlayerScreen({super.key, required this.song});

  @override
  State<PlayerScreen> createState() => _PlayerScreenState();
}

class _PlayerScreenState extends State<PlayerScreen> {
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadTracks();
  }

  Future<void> _loadTracks() async {
    final audio = context.read<AudioService>();
    try {
      await audio.loadTracks(
        instrumentalPath: widget.song.instrumentalStemPath!,
        vocalsPath: widget.song.vocalsStemPath,
      );
      setState(() => _loading = false);
    } catch (e) {
      setState(() {
        _loading = false;
        _error = 'Failed to load audio: $e';
      });
    }
  }

  @override
  void dispose() {
    context.read<AudioService>().pause();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.song.title, overflow: TextOverflow.ellipsis),
        actions: [
          IconButton(
            icon: const Icon(Icons.tune),
            tooltip: 'Stem mixer',
            onPressed: () => _showStemMixer(context),
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(child: Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)))
              : _buildPlayer(context),
    );
  }

  Widget _buildPlayer(BuildContext context) {
    return Consumer<AudioService>(
      builder: (context, audio, _) {
        return Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              const Spacer(),

              // Album art placeholder
              Container(
                width: 220,
                height: 220,
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.primaryContainer,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Icon(
                  Icons.music_note,
                  size: 80,
                  color: Theme.of(context).colorScheme.primary,
                ),
              ),

              const SizedBox(height: 32),

              // Title
              Text(
                widget.song.title,
                style: Theme.of(context).textTheme.headlineSmall,
                textAlign: TextAlign.center,
              ),
              if (widget.song.artist != null) ...[
                const SizedBox(height: 4),
                Text(
                  widget.song.artist!,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: Theme.of(context).colorScheme.onSurface.withOpacity(0.6),
                      ),
                ),
              ],

              const SizedBox(height: 32),

              // Waveform / progress bar
              WaveformProgress(
                progress: audio.progress,
                duration: audio.duration,
                position: audio.position,
                onSeek: (pos) => audio.seekTo(pos),
              ),

              const SizedBox(height: 8),

              // Time labels
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(_formatDuration(audio.position), style: Theme.of(context).textTheme.bodySmall),
                  Text(_formatDuration(audio.duration), style: Theme.of(context).textTheme.bodySmall),
                ],
              ),

              const SizedBox(height: 32),

              // Main controls
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // Toggle vocals
                  IconButton.outlined(
                    tooltip: audio.vocalsEnabled ? 'Mute vocals' : 'Enable vocals',
                    icon: Icon(audio.vocalsEnabled ? Icons.record_voice_over : Icons.voice_over_off),
                    onPressed: audio.toggleVocals,
                  ),

                  const SizedBox(width: 16),

                  // Rewind 10s
                  IconButton(
                    icon: const Icon(Icons.replay_10),
                    iconSize: 36,
                    onPressed: () => audio.seekTo(
                      Duration(seconds: (audio.position.inSeconds - 10).clamp(0, audio.duration.inSeconds)),
                    ),
                  ),

                  const SizedBox(width: 8),

                  // Play / Pause
                  FilledButton(
                    onPressed: audio.isPlaying ? audio.pause : audio.play,
                    style: FilledButton.styleFrom(
                      shape: const CircleBorder(),
                      padding: const EdgeInsets.all(20),
                    ),
                    child: Icon(
                      audio.isPlaying ? Icons.pause : Icons.play_arrow,
                      size: 36,
                    ),
                  ),

                  const SizedBox(width: 8),

                  // Forward 10s
                  IconButton(
                    icon: const Icon(Icons.forward_10),
                    iconSize: 36,
                    onPressed: () => audio.seekTo(
                      Duration(seconds: (audio.position.inSeconds + 10).clamp(0, audio.duration.inSeconds)),
                    ),
                  ),

                  const SizedBox(width: 16),

                  // Stem mixer shortcut
                  IconButton.outlined(
                    tooltip: 'Stem mixer',
                    icon: const Icon(Icons.equalizer),
                    onPressed: () => _showStemMixer(context),
                  ),
                ],
              ),

              const Spacer(),
            ],
          ),
        );
      },
    );
  }

  void _showStemMixer(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => ChangeNotifierProvider.value(
        value: context.read<AudioService>(),
        child: StemMixer(song: widget.song),
      ),
    );
  }

  String _formatDuration(Duration d) {
    final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$m:$s';
  }
}
