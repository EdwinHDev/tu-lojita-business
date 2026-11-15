import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tu_lojita_business/features/company_onboarding/data/datasources/image_remote_data_source.dart';

class _RecordingAdapter implements HttpClientAdapter {
  int requestCount = 0;

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requestCount++;
    if (requestStream != null) {
      await requestStream.drain<void>();
    }
    return ResponseBody.fromString(
      jsonEncode({
        'data': {'url': 'https://img.test/uploaded.png'},
      }),
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }
}

void main() {
  late Directory testSandbox;

  setUp(() async {
    testSandbox = await Directory.systemTemp.createTemp('image_ds_test_');
    dotenv.loadFromString(
      envString: 'API_BASE_URL_IMAGES=https://img.test\nAPI_KEY_IMAGES=test-key\n',
    );
  });

  tearDown(() async {
    if (await testSandbox.exists()) {
      await testSandbox.delete(recursive: true);
    }
  });

  test('uploadImage throws friendly exception and avoids PathNotFoundException when file is missing', () async {
    final adapter = _RecordingAdapter();
    final dio = Dio()..httpClientAdapter = adapter;
    final dataSource = ImageRemoteDataSourceImpl(dio);

    final missingFile = File('${testSandbox.path}${Platform.pathSeparator}logo_crop_gone.png');
    expect(await missingFile.exists(), isFalse);

    Object? capturedError;
    try {
      await dataSource.uploadImage(missingFile);
    } catch (e) {
      capturedError = e;
    }

    expect(capturedError, isA<Exception>());
    expect(capturedError, isNot(isA<PathNotFoundException>()));
    expect(
      capturedError.toString(),
      contains('La imagen seleccionada ya no está disponible en el dispositivo'),
    );
    expect(adapter.requestCount, equals(0));
  });

  test('uploadImage uploads existing file and returns server URL', () async {
    final adapter = _RecordingAdapter();
    final dio = Dio()..httpClientAdapter = adapter;
    final dataSource = ImageRemoteDataSourceImpl(dio);

    final validFile = File('${testSandbox.path}${Platform.pathSeparator}logo_crop_valid.png');
    await validFile.writeAsBytes([137, 80, 78, 71, 13, 10, 26, 10], flush: true);

    final url = await dataSource.uploadImage(validFile);

    expect(url, equals('https://img.test/uploaded.png'));
    expect(adapter.requestCount, equals(1));
  });
}
