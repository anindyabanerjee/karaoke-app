import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:hive/hive.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';
import '../models/song.dart';
import '../services/api_service.dart';
import '../utils/constants.dart';

class ImportScreen extends StatefulWidget {
  const ImportScreen({super.key});

  @override
  State<ImportScreen> createState() => _ImportScreenState();
}

class _ImportScreenState extends State<ImportScreen> {
  final _urlController = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  _ImportMode _mode = _ImportMode.youtube;
  _ProcessingState _state = _ProcessingState.idle;
  String _statusMessage = '';
  int _progressPercent = 0;
  String? _currentJobId;
  Timer? _pollTimer;

  @override
  void dispose() {
    _urlController.dispose();
    _pollTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Import Song')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Mode toggle
              SegmentedButton<_ImportMode>(
                segments: const [
                  ButtonSegment(
                    value: _ImportMode.youtube,
                    icon: Icon(Icons.play_circle_outline),
                    label: Text('YouTube'),
                  ),
                  ButtonSegment(
                    value: _ImportMode.file,
                    icon: Icon(Icons.audio_file),
                    label: Text('MP3 File'),
                  ),
                ],
                selected: {_mode},
                onSelectionChanged: _state == _ProcessingState.idle
                    ? (s) => setState(() => _mode = s.first)
                    : null,
              ),

              const SizedBox(height: 32),

              if (_mode == _ImportMode.youtube) ...[
                Text(
                  'Paste a YouTube URL',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _urlController,
                  enabled: _state == _ProcessingState.idle,
                  keyboardType: TextInputType.url,
                  decoration: const InputDecoration(
                    hintText: 'https://youtube.com/watch?v=...',
                    prefixIcon: Icon(Icons.link),
                    border: OutlineInputBorder(),
                  ),
                  validator: (v) {
                    if (v == null || v.trim().isEmpty) {
                      return 'Please enter a YouTube URL';
                    }
                    if (!v.contains('youtube.com') && !v.contains('youtu.be')) {
                      return 'Please enter a valid YouTube URL';
                    }
                    return null;
                  },
                ),
              ] else ...[
                Text(
                  'Pick an MP3 file from your device',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 16),
                OutlinedButton.icon(
                  onPressed: _state == _ProcessingState.idle ? _pickFile : null,
                  icon: const Icon(Icons.folder_open),
                  label: const Text('Choose file'),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                ),
              ],

              const SizedBox(height: 32),

              // Processing status
              if (_state != _ProcessingState.idle) ...[
                _buildProgressSection(context),
                const SizedBox(height: 24),
              ],

              if (_state == _ProcessingState.idle || _state == _ProcessingState.failed) ...[
                FilledButton.icon(
                  onPressed: _mode == _ImportMode.youtube ? _submitYoutube : null,
                  icon: const Icon(Icons.auto_awesome),
                  label: const Text('Create Karaoke'),
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                ),
              ],

              if (_state == _ProcessingState.failed) ...[
                const SizedBox(height: 12),
                Text(
                  _statusMessage,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                  textAlign: TextAlign.center,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildProgressSection(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceVariant,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          if (_state == _ProcessingState.done)
            Icon(Icons.check_circle, color: Theme.of(context).colorScheme.primary, size: 48)
          else if (_state == _ProcessingState.failed)
            Icon(Icons.error_outline, color: Theme.of(context).colorScheme.error, size: 48)
          else
            CircularProgressIndicator(value: _progressPercent > 0 ? _progressPercent / 100 : null),
          const SizedBox(height: 16),
          Text(
            _statusMessage,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          if (_progressPercent > 0 && _state == _ProcessingState.processing) ...[
            const SizedBox(height: 12),
            LinearProgressIndicator(value: _progressPercent / 100),
            const SizedBox(height: 4),
            Text('$_progressPercent%', style: Theme.of(context).textTheme.bodySmall),
          ],
        ],
      ),
    );
  }

  Future<void> _submitYoutube() async {
    if (!_formKey.currentState!.validate()) return;
    final url = _urlController.text.trim();
    await _startProcessing(youtubeUrl: url);
  }

  Future<void> _pickFile() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: AppConstants.allowedExtensions,
    );
    if (result != null && result.files.single.path != null) {
      final file = File(result.files.single.path!);
      await _startProcessing(audioFile: file, title: result.files.single.name);
    }
  }

  Future<void> _startProcessing({String? youtubeUrl, File? audioFile, String? title}) async {
    setState(() {
      _state = _ProcessingState.processing;
      _statusMessage = 'Uploading…';
      _progressPercent = 0;
    });

    final api = context.read<ApiService>();

    try {
      String jobId;
      if (youtubeUrl != null) {
        jobId = await api.submitYoutubeUrl(youtubeUrl);
      } else {
        jobId = await api.uploadAudioFile(audioFile!);
      }

      _currentJobId = jobId;
      setState(() => _statusMessage = 'Processing with AI (this may take a minute)…');
      _startPolling(jobId, title: title, youtubeUrl: youtubeUrl);
    } catch (e) {
      setState(() {
        _state = _ProcessingState.failed;
        _statusMessage = 'Upload failed: $e';
      });
    }
  }

  void _startPolling(String jobId, {String? title, String? youtubeUrl}) {
    final api = context.read<ApiService>();
    final deadline = DateTime.now().add(AppConstants.jobTimeout);

    _pollTimer = Timer.periodic(AppConstants.pollInterval, (timer) async {
      if (DateTime.now().isAfter(deadline)) {
        timer.cancel();
        setState(() {
          _state = _ProcessingState.failed;
          _statusMessage = 'Timed out. Please try again.';
        });
        return;
      }

      try {
        final status = await api.getJobStatus(jobId);
        setState(() => _progressPercent = status.progressPercent);

        if (status.isDone && status.stemUrls != null) {
          timer.cancel();
          await _downloadAndSave(
            status: status,
            title: title ?? 'Imported Song',
            youtubeUrl: youtubeUrl,
          );
        } else if (status.isFailed) {
          timer.cancel();
          setState(() {
            _state = _ProcessingState.failed;
            _statusMessage = status.errorMessage ?? 'Processing failed.';
          });
        } else {
          setState(() => _statusMessage = 'Separating vocals (${status.progressPercent}%)…');
        }
      } catch (e) {
        // Network blip — keep polling
      }
    });
  }

  Future<void> _downloadAndSave({
    required JobStatus status,
    required String title,
    String? youtubeUrl,
  }) async {
    final api = context.read<ApiService>();
    final appDir = await getApplicationDocumentsDirectory();
    final songId = const Uuid().v4();
    final songDir = Directory('${appDir.path}/songs/$songId');
    await songDir.create(recursive: true);

    setState(() => _statusMessage = 'Downloading stems…');

    final stemPaths = <String, String>{};
    for (final entry in status.stemUrls!.entries) {
      final savePath = '${songDir.path}/${entry.key}.mp3';
      await api.downloadStem(stemUrl: entry.value, savePath: savePath);
      stemPaths[entry.key] = savePath;
    }

    final song = Song(
      id: songId,
      title: title,
      youtubeUrl: youtubeUrl,
      instrumentalStemPath: stemPaths['no_vocals'],
      vocalsStemPath: stemPaths['vocals'],
      drumsStemPath: stemPaths['drums'],
      bassStemPath: stemPaths['bass'],
      createdAt: DateTime.now(),
      status: SongStatus.ready,
    );

    final box = Hive.box<Song>(AppConstants.songsBoxName);
    await box.put(songId, song);

    setState(() {
      _state = _ProcessingState.done;
      _statusMessage = 'Your karaoke track is ready!';
    });

    await Future.delayed(const Duration(seconds: 1));
    if (mounted) Navigator.pop(context);
  }
}

enum _ImportMode { youtube, file }
enum _ProcessingState { idle, processing, done, failed }
