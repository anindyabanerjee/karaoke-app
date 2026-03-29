import 'dart:io';
import 'package:dio/dio.dart';
import '../models/song.dart';
import '../utils/constants.dart';

class ApiService {
  late final Dio _dio;

  ApiService() {
    _dio = Dio(BaseOptions(
      baseUrl: AppConstants.baseUrl,
      connectTimeout: const Duration(seconds: 30),
      receiveTimeout: const Duration(minutes: 5),
    ));

    _dio.interceptors.add(LogInterceptor(
      requestBody: false,
      responseBody: false,
    ));
  }

  /// Submit a YouTube URL for processing.
  /// Returns a job ID to poll for status.
  Future<String> submitYoutubeUrl(String url) async {
    final response = await _dio.post(AppConstants.youtubeEndpoint, data: {
      'url': url,
    });
    return response.data['job_id'] as String;
  }

  /// Upload a local MP3/audio file for processing.
  /// Returns a job ID to poll for status.
  Future<String> uploadAudioFile(File file) async {
    final fileSizeMb = file.lengthSync() / (1024 * 1024);
    if (fileSizeMb > AppConstants.maxFileSizeMb) {
      throw Exception(
          'File too large (${fileSizeMb.toStringAsFixed(1)} MB). Max is ${AppConstants.maxFileSizeMb} MB.');
    }

    final formData = FormData.fromMap({
      'file': await MultipartFile.fromFile(
        file.path,
        filename: file.path.split('/').last,
      ),
    });

    final response = await _dio.post(
      AppConstants.uploadEndpoint,
      data: formData,
      onSendProgress: (sent, total) {
        // Progress is tracked via onSendProgress callback in the screen
      },
    );
    return response.data['job_id'] as String;
  }

  /// Poll the backend for job status.
  Future<JobStatus> getJobStatus(String jobId) async {
    final response =
        await _dio.get('${AppConstants.jobStatusEndpoint}/$jobId');
    return JobStatus.fromJson(response.data as Map<String, dynamic>);
  }

  /// Download a stem file to local storage.
  /// [stemUrl] is the relative URL returned by the backend.
  /// [savePath] is the full local path to save to.
  Future<void> downloadStem({
    required String stemUrl,
    required String savePath,
    ProgressCallback? onReceiveProgress,
  }) async {
    final fullUrl = stemUrl.startsWith('http')
        ? stemUrl
        : '${AppConstants.baseUrl}$stemUrl';

    await _dio.download(
      fullUrl,
      savePath,
      onReceiveProgress: onReceiveProgress,
    );
  }

  /// Fetch synced LRC lyrics for a song.
  Future<String?> fetchLyrics({
    required String title,
    String? artist,
    int? durationSeconds,
  }) async {
    try {
      final response = await _dio.get(AppConstants.lyricsEndpoint, queryParameters: {
        'title': title,
        if (artist != null) 'artist': artist,
        if (durationSeconds != null) 'duration': durationSeconds,
      });
      return response.data['lrc'] as String?;
    } catch (_) {
      return null; // Lyrics are optional
    }
  }
}
