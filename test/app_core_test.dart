import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:agrilens_flutter/config/app_config.dart';
import 'package:agrilens_flutter/services/api_client.dart';
import 'package:agrilens_flutter/state/app_state.dart';
import 'package:agrilens_flutter/theme/app_theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('AppConfig utilities', () {
    test('provides 5 Telkom University & Podomoro COD spots', () {
      expect(AppConfig.gateOptions.length, 5);
      expect(AppConfig.getGateMeta('gate_1').label, 'Gate 1 Telkom University');
      expect(AppConfig.getGateMeta('indomaret_podomoro').label, 'Indomaret Fresh Podomoro Park');
      expect(AppConfig.getGateMeta('unknown_gate').label, 'unknown_gate');
    });

    test('parses YouTube video IDs across watch, youtu.be, shorts, and embed formats', () {
      expect(AppConfig.getYouTubeVideoId('https://youtu.be/dQw4w9WgXcQ?si=abc'), 'dQw4w9WgXcQ');
      expect(AppConfig.getYouTubeVideoId('https://youtu.be/dQw4w9WgXcQ/'), 'dQw4w9WgXcQ');
      expect(AppConfig.getYouTubeVideoId('https://www.youtube.com/watch?v=abc123XYZ'), 'abc123XYZ');
      expect(AppConfig.getYouTubeVideoId('https://www.youtube.com/shorts/short99'), 'short99');
      expect(AppConfig.getYouTubeVideoId('https://www.youtube.com/embed/embed77'), 'embed77');
      expect(AppConfig.getYouTubeVideoId(''), isNull);
      expect(AppConfig.getYouTubeThumbnail('https://youtu.be/abc123'), 'https://img.youtube.com/vi/abc123/hqdefault.jpg');
    });

    test('formats Rupiah, dates, and resolves asset URLs', () {
      expect(AppConfig.formatRupiah(15000), 'Rp15.000');
      expect(AppConfig.formatRupiah(null), 'Rp0');
      expect(AppConfig.formatDate('2026-05-30'), '30 Mei 2026');
      expect(AppConfig.formatDate(null), '-');
      expect(AppConfig.resolveAssetUrl('/uploads/test.png'), '${AppConfig.apiBaseUrl}/uploads/test.png');
      expect(AppConfig.resolveAssetUrl('uploads/test.png'), '${AppConfig.apiBaseUrl}/uploads/test.png');
      expect(AppConfig.resolveAssetUrl('https://cdn.example.com/a.png'), 'https://cdn.example.com/a.png');
      expect(AppConfig.getOrderStatusMeta('ready_at_gate').tone, AgriTone.green);
      expect(AppConfig.getOrderStatusMeta('cancelled').step, 0);
    });
  });

  group('ApiClient behavior', () {
    test('extracts validation error and triggers onUnauthorized on 401 except login/register', () async {
      var unauthorizedCalls = 0;
      final client = MockClient((req) async {
        if (req.url.path == '/api/login') {
          return http.Response(jsonEncode({'message': 'Email atau password salah'}), 401);
        }
        if (req.url.path == '/api/orders') {
          return http.Response(
            jsonEncode({
              'errors': {
                'buyer_phone': ['Nomor HP wajib valid.'],
              },
            }),
            422,
          );
        }
        if (req.url.path == '/api/me') {
          return http.Response(jsonEncode({'message': 'Unauthenticated'}), 401);
        }
        return http.Response(jsonEncode({'ok': true}), 200);
      });

      final api = ApiClient(client: client)..onUnauthorized = () => unauthorizedCalls++;
      api.setToken('tok-123');

      await expectLater(
        () => api.postJson('/api/login', {'email': 'a@b.com', 'password': 'wrong'}),
        throwsA(isA<ApiException>().having((e) => e.message, 'message', 'Email atau password salah')),
      );
      expect(unauthorizedCalls, 0);

      await expectLater(
        () => api.postJson('/api/orders', {}),
        throwsA(isA<ApiException>().having((e) => e.message, 'message', 'Nomor HP wajib valid.')),
      );

      await expectLater(() => api.get('/api/me'), throwsA(isA<ApiException>()));
      expect(unauthorizedCalls, 1);
    });

    test('converts TimeoutException and SocketException into friendly ApiException', () async {
      final timeoutApi = ApiClient(client: MockClient((_) => throw TimeoutException('timeout')));
      await expectLater(
        () => timeoutApi.get('/api/modules'),
        throwsA(isA<ApiException>().having((e) => e.message, 'message', contains('timeout'))),
      );

      final socketApi = ApiClient(client: MockClient((_) => throw const SocketException('offline')));
      await expectLater(
        () => socketApi.get('/api/modules'),
        throwsA(isA<ApiException>().having((e) => e.message, 'message', contains('Tidak dapat terhubung'))),
      );
    });
  });

  group('AppState auth and cart state', () {
    test('persists session, refreshes user, clamps cart quantities, and bumps dataVersion', () async {
      final client = MockClient((req) async {
        if (req.url.path == '/api/me') {
          return http.Response(
            jsonEncode({
              'user': {'id': 10, 'nama': 'Rafy Buyer', 'role': 'buyer', 'phone': '08123456789'},
            }),
            200,
          );
        }
        if (req.url.path == '/api/logout') {
          return http.Response(jsonEncode({'success': true}), 200);
        }
        return http.Response('{}', 200);
      });

      final state = AppState(apiClient: ApiClient(client: client));
      await state.init();

      final v0 = state.dataVersion;
      state.notifyDataChanged();
      expect(state.dataVersion, v0 + 1);

      final product = {'id': 7, 'name': 'Selada Segar', 'price': 20000, 'stock': 3, 'unit': 'pack'};
      expect(await state.addToCart(product, qty: 2), isTrue);
      expect(state.cartCount, 2);

      // Exceeding stock clamps to max stock (3)
      await state.addToCart(product, qty: 5);
      expect(state.cartCount, 3);
      await state.updateCartQty(7, 10);
      expect(state.cartCount, 3);

      // Zero qty removes item
      await state.updateCartQty(7, 0);
      expect(state.cartCount, 0);

      await state.loginAuth('token-abc', {'id': 10, 'nama': 'Old Name', 'role': 'buyer'});
      expect(state.isLoggedIn, isTrue);
      expect(state.isBuyer, isTrue);

      await state.refreshMe();
      expect(state.user?['nama'], 'Rafy Buyer');

      await state.logoutAuth();
      expect(state.isLoggedIn, isFalse);
      expect(state.token, isEmpty);
    });
  });
}
