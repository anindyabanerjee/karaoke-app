import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/song.dart';
import '../services/audio_service.dart';

class StemMixer extends StatelessWidget {
  final Song song;
  const StemMixer({super.key, required this.song});

  @override
  Widget build(BuildContext context) {
    return Consumer<AudioService>(
      builder: (context, audio, _) {
        return Padding(
          padding: EdgeInsets.only(
            left: 24, right: 24, top: 24,
            bottom: MediaQuery.of(context).viewInsets.bottom + 24,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text('Stem mixer', style: Theme.of(context).textTheme.titleLarge),
                  const Spacer(),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                'Adjust the volume of each instrument layer independently.',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.onSurface.withOpacity(0.6),
                    ),
              ),
              const SizedBox(height: 24),
              _StemSlider(
                label: 'Instrumental',
                icon: Icons.music_note,
                value: audio.instrumentalVolume,
                available: song.instrumentalStemPath != null,
                onChanged: audio.setInstrumentalVolume,
              ),
              _StemSlider(
                label: 'Vocals',
                icon: Icons.mic,
                value: audio.vocalsEnabled ? audio.vocalVolume : 0,
                available: song.vocalsStemPath != null,
                onChanged: (v) {
                  audio.setVocalVolume(v);
                  if (v > 0 && !audio.vocalsEnabled) audio.toggleVocals();
                  if (v == 0 && audio.vocalsEnabled) audio.toggleVocals();
                },
              ),
              _StemSlider(
                label: 'Drums',
                icon: Icons.album,
                value: 1.0,
                available: song.drumsStemPath != null,
                onChanged: (_) {}, // TODO: wire to drums player
              ),
              _StemSlider(
                label: 'Bass',
                icon: Icons.graphic_eq,
                value: 1.0,
                available: song.bassStemPath != null,
                onChanged: (_) {}, // TODO: wire to bass player
              ),
              const SizedBox(height: 16),
            ],
          ),
        );
      },
    );
  }
}

class _StemSlider extends StatelessWidget {
  final String label;
  final IconData icon;
  final double value;
  final bool available;
  final ValueChanged<double> onChanged;

  const _StemSlider({
    required this.label,
    required this.icon,
    required this.value,
    required this.available,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final color = available
        ? Theme.of(context).colorScheme.primary
        : Theme.of(context).colorScheme.onSurface.withOpacity(0.3);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Icon(icon, color: color, size: 22),
          const SizedBox(width: 12),
          SizedBox(
            width: 90,
            child: Text(
              label,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: available ? null : Theme.of(context).colorScheme.onSurface.withOpacity(0.3),
                  ),
            ),
          ),
          Expanded(
            child: Slider(
              value: available ? value : 0,
              onChanged: available ? onChanged : null,
              min: 0,
              max: 1,
              divisions: 20,
            ),
          ),
          SizedBox(
            width: 36,
            child: Text(
              available ? '${(value * 100).toInt()}%' : 'N/A',
              style: Theme.of(context).textTheme.bodySmall,
              textAlign: TextAlign.right,
            ),
          ),
        ],
      ),
    );
  }
}
