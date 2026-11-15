import 'dart:io';
import 'dart:typed_data';
import 'package:path_provider/path_provider.dart';

/// Persists locally cropped or picked upload images in an app-owned support
/// directory (`files/staged_uploads/`) so Android cache sweeps do not evict
/// files while the user switches apps mid-workflow.
class DurableImageStaging {
  static const String _stagingFolderName = 'staged_uploads';
  static const Duration defaultMaxAge = Duration(hours: 24);

  final Future<Directory> Function() _baseDirectoryProvider;
  final DateTime Function() _nowProvider;

  DurableImageStaging({
    Future<Directory> Function()? baseDirectoryProvider,
    DateTime Function()? nowProvider,
  })  : _baseDirectoryProvider = baseDirectoryProvider ?? getApplicationSupportDirectory,
        _nowProvider = nowProvider ?? DateTime.now;

  static final DurableImageStaging instance = DurableImageStaging();

  Future<Directory> _ensureStagingDirectory() async {
    final baseDir = await _baseDirectoryProvider();
    final stagingDir = Directory('${baseDir.path}${Platform.pathSeparator}$_stagingFolderName');
    if (!await stagingDir.exists()) {
      await stagingDir.create(recursive: true);
    }
    return stagingDir;
  }

  /// Writes in-memory [bytes] to a durable staged file under [prefix].
  Future<File> writeBytes(
    Uint8List bytes, {
    required String prefix,
    String extension = 'png',
  }) async {
    final stagingDir = await _ensureStagingDirectory();
    await sweepStaleFiles(stagingDirectory: stagingDir);

    final normalizedExt = _normalizeExtension(extension, fallback: 'png');
    final targetPath = _buildTargetPath(stagingDir.path, prefix, normalizedExt);
    final file = File(targetPath);
    await file.writeAsBytes(bytes, flush: true);
    return file;
  }

  /// Copies [sourceFile] into durable staged storage if it is not already staged.
  Future<File> persistPickedFile(
    File sourceFile, {
    required String prefix,
  }) async {
    if (!await sourceFile.exists()) {
      throw const FileSystemException('Selected image file no longer exists');
    }

    final stagingDir = await _ensureStagingDirectory();
    if (_isInsideDirectory(sourceFile.path, stagingDir.path)) {
      return sourceFile;
    }

    await sweepStaleFiles(stagingDirectory: stagingDir);

    final ext = _extractExtension(sourceFile.path);
    final targetPath = _buildTargetPath(stagingDir.path, prefix, ext);
    return sourceFile.copy(targetPath);
  }

  /// Safely deletes [file] only when it resides inside the managed staging folder.
  Future<void> safeDelete(File? file) async {
    if (file == null) return;
    try {
      final stagingDir = await _ensureStagingDirectory();
      if (!_isInsideDirectory(file.path, stagingDir.path)) return;
      if (await file.exists()) {
        await file.delete();
      }
    } catch (_) {
      // Best-effort cleanup; ignore already-removed or transient I/O errors.
    }
  }

  /// Removes abandoned files older than [maxAge] from the staging folder.
  Future<void> sweepStaleFiles({
    Duration maxAge = defaultMaxAge,
    Directory? stagingDirectory,
  }) async {
    try {
      final dir = stagingDirectory ?? await _ensureStagingDirectory();
      if (!await dir.exists()) return;
      final cutoff = _nowProvider().subtract(maxAge);

      await for (final entity in dir.list(followLinks: false)) {
        if (entity is! File) continue;
        try {
          final stat = await entity.stat();
          if (stat.modified.isBefore(cutoff)) {
            await entity.delete();
          }
        } catch (_) {
          // Ignore individual file sweep failures.
        }
      }
    } catch (_) {
      // Best-effort cleanup.
    }
  }

  String _buildTargetPath(String dirPath, String prefix, String extension) {
    final safePrefix = prefix.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
    final timestamp = _nowProvider().microsecondsSinceEpoch;
    return '$dirPath${Platform.pathSeparator}${safePrefix}_$timestamp.$extension';
  }

  String _extractExtension(String filePath) {
    final fileName = filePath.split('/').last.split('\\').last;
    final dotIndex = fileName.lastIndexOf('.');
    if (dotIndex <= 0 || dotIndex == fileName.length - 1) {
      return 'jpg';
    }
    return _normalizeExtension(fileName.substring(dotIndex + 1), fallback: 'jpg');
  }

  String _normalizeExtension(String ext, {required String fallback}) {
    final clean = ext.trim().toLowerCase().replaceAll('.', '');
    if (clean.isEmpty || !RegExp(r'^[a-z0-9]{1,8}$').hasMatch(clean)) {
      return fallback;
    }
    return clean;
  }

  bool _isInsideDirectory(String filePath, String directoryPath) {
    final normalizedFile = File(filePath).absolute.path;
    final normalizedDir = Directory(directoryPath).absolute.path;
    final prefix = normalizedDir.endsWith(Platform.pathSeparator)
        ? normalizedDir
        : '$normalizedDir${Platform.pathSeparator}';
    return normalizedFile.startsWith(prefix);
  }
}
