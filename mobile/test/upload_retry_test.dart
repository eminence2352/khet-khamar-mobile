import 'dart:convert';
import 'dart:collection';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:khet_khamar/core/network/http_client.dart';
import 'package:khet_khamar/core/config/api_config.dart';

class _StorageReadHook extends MapView<String, String> {
  final void Function() onRefreshRead;
  _StorageReadHook(this.onRefreshRead)
    : super({'refresh_token': 'fixture-refresh'});

  @override
  String? operator [](Object? key) {
    final value = super[key];
    if (key == 'refresh_token') onRefreshRead();
    return value;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test(
    'changing servers during storage read never sends the old refresh token',
    () async {
      final previousUrl = ApiConfig.localServerUrl;
      ApiConfig.localServerUrl = 'http://old-server.invalid/api';
      addTearDown(() => ApiConfig.localServerUrl = previousUrl);
      final requests = <Uri>[];
      final client = ApiClient(
        httpClient: MockClient((request) async {
          requests.add(request.url);
          return http.Response('{"error":"expired"}', 401);
        }),
      );
      addTearDown(client.close);
      client.setAccessToken('fixture-old');
      FlutterSecureStorage.setMockInitialValues(
        _StorageReadHook(() {
          client.setAccessToken(null);
          ApiConfig.localServerUrl = 'http://new-server.invalid/api';
        }),
      );
      await expectLater(client.get('/users/me'), throwsA(isA<ApiException>()));
      expect(requests, [Uri.parse('http://old-server.invalid/api/users/me')]);
    },
  );
  test(
    'expired multipart upload refreshes token and resends complete file',
    () async {
      FlutterSecureStorage.setMockInitialValues({
        'refresh_token': 'fixture-refresh',
      });
      final directory = await Directory.systemTemp.createTemp(
        'khet-upload-test-',
      );
      addTearDown(() => directory.delete(recursive: true));
      final file = File('${directory.path}/photo.png');
      final bytes = [137, 80, 78, 71, 13, 10, 26, 10, 1, 2, 3, 4];
      await file.writeAsBytes(bytes);
      var uploads = 0, refreshes = 0;
      final client = ApiClient(
        baseUrl: 'http://test.invalid/api',
        httpClient: MockClient((request) async {
          if (request.url.path == '/api/auth/refresh') {
            refreshes++;
            expect(jsonDecode(request.body)['refreshToken'], 'fixture-refresh');
            return http.Response('{"accessToken":"fixture-new"}', 200);
          }
          uploads++;
          expect(
            request.headers['content-type'],
            startsWith('multipart/form-data;'),
          );
          expect(request.bodyBytes, containsAllInOrder(bytes));
          expect(
            request.headers['authorization'],
            uploads == 1 ? 'Bearer fixture-old' : 'Bearer fixture-new',
          );
          return uploads == 1
              ? http.Response('{"error":"expired"}', 401)
              : http.Response('{"url":"/uploads/test.png"}', 201);
        }),
      );
      addTearDown(client.close);
      client.setAccessToken('fixture-old');
      final result = await client.postMultipart(
        '/uploads',
        'image',
        file.path,
        contentType: 'image/png',
      );
      expect(result['url'], '/uploads/test.png');
      expect(uploads, 2);
      expect(refreshes, 1);
    },
  );
  test(
    'requests completing after account switch do not return old session data',
    () async {
      late ApiClient client;
      client = ApiClient(
        httpClient: MockClient((request) async {
          client.setAccessToken('another-session');
          return http.Response('{}', 200);
        }),
      );
      addTearDown(client.close);
      client.setAccessToken('old-session');
      await expectLater(client.get('/users/me'), throwsA(isA<ApiException>()));
    },
  );
}
