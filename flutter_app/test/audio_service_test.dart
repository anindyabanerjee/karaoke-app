import 'package:flutter_test/flutter_test.dart';
import 'package:karaoke_maker/services/audio_service.dart';

void main() {
  group('AudioService', () {
    late AudioService audioService;

    setUp(() {
      audioService = AudioService();
    });

    tearDown(() {
      audioService.dispose();
    });

    test('initial state is paused', () {
      expect(audioService.isPlaying, false);
    });

    test('vocals disabled by default', () {
      expect(audioService.vocalsEnabled, false);
    });

    test('instrumental volume defaults to 1.0', () {
      expect(audioService.instrumentalVolume, 1.0);
    });

    test('vocal volume defaults to 0.0', () {
      expect(audioService.vocalVolume, 0.0);
    });

    test('toggleVocals enables then disables vocals', () {
      expect(audioService.vocalsEnabled, false);
      audioService.toggleVocals();
      expect(audioService.vocalsEnabled, true);
      audioService.toggleVocals();
      expect(audioService.vocalsEnabled, false);
    });

    test('setInstrumentalVolume clamps to 0-1', () {
      audioService.setInstrumentalVolume(1.5);
      expect(audioService.instrumentalVolume, 1.0);

      audioService.setInstrumentalVolume(-0.5);
      expect(audioService.instrumentalVolume, 0.0);

      audioService.setInstrumentalVolume(0.7);
      expect(audioService.instrumentalVolume, 0.7);
    });

    test('setVocalVolume clamps to 0-1', () {
      audioService.setVocalVolume(2.0);
      expect(audioService.vocalVolume, 1.0);

      audioService.setVocalVolume(-1.0);
      expect(audioService.vocalVolume, 0.0);
    });

    test('progress returns 0 when duration is zero', () {
      expect(audioService.progress, 0.0);
    });
  });
}
