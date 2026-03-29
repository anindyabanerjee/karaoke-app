import 'package:hive/hive.dart';

part 'song.g.dart';

@HiveType(typeId: 0)
class Song extends HiveObject {
  @HiveField(0)
  final String id;

  @HiveField(1)
  final String title;

  @HiveField(2)
  final String? artist;

  @HiveField(3)
  final String? thumbnailUrl;

  @HiveField(4)
  final String? localAudioPath;   // original MP3 on device

  @HiveField(5)
  final String? youtubeUrl;

  @HiveField(6)
  final String? vocalsStemPath;   // path to vocals stem

  @HiveField(7)
  final String? instrumentalStemPath; // karaoke track (no vocals)

  @HiveField(8)
  final String? drumsStemPath;

  @HiveField(9)
  final String? bassStemPath;

  @HiveField(10)
  final int durationSeconds;

  @HiveField(11)
  final DateTime createdAt;

  @HiveField(12)
  final SongStatus status;

  Song({
    required this.id,
    required this.title,
    this.artist,
    this.thumbnailUrl,
    this.localAudioPath,
    this.youtubeUrl,
    this.vocalsStemPath,
    this.instrumentalStemPath,
    this.drumsStemPath,
    this.bassStemPath,
    this.durationSeconds = 0,
    required this.createdAt,
    this.status = SongStatus.pending,
  });

  Song copyWith({
    String? title,
    String? artist,
    String? thumbnailUrl,
    String? localAudioPath,
    String? youtubeUrl,
    String? vocalsStemPath,
    String? instrumentalStemPath,
    String? drumsStemPath,
    String? bassStemPath,
    int? durationSeconds,
    SongStatus? status,
  }) {
    return Song(
      id: id,
      title: title ?? this.title,
      artist: artist ?? this.artist,
      thumbnailUrl: thumbnailUrl ?? this.thumbnailUrl,
      localAudioPath: localAudioPath ?? this.localAudioPath,
      youtubeUrl: youtubeUrl ?? this.youtubeUrl,
      vocalsStemPath: vocalsStemPath ?? this.vocalsStemPath,
      instrumentalStemPath: instrumentalStemPath ?? this.instrumentalStemPath,
      drumsStemPath: drumsStemPath ?? this.drumsStemPath,
      bassStemPath: bassStemPath ?? this.bassStemPath,
      durationSeconds: durationSeconds ?? this.durationSeconds,
      createdAt: createdAt,
      status: status ?? this.status,
    );
  }

  bool get isReady => status == SongStatus.ready;
  bool get isProcessing => status == SongStatus.processing;
  bool get hasFailed => status == SongStatus.failed;
}

@HiveType(typeId: 1)
enum SongStatus {
  @HiveField(0)
  pending,

  @HiveField(1)
  processing,

  @HiveField(2)
  ready,

  @HiveField(3)
  failed,
}

/// Lightweight model for a processing job response from backend
class JobStatus {
  final String jobId;
  final String status; // 'queued' | 'processing' | 'done' | 'failed'
  final int progressPercent;
  final String? errorMessage;
  final Map<String, String>? stemUrls; // stem name -> download URL

  const JobStatus({
    required this.jobId,
    required this.status,
    required this.progressPercent,
    this.errorMessage,
    this.stemUrls,
  });

  factory JobStatus.fromJson(Map<String, dynamic> json) {
    return JobStatus(
      jobId: json['job_id'] as String,
      status: json['status'] as String,
      progressPercent: (json['progress'] as num?)?.toInt() ?? 0,
      errorMessage: json['error'] as String?,
      stemUrls: json['stem_urls'] != null
          ? Map<String, String>.from(json['stem_urls'] as Map)
          : null,
    );
  }

  bool get isDone => status == 'done';
  bool get isFailed => status == 'failed';
  bool get isRunning => status == 'processing' || status == 'queued';
}
