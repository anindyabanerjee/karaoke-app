import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';
import 'package:audio_session/audio_session.dart';
import '../utils/constants.dart';

/// Manages dual-track karaoke playback:
/// - instrumental track (backing track, no vocals)
/// - optional vocals track (can be toggled on/off)
class AudioService extends ChangeNotifier {
  final AudioPlayer _instrumentalPlayer = AudioPlayer();
  final AudioPlayer _vocalsPlayer = AudioPlayer();

  bool _isPlaying = false;
  bool _vocalsEnabled = false;
  double _vocalVolume = AppConstants.defaultVocalVolume;
  double _instrumentalVolume = AppConstants.defaultInstrumentalVolume;
  Duration _position = Duration.zero;
  Duration _duration = Duration.zero;

  bool get isPlaying => _isPlaying;
  bool get vocalsEnabled => _vocalsEnabled;
  double get vocalVolume => _vocalVolume;
  double get instrumentalVolume => _instrumentalVolume;
  Duration get position => _position;
  Duration get duration => _duration;
  double get progress => _duration.inMilliseconds > 0
      ? _position.inMilliseconds / _duration.inMilliseconds
      : 0.0;

  AudioService() {
    _init();
  }

  Future<void> _init() async {
    final session = await AudioSession.instance;
    await session.configure(const AudioSessionConfiguration(
      avAudioSessionCategory: AVAudioSessionCategory.playAndRecord,
      avAudioSessionCategoryOptions:
          AVAudioSessionCategoryOptions.defaultToSpeaker |
              AVAudioSessionCategoryOptions.allowBluetooth,
      avAudioSessionMode: AVAudioSessionMode.defaultMode,
      androidAudioAttributes: AndroidAudioAttributes(
        contentType: AndroidAudioContentType.music,
        usage: AndroidAudioUsage.media,
      ),
      androidAudioFocusGainType: AndroidAudioFocusGainType.gain,
    ));

    _instrumentalPlayer.positionStream.listen((pos) {
      _position = pos;
      notifyListeners();
    });

    _instrumentalPlayer.durationStream.listen((dur) {
      if (dur != null) {
        _duration = dur;
        notifyListeners();
      }
    });

    _instrumentalPlayer.playerStateStream.listen((state) {
      _isPlaying = state.playing;
      notifyListeners();
    });
  }

  /// Load both tracks. Call this before play().
  Future<void> loadTracks({
    required String instrumentalPath,
    String? vocalsPath,
  }) async {
    await _instrumentalPlayer.setFilePath(instrumentalPath);
    await _instrumentalPlayer.setVolume(_instrumentalVolume);

    if (vocalsPath != null) {
      await _vocalsPlayer.setFilePath(vocalsPath);
      await _vocalsPlayer.setVolume(_vocalsEnabled ? _vocalVolume : 0.0);
    }
    notifyListeners();
  }

  Future<void> play() async {
    await Future.wait([
      _instrumentalPlayer.play(),
      if (_vocalsEnabled) _vocalsPlayer.play(),
    ]);
    _isPlaying = true;
    notifyListeners();
  }

  Future<void> pause() async {
    await Future.wait([
      _instrumentalPlayer.pause(),
      _vocalsPlayer.pause(),
    ]);
    _isPlaying = false;
    notifyListeners();
  }

  Future<void> seekTo(Duration position) async {
    await Future.wait([
      _instrumentalPlayer.seek(position),
      _vocalsPlayer.seek(position),
    ]);
  }

  void setInstrumentalVolume(double volume) {
    _instrumentalVolume = volume.clamp(0.0, 1.0);
    _instrumentalPlayer.setVolume(_instrumentalVolume);
    notifyListeners();
  }

  void setVocalVolume(double volume) {
    _vocalVolume = volume.clamp(0.0, 1.0);
    _vocalsPlayer.setVolume(_vocalVolume);
    notifyListeners();
  }

  void toggleVocals() {
    _vocalsEnabled = !_vocalsEnabled;
    _vocalsPlayer.setVolume(_vocalsEnabled ? _vocalVolume : 0.0);
    notifyListeners();
  }

  @override
  void dispose() {
    _instrumentalPlayer.dispose();
    _vocalsPlayer.dispose();
    super.dispose();
  }
}
