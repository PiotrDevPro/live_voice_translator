import 'dart:io';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart' as pp;
import '../core/constants.dart';

/// Service for downloading the Whisper model file from HuggingFace
class ModelDownloadService {
  static ModelDownloadService? _instance;
  final Dio _dio = Dio();
  bool _cleanedUp = false;

  ModelDownloadService._();

  static ModelDownloadService getInstance() {
    _instance ??= ModelDownloadService._();
    return _instance!;
  }

  /// Remove any old/obsolete model files (e.g. after switching from base→tiny)
  /// to free up storage space on the device.
  Future<void> cleanupOldModel() async {
    if (_cleanedUp) return;
    _cleanedUp = true;

    final dir = await _modelDirectory;
    final oldFile = File('${dir.path}/${AppConstants.oldWhisperModelFilename}');
    if (await oldFile.exists()) {
      try {
        await oldFile.delete();
        debugPrint('ModelDownloadService: cleaned up old '
            '${AppConstants.oldWhisperModelFilename}');
      } catch (e) {
        debugPrint('ModelDownloadService: cleanup error: $e');
      }
    }
  }

  /// Directory where the Whisper model will be stored.
  /// Must match [WhisperController.getModelDir] which uses
  /// [getApplicationSupportDirectory] (non-Apple) / [getLibraryDirectory] (Apple).
  Future<Directory> get _modelDirectory async {
    final appDir = await pp.getApplicationSupportDirectory();
    if (!await appDir.exists()) {
      await appDir.create(recursive: true);
    }
    return appDir;
  }

  /// Full path to the model file
  Future<String> get modelFilePath async {
    final dir = await _modelDirectory;
    return '${dir.path}/${AppConstants.whisperModelFilename}';
  }

  /// Check if model file exists locally
  Future<bool> isModelDownloaded() async {
    final path = await modelFilePath;
    return File(path).existsSync();
  }

  /// Download model with progress callback (0.0 – 1.0)
  Future<void> downloadModel({
    required void Function(double progress) onProgress,
    void Function()? onComplete,
  }) async {
    final path = await modelFilePath;
    await _dio.download(
      AppConstants.whisperModelUrl,
      path,
      onReceiveProgress: (received, total) {
        if (total != -1) {
          onProgress(received / total);
        }
      },
    );
    onComplete?.call();
  }

  /// Get model file size in bytes
  Future<int?> getModelSize() async {
    try {
      final response = await _dio.head(AppConstants.whisperModelUrl);
      final length = response.headers.value('content-length');
      if (length != null) return int.tryParse(length);
    } catch (_) {}
    return null;
  }
}