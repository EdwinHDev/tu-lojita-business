import 'dart:io';
import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:tu_lojita_business/core/utils/durable_image_staging.dart';

void main() {
  late Directory testSandbox;
  late Directory appSupportDir;
  late Directory externalCacheDir;

  setUp(() async {
    testSandbox = await Directory.systemTemp.createTemp('durable_staging_test_');
    appSupportDir = Directory('${testSandbox.path}${Platform.pathSeparator}support');
    externalCacheDir = Directory('${testSandbox.path}${Platform.pathSeparator}cache');
    await appSupportDir.create(recursive: true);
    await externalCacheDir.create(recursive: true);
  });

  tearDown(() async {
    if (await testSandbox.exists()) {
      await testSandbox.delete(recursive: true);
    }
  });

  test('writeBytes saves image inside appSupport/staged_uploads', () async {
    final staging = DurableImageStaging(
      baseDirectoryProvider: () async => appSupportDir,
    );

    final payload = Uint8List.fromList([137, 80, 78, 71, 1, 2, 3]);
    final stagedFile = await staging.writeBytes(
      payload,
      prefix: 'logo_crop',
      extension: 'png',
    );

    expect(await stagedFile.exists(), isTrue);
    expect(stagedFile.path, contains('staged_uploads'));
    expect(stagedFile.path, endsWith('.png'));
    expect(await stagedFile.readAsBytes(), equals(payload));
  });

  test('persistPickedFile copies cached file into durable directory and survives cache deletion', () async {
    final staging = DurableImageStaging(
      baseDirectoryProvider: () async => appSupportDir,
    );

    final cachedReceipt = File('${externalCacheDir.path}${Platform.pathSeparator}receipt_pick.jpg');
    final bytes = Uint8List.fromList([10, 20, 30, 40]);
    await cachedReceipt.writeAsBytes(bytes, flush: true);

    final durableReceipt = await staging.persistPickedFile(
      cachedReceipt,
      prefix: 'onboarding_receipt',
    );

    // Simulate Android purging the temporary image_picker cache directory.
    await cachedReceipt.delete();

    expect(await cachedReceipt.exists(), isFalse);
    expect(await durableReceipt.exists(), isTrue);
    expect(durableReceipt.path, contains('staged_uploads'));
    expect(await durableReceipt.readAsBytes(), equals(bytes));

    // Re-persisting an already staged file should reuse it rather than duplicating.
    final sameFile = await staging.persistPickedFile(
      durableReceipt,
      prefix: 'onboarding_receipt',
    );
    expect(sameFile.path, equals(durableReceipt.path));
  });

  test('safeDelete removes managed staged files without touching external files', () async {
    final staging = DurableImageStaging(
      baseDirectoryProvider: () async => appSupportDir,
    );

    final stagedFile = await staging.writeBytes(
      Uint8List.fromList([1, 2, 3]),
      prefix: 'logo_crop',
    );
    final externalFile = File('${externalCacheDir.path}${Platform.pathSeparator}user_photo.jpg');
    await externalFile.writeAsBytes([4, 5, 6], flush: true);

    await staging.safeDelete(stagedFile);
    await staging.safeDelete(externalFile);

    expect(await stagedFile.exists(), isFalse);
    expect(await externalFile.exists(), isTrue);
  });

  test('sweepStaleFiles deletes staged files older than 24 hours when staging new files', () async {
    var currentNow = DateTime(2026, 11, 14, 10, 0, 0);
    final staging = DurableImageStaging(
      baseDirectoryProvider: () async => appSupportDir,
      nowProvider: () => currentNow,
    );

    final staleFile = await staging.writeBytes(
      Uint8List.fromList([7, 8, 9]),
      prefix: 'old_logo',
    );
    await staleFile.setLastModified(currentNow.subtract(const Duration(hours: 25)));

    currentNow = currentNow.add(const Duration(minutes: 1));
    final freshFile = await staging.writeBytes(
      Uint8List.fromList([1, 1, 1]),
      prefix: 'new_logo',
    );

    expect(await staleFile.exists(), isFalse);
    expect(await freshFile.exists(), isTrue);
  });
}
