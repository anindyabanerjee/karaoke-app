class AppConstants {
  AppConstants._();

  // Backend — change to your deployed URL in production
  static const String baseUrl = 'http://10.0.2.2:8000'; // Android emulator
  // static const String baseUrl = 'http://localhost:8000'; // iOS simulator
  // static const String baseUrl = 'https://your-server.com'; // Production

  // API endpoints
  static const String uploadEndpoint = '/upload';
  static const String youtubeEndpoint = '/youtube';
  static const String jobStatusEndpoint = '/job';
  static const String stemsEndpoint = '/stems';
  static const String lyricsEndpoint = '/lyrics';

  // Hive storage
  static const String songsBoxName = 'songs';

  // Audio
  static const int sampleRate = 44100;
  static const double defaultVocalVolume = 0.0;  // muted for karaoke
  static const double defaultInstrumentalVolume = 1.0;

  // File limits
  static const int maxFileSizeMb = 50;
  static const List<String> allowedExtensions = ['mp3', 'wav', 'm4a', 'aac'];

  // Job polling
  static const Duration pollInterval = Duration(seconds: 2);
  static const Duration jobTimeout = Duration(minutes: 10);
}
