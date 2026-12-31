import 'dart:convert';

import 'package:agrilens_flutter/main.dart';
import 'package:agrilens_flutter/screens/admin/admin_content_screen.dart';
import 'package:agrilens_flutter/screens/admin/admin_dashboard_screen.dart';
import 'package:agrilens_flutter/screens/admin/admin_users_screen.dart';
import 'package:agrilens_flutter/screens/buyer/buyer_orders_screen.dart';
import 'package:agrilens_flutter/screens/cart_checkout_screen.dart';
import 'package:agrilens_flutter/screens/knowledge_hub_screen.dart';
import 'package:agrilens_flutter/screens/lens_ai_screen.dart';
import 'package:agrilens_flutter/screens/seller/greenhouse_workspace_screen.dart';
import 'package:agrilens_flutter/screens/seller/seller_dashboard_screen.dart';
import 'package:agrilens_flutter/screens/seller/seller_orders_screen.dart';
import 'package:agrilens_flutter/screens/seller/seller_products_screen.dart';
import 'package:agrilens_flutter/screens/seller/seller_profile_screen.dart';
import 'package:agrilens_flutter/screens/seller/seller_verification_screen.dart';
import 'package:agrilens_flutter/screens/shared/account_profile_screen.dart';
import 'package:agrilens_flutter/services/api_client.dart';
import 'package:agrilens_flutter/state/app_state.dart';
import 'package:agrilens_flutter/theme/app_theme.dart';
import 'package:agrilens_flutter/widgets/agri_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeBackend {
  final List<String> requests = [];
  bool orderCancelled = false;
  String sellerOrderStatus = 'pending';
  bool recommendationResolved = false;
  String sellerVerificationStatus = 'approved';

  http.Client createClient() {
    return MockClient((req) async {
      final path = req.url.path;
      requests.add('${req.method} $path');

      if (path == '/api/me') {
        return _json({
          'user': _buyerUser(),
        });
      }

      if (path == '/api/login') {
        final body = jsonDecode(req.body) as Map<String, dynamic>;
        final email = body['email']?.toString() ?? '';
        if (email.contains('admin') || email == 'mraafi122@gmail.com') {
          return _json({'token': 'tok-admin', 'user': _adminUser()});
        }
        if (email.contains('seller')) {
          return _json({'token': 'tok-seller', 'user': _sellerUser()});
        }
        return _json({'token': 'tok-buyer', 'user': _buyerUser()});
      }

      if (path == '/api/logout') {
        return _json({'success': true});
      }

      if (path == '/api/marketplace/products') {
        return _json({
          'success': true,
          'products': [
            {
              'id': 1,
              'seller_id': 1,
              'greenhouse_plant_id': 10,
              'name': 'Bibit Cabai Rawit F1 Ori 212 Super Pedas',
              'category': 'Media Tanam & Pupuk',
              'description': 'Bibit sehat terawat dari greenhouse Telkom University.',
              'price': 15000,
              'stock': 12,
              'unit': 'polybag',
              'image': '',
              'is_active': true,
              'seller': {
                'id': 1,
                'store_name': 'Kebun Hijau Nusantara',
                'supported_gates': ['gate_1', 'gate_2', 'indomaret_podomoro'],
              },
              'greenhouse_plant': {'id': 10, 'name': 'Cabai Rawit Merah'},
            },
            {
              'id': 2,
              'seller_id': 1,
              'name': 'Selada Romaine Hidroponik Segar',
              'category': 'Sayuran Segar',
              'description': 'Renyah dan segar langsung panen pagi.',
              'price': 22000,
              'stock': 8,
              'unit': 'pack',
              'image': '',
              'is_active': true,
              'seller': {
                'id': 1,
                'store_name': 'Kebun Hijau Nusantara',
                'supported_gates': ['gate_1', 'gate_2'],
              },
            },
          ],
        });
      }

      if (path == '/api/marketplace/sellers') {
        return _json({
          'success': true,
          'sellers': [
            {
              'id': 1,
              'store_name': 'Kebun Hijau Nusantara',
              'bio': 'Menyediakan bibit & sayuran hidroponik sehat.',
              'address': 'Kompleks Greenhouse AgriLens Blok A',
              'logo': '',
              'supported_gates': ['gate_1', 'gate_2', 'indomaret_podomoro'],
            },
          ],
        });
      }

      if (path == '/api/orders' && req.method == 'POST') {
        return _json({
          'success': true,
          'order': _sampleOrders().first,
        });
      }

      if (path == '/api/orders' && req.method == 'GET') {
        return _json({'orders': _sampleOrders()});
      }

      if (path == '/api/orders/101/cancel' && req.method == 'PATCH') {
        orderCancelled = true;
        return _json({'order': _sampleOrders().first});
      }

      if (path == '/api/modules') {
        return _json([
          {
            'id': 1,
            'title': 'Panduan Budidaya Cabai Rawit Greenhouse',
            'category': 'Panduan Menanam',
            'short_desc': 'Langkah praktis menanam cabai rawit dari semai hingga panen.',
            'long_desc': 'Cabai rawit sangat cocok dibudidayakan di polybag maupun greenhouse.',
            'benefits': 'Vitamin C tinggi dan bernilai jual baik.',
            'planting_steps': '1. Semai benih\n2. Pindah tanam\n3. Panen.',
            'care_tips': 'Siram pagi dan sore secukupnya.',
            'image': '',
          },
          {
            'id': 2,
            'title': 'Cara Membuat Pupuk Organik Cair',
            'category': 'Panduan Membuat Pupuk',
            'short_desc': 'Tutorial video pembuatan POC dari limbah dapur.',
            'long_desc': 'Pupuk organik cair memperkaya nutrisi media tanam.',
            'image': 'https://youtu.be/dQw4w9WgXcQ',
          },
        ]);
      }

      if (path == '/api/modules/1') {
        return _json({
          'id': 1,
          'title': 'Panduan Budidaya Cabai Rawit Greenhouse',
          'category': 'Panduan Menanam',
          'short_desc': 'Langkah praktis menanam cabai rawit dari semai hingga panen.',
          'long_desc': 'Cabai rawit sangat cocok dibudidayakan di polybag maupun greenhouse.',
          'benefits': 'Vitamin C tinggi dan bernilai jual baik.',
          'planting_steps': '1. Semai benih\n2. Pindah tanam\n3. Panen.',
          'care_tips': 'Siram pagi dan sore secukupnya.',
          'image': '',
        });
      }

      if (path == '/api/news') {
        return _json([
          {
            'id': 1,
            'title': 'Teknologi AI dan Sensor IoT Tingkatkan Panen Greenhouse',
            'category': 'Teknologi',
            'post_date': '2026-05-30',
            'long_desc': 'Integrasi kamera AI dan sensor suhu menjaga kualitas tanaman secara konsisten.',
            'image': '',
          },
        ]);
      }

      if (path == '/api/news/1') {
        return _json({
          'id': 1,
          'title': 'Teknologi AI dan Sensor IoT Tingkatkan Panen Greenhouse',
          'category': 'Teknologi',
          'post_date': '2026-05-30',
          'long_desc': 'Integrasi kamera AI dan sensor suhu menjaga kualitas tanaman secara konsisten.',
          'image': '',
        });
      }

      if (path == '/api/discussions' && req.method == 'GET') {
        return _json([
          {
            'id': 1,
            'content': 'Bagaimana cara mengatasi daun cabai yang keriting?',
            'answer': 'Semprot ekstrak bawang putih atau minyak nimba secara berkala.',
            'created_at': '2026-12-20T06:00:00Z',
            'user': {'id': 3, 'nama': 'Rafy'},
          },
        ]);
      }

      if (path == '/api/discussions' && req.method == 'POST') {
        return _json({'id': 2, 'content': 'Kapan waktu pemupukan terbaik?'});
      }

      if (path.startsWith('/api/discussions/') && req.method == 'PUT') {
        return _json({'id': 1, 'answer': 'Sudah dijawab admin'});
      }

      if (path == '/api/ai/recommend-soil-plants' && req.method == 'POST') {
        return _json({
          'result': {
            'soil_summary': 'Tanah lempung dengan pH 6.5 sangat ideal untuk sayuran daun dan buah.',
            'recommended_plants': [
              {
                'name': 'Selada Romaine',
                'suitability': 'Sangat Cocok (pH Optimal)',
                'reason': 'Menyukai media gembur dan lembap stabil.',
                'media_tips': 'Campur kompos matang 30%.',
              },
            ],
            'soil_improvement_tips': ['Pertahankan drainase lancar dan cek pH berkala.'],
          },
        });
      }

      if (path == '/api/ai/diagnoses') {
        return _json({
          'diagnoses': [
            {
              'id': 1,
              'mode': 'soil_manual',
              'created_at': '2026-12-20T08:00:00Z',
              'input_payload': {
                'soil_ph': 6.5,
                'soil_texture': 'lempung',
                'soil_moisture_level': 'lembap',
                'drainage': 'baik',
                'sunlight_exposure': 'penuh',
              },
              'parsed_result': {
                'soil_summary': 'Kondisi media tanam subur dan seimbang.',
                'recommended_plants': [
                  {
                    'name': 'Cabai Rawit',
                    'suitability': 'Sangat Cocok untuk Greenhouse',
                    'reason': 'pH netral mendukung penyerapan unsur hara.',
                    'media_tips': 'Tambahkan sekam bakar.',
                  },
                ],
                'soil_improvement_tips': ['Siram pagi hari secara rutin.'],
              },
            },
            {
              'id': 2,
              'mode': 'plant_vision',
              'created_at': '2026-12-21T09:00:00Z',
              'identified_plant': 'Cabai Rawit Merah',
              'leaf_condition': 'Bercak Kuning Ringan',
              'disease_indication': 'Indikasi awal bercak daun serkospora.',
              'nutrient_deficiency': 'Kekurangan magnesium ringan pada daun tua.',
              'summary': 'Kondisi masih dapat ditangani dengan pemangkasan.',
              'parsed_result': {
                'plant_name': 'Cabai Rawit Merah',
                'leaf_condition': 'Bercak Kuning Ringan',
                'disease_indication': 'Indikasi awal bercak daun serkospora.',
                'nutrient_deficiency': 'Kekurangan magnesium ringan pada daun tua.',
                'handling_recommendations': [
                  'Pangkas daun yang menguning parah.',
                  'Semprot fungisida nabati di sore hari.',
                ],
                'summary': 'Kondisi masih dapat ditangani dengan pemangkasan.',
              },
            },
          ],
        });
      }

      if (path == '/api/greenhouses' && req.method == 'GET') {
        final withPlants = req.url.queryParameters['with_plants'] == '1';
        return _json({
          'greenhouses': [
            {
              'id': 1,
              'name': 'Greenhouse Blok A Telkom',
              'location': 'Telkom University Bandung',
              'plants_count': 1,
              'unresolved_recommendations_count': recommendationResolved ? 0 : 1,
              'image': '',
              if (withPlants)
                'plants': [
                  {'id': 10, 'name': 'Cabai Rawit Merah'},
                ],
            },
          ],
        });
      }

      if (path == '/api/greenhouses/1' && req.method == 'GET') {
        return _json({
          'greenhouse': {
            'id': 1,
            'name': 'Greenhouse Blok A Telkom',
            'location': 'Telkom University Bandung',
            'area_m2': 45,
            'target_temp_min': 20,
            'target_temp_max': 32,
            'target_humidity_min': 60,
            'target_humidity_max': 80,
            'target_ph_min': 5.5,
            'target_ph_max': 7.0,
            'plants': [
              {
                'id': 10,
                'name': 'Cabai Rawit Merah',
                'variety': 'F1 Ori 212',
                'quantity': 25,
                'planted_at': '2026-12-01',
                'status': 'growing',
                'growth_logs': [
                  {
                    'height_cm': 24,
                    'leaf_count': 14,
                    'condition': 'sehat',
                    'recorded_at': '2026-12-20T09:00:00Z',
                    'notes': 'Tunas baru bermunculan',
                  },
                ],
                'care_schedules': [
                  {
                    'id': 51,
                    'care_type': 'watering',
                    'title': 'Penyiraman Pagi Rutin',
                    'frequency_days': 1,
                    'next_due_date': '2026-12-29',
                  },
                ],
                'harvest_records': [
                  {
                    'id': 61,
                    'quantity': 12,
                    'unit': 'kg',
                    'quality_grade': 'A',
                    'scheduled_date': '2027-01-15',
                    'status': 'scheduled',
                  },
                ],
              },
            ],
            'environment_logs': [
              {
                'source': 'manual',
                'temperature_c': 27.5,
                'air_humidity_pct': 72,
                'soil_moisture_pct': 64,
                'soil_ph': 6.4,
                'recorded_at': '2026-12-28T07:00:00Z',
              },
            ],
            'recommendations': [
              {
                'id': 71,
                'severity': 'warning',
                'is_resolved': recommendationResolved,
                'title': 'Kelembapan Udara Perlu Dipantau',
                'recommendation_text': 'Aktifkan ventilasi paranet pada siang hari.',
                'plant': {'id': 10, 'name': 'Cabai Rawit Merah'},
              },
            ],
          },
        });
      }

      if (path == '/api/greenhouses/1/environment-logs' && req.method == 'POST') {
        return _json({'recommendations_generated': []});
      }

      if (path == '/api/recommendations/71/resolve' && req.method == 'PATCH') {
        recommendationResolved = true;
        return _json({'success': true});
      }

      if (path == '/api/seller/products' && req.method == 'GET') {
        return _json({
          'products': [
            {
              'id': 1,
              'name': 'Bibit Cabai Rawit F1 Ori 212',
              'category': 'Media Tanam & Pupuk',
              'description': 'Bibit sehat siap tanam.',
              'price': 15000,
              'stock': 12,
              'unit': 'polybag',
              'is_active': true,
              'greenhouse_plant_id': 10,
              'greenhouse_plant': {'id': 10, 'name': 'Cabai Rawit Merah'},
            },
          ],
        });
      }

      if (path == '/api/seller/orders' && req.method == 'GET') {
        return _json({
          'orders': [
            {
              'id': 201,
              'order_code': 'ORD-20261229-SLR01',
              'status': sellerOrderStatus,
              'gate_code': 'gate_1',
              'pickup_code': 'COD-8891',
              'meetup_note': 'Pukul 16:00 WIB',
              'notes': 'Pilih daun yang rimbun',
              'payment_status': sellerOrderStatus == 'completed' ? 'paid' : 'unpaid',
              'total_amount': 30000,
              'buyer_phone': '081234567890',
              'buyer': {'id': 3, 'nama': 'Rafy Pembeli'},
              'items': [
                {'product_name': 'Bibit Cabai Rawit', 'quantity': 2, 'subtotal': 30000},
              ],
            },
          ],
        });
      }

      if (path == '/api/seller/orders/201/status' && req.method == 'PATCH') {
        final body = jsonDecode(req.body) as Map<String, dynamic>;
        sellerOrderStatus = body['status']?.toString() ?? 'confirmed';
        return _json({
          'order': {
            'id': 201,
            'order_code': 'ORD-20261229-SLR01',
            'status': sellerOrderStatus,
            'gate_code': 'gate_1',
            'pickup_code': 'COD-8891',
            'payment_status': sellerOrderStatus == 'completed' ? 'paid' : 'unpaid',
            'total_amount': 30000,
            'buyer_phone': '081234567890',
            'buyer': {'id': 3, 'nama': 'Rafy Pembeli'},
            'items': [
              {'product_name': 'Bibit Cabai Rawit', 'quantity': 2, 'subtotal': 30000},
            ],
          },
        });
      }

      if (path == '/api/seller/profile' && req.method == 'GET') {
        return _json({
          'seller_profile': {
            'store_name': 'Kebun Hijau Nusantara',
            'phone': '081298765432',
            'address': 'Greenhouse Blok A Telkom Univ',
            'bio': 'Bibit & sayuran sehat bebas pestisida.',
            'logo': '',
            'supported_gates': ['gate_1', 'gate_2', 'indomaret_podomoro'],
          },
        });
      }

      if (path == '/api/seller/application' && req.method == 'GET') {
        return _json({'user': _pendingSellerUser(rejected: true)});
      }

      if (path == '/api/admin/overview') {
        return _json({
          'stats': {
            'users_total': 24,
            'users_buyer': 18,
            'users_admin': 1,
            'seller_approved_count': 3,
            'seller_pending_count': sellerVerificationStatus == 'pending' ? 1 : 0,
            'seller_rejected_count': sellerVerificationStatus == 'rejected' ? 1 : 0,
            'modules_total': 5,
            'news_total': 4,
            'discussions_total': 6,
          },
        });
      }

      if (path == '/api/admin/users' && req.method == 'GET') {
        return _json({
          'users': [
            {
              'id': 5,
              'nama': 'Calon Penjual Tanaman Hias',
              'email': 'calon.seller@telkomuniversity.ac.id',
              'phone': '081355566677',
              'role': 'seller',
              'is_active': true,
              'seller_profile': {
                'store_name': 'Taman Podomoro Greenhouse',
                'address': 'Podomoro Park Blok C',
                'bio': 'Spesialis tanaman hias dan hidroponik.',
                'verification_status': sellerVerificationStatus,
                'logo': '',
              },
            },
            {
              'id': 6,
              'nama': 'Buyer Mahasiswa Telkom',
              'email': 'buyer.mhs@telkomuniversity.ac.id',
              'phone': '081200011122',
              'role': 'buyer',
              'is_active': true,
            },
          ],
          'pagination': {'current_page': 1, 'last_page': 2},
        });
      }

      if (path == '/api/admin/users/5/verify-seller' && req.method == 'PATCH') {
        final body = jsonDecode(req.body) as Map<String, dynamic>;
        sellerVerificationStatus = body['status']?.toString() ?? 'approved';
        return _json({
          'user': {
            'id': 5,
            'nama': 'Calon Penjual Tanaman Hias',
            'email': 'calon.seller@telkomuniversity.ac.id',
            'phone': '081355566677',
            'role': 'seller',
            'is_active': true,
            'seller_profile': {
              'store_name': 'Taman Podomoro Greenhouse',
              'address': 'Podomoro Park Blok C',
              'bio': 'Spesialis tanaman hias dan hidroponik.',
              'verification_status': sellerVerificationStatus,
              'rejection_reason': body['rejection_reason'],
              'logo': '',
            },
          },
        });
      }

      return _json({'success': true});
    });
  }

  List<Map<String, dynamic>> _sampleOrders() => [
        {
          'id': 101,
          'order_code': 'ORD-20261229-XY9012',
          'status': orderCancelled ? 'cancelled' : 'pending',
          'gate_code': 'indomaret_podomoro',
          'pickup_code': 'COD-4421',
          'meetup_note': 'Besok jam 15:00 WIB',
          'payment_status': 'unpaid',
          'total_amount': 15000,
          'seller': {'store_name': 'Kebun Hijau Nusantara', 'phone': '081298765432'},
          'items': [
            {'product_name': 'Bibit Cabai Rawit F1 Ori 212', 'quantity': 1, 'subtotal': 15000},
          ],
        },
      ];

  Map<String, dynamic> _buyerUser() => {
        'id': 3,
        'nama': 'Muhammad Rafli Pratama Buyer',
        'email': 'buyer@agrilens.test',
        'phone': '081234567890',
        'role': 'buyer',
      };

  Map<String, dynamic> _sellerUser() => {
        'id': 2,
        'nama': 'Kebun Hijau Nusantara',
        'email': 'seller@agrilens.test',
        'phone': '081298765432',
        'role': 'seller',
        'seller_profile': {
          'store_name': 'Kebun Hijau Nusantara',
          'verification_status': 'approved',
          'supported_gates': ['gate_1', 'gate_2', 'indomaret_podomoro'],
        },
      };

  Map<String, dynamic> _pendingSellerUser({bool rejected = false}) => {
        'id': 4,
        'nama': 'Seller Pengajuan',
        'email': 'pending@agrilens.test',
        'phone': '081311122233',
        'role': 'seller',
        'seller_profile': {
          'store_name': 'Greenhouse Baru',
          'address': 'Bojongsoang Bandung',
          'bio': 'Menjual bibit sayur.',
          'verification_status': rejected ? 'rejected' : 'pending',
          if (rejected) 'rejection_reason': 'Mohon lengkapi alamat greenhouse.',
        },
      };

  Map<String, dynamic> _adminUser() => {
        'id': 1,
        'nama': 'Admin AgriLens',
        'email': 'mraafi122@gmail.com',
        'role': 'admin',
      };

  http.Response _json(dynamic data, [int status = 200]) => http.Response(
        jsonEncode(data),
        status,
        headers: {'content-type': 'application/json'},
      );
}

Future<void> _runWithOverflowCapture(
  WidgetTester tester,
  Size size,
  double textScale,
  Future<void> Function() body,
) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;

  final errors = <FlutterErrorDetails>[];
  final originalOnError = FlutterError.onError;
  FlutterError.onError = (details) {
    errors.add(details);
  };

  try {
    await body();
  } finally {
    FlutterError.onError = originalOnError;
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  }

  expect(
    errors.map((e) => e.toString()).toList(),
    isEmpty,
    reason: 'Expected zero Flutter layout/overflow errors at $size (textScale $textScale)',
  );
}

Widget _wrapScreen(AppState state, Widget child, {double textScale = 1.0}) {
  return ChangeNotifierProvider<AppState>.value(
    value: state,
    child: MaterialApp(
      theme: AppTheme.light(),
      builder: (context, widget) => MediaQuery(
        data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(textScale)),
        child: widget!,
      ),
      home: child,
    ),
  );
}

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('Full Buyer flow: Marketplace -> Cart & Checkout -> Auth redirect -> Order -> Cancel', (tester) async {
    final backend = _FakeBackend();
    final state = AppState(apiClient: ApiClient(client: backend.createClient()));
    await state.init();

    await _runWithOverflowCapture(tester, const Size(360, 740), 1.0, () async {
      await tester.pumpWidget(AgrilensApp(appState: state));
      await tester.pumpAndSettle();

      // Home -> Marketplace via button
      await tester.drag(find.byType(ListView).first, const Offset(0, -180));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Buka Marketplace'));
      await tester.pumpAndSettle();
      expect(find.text('Bibit Cabai Rawit F1 Ori 212 Super Pedas'), findsOneWidget);

      // Search filter
      await tester.enterText(find.byType(TextField).first, 'Selada');
      await tester.pumpAndSettle();
      expect(find.text('Selada Romaine Hidroponik Segar'), findsOneWidget);
      expect(find.text('Bibit Cabai Rawit F1 Ori 212 Super Pedas'), findsNothing);

      // Clear search and switch to Toko view
      await tester.enterText(find.byType(TextField).first, '');
      await tester.pumpAndSettle();
      await tester.tap(find.textContaining('Toko ('));
      await tester.pumpAndSettle();
      expect(find.text('Kebun Hijau Nusantara'), findsOneWidget);

      // Expand store card to see products
      await tester.tap(find.text('Kebun Hijau Nusantara'));
      await tester.pumpAndSettle();
      expect(find.text('Produk (2)'), findsNWidgets(2));

      // Add product to cart
      await tester.ensureVisible(find.text('Beli').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Beli').first);
      await tester.pumpAndSettle();
      expect(state.cartCount, 1);

      // Open Cart & Checkout
      await tester.tap(find.byIcon(Icons.shopping_cart_outlined));
      await tester.pumpAndSettle();
      expect(find.text('Keranjang & Checkout COD'), findsOneWidget);

      // Increment qty
      await tester.tap(find.byIcon(Icons.add).first);
      await tester.pumpAndSettle();
      expect(state.cartCount, 2);

      // Guest checkout prompts AuthScreen
      await tester.dragUntilVisible(
        find.text('Buat Pesanan COD'),
        find.byType(ListView).first,
        const Offset(0, -250),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Buat Pesanan COD'));
      await tester.pumpAndSettle();
      expect(find.text('Masuk Sekarang'), findsOneWidget);

      // Wait for toast to clear or scroll Demo section cleanly into view before tapping Buyer
      await tester.pump(const Duration(seconds: 3));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Buyer'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Buyer'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Masuk Sekarang'));
      await tester.tap(find.text('Masuk Sekarang'));
      await tester.pumpAndSettle();

      // Returned to CartCheckoutScreen with phone auto-populated and no welcome greeting toast!
      expect(find.textContaining('Selamat datang kembali'), findsNothing);
      expect(find.text('Buat Pesanan COD'), findsOneWidget);
      expect(find.text('081234567890'), findsOneWidget);

      // Wait for login toast to dismiss so it doesn't cover bottom checkout button
      await tester.pump(const Duration(seconds: 3));
      await tester.pumpAndSettle();

      // Select Indomaret Podomoro gate & submit COD order
      await tester.ensureVisible(find.text('Indomaret Fresh Podomoro Park'));
      await tester.tap(find.text('Indomaret Fresh Podomoro Park'));
      await tester.pumpAndSettle();
      await tester.dragUntilVisible(
        find.text('Buat Pesanan COD'),
        find.byType(ListView).first,
        const Offset(0, -200),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Buat Pesanan COD'));
      await tester.pumpAndSettle();

      // Navigated to BuyerOrdersScreen & cart cleared
      expect(state.cartCount, 0);
      expect(find.text('Pesanan COD Saya'), findsOneWidget);
      expect(find.text('ORD-20261229-XY9012'), findsOneWidget);
      expect(find.text('COD-4421'), findsOneWidget);
    });
  });

  testWidgets('LensAI & KnowledgeHub flows: Seller plant sync, soil analysis, forum sheet validation', (tester) async {
    final backend = _FakeBackend();
    final state = AppState(apiClient: ApiClient(client: backend.createClient()));
    await state.init();

    await _runWithOverflowCapture(tester, const Size(360, 740), 1.0, () async {
      await tester.pumpWidget(AgrilensApp(appState: state));
      await tester.pumpAndSettle();

      // Login as Verified Seller on tab 4
      await tester.tap(find.text('Akun'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Seller'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Masuk Sekarang'));
      await tester.pumpAndSettle();
      expect(find.text('Workspace Seller'), findsOneWidget);

      // Switch to AI Lens tab — greenhouse plants should auto-load for verified seller!
      await tester.tap(find.text('AI Lens'));
      await tester.pumpAndSettle();
      expect(find.text('Tanaman Greenhouse (Opsional)'), findsOneWidget);

      // Switch to Tanah Manual and submit
      await tester.ensureVisible(find.text('Tanah Manual').last);
      await tester.tap(find.text('Tanah Manual').last);
      await tester.pumpAndSettle();
      await tester.dragUntilVisible(
        find.text('Analisis Kondisi Tanah'),
        find.byWidgetPredicate((w) => w is Scrollable && w.axisDirection == AxisDirection.down).last,
        const Offset(0, -200),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Analisis Kondisi Tanah'));
      await tester.pumpAndSettle();
      expect(find.text('Selada Romaine'), findsOneWidget);
      expect(find.text('Sangat Cocok (pH Optimal)'), findsOneWidget);

      // Switch to Riwayat tab (scroll back up so top chips are visible)
      await tester.drag(
        find.byWidgetPredicate((w) => w is Scrollable && w.axisDirection == AxisDirection.down).last,
        const Offset(0, 400),
      );
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Riwayat'));
      await tester.tap(find.text('Riwayat'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Tanah pH 6.5'), findsOneWidget);

      // Switch to Edukasi tab -> Modul -> Berita -> Forum
      await tester.tap(find.text('Edukasi'));
      await tester.pumpAndSettle();
      expect(find.text('Panduan Budidaya Cabai Rawit Greenhouse'), findsOneWidget);

      await tester.tap(find.text('Forum'));
      await tester.pumpAndSettle();
      expect(find.textContaining('daun cabai yang keriting'), findsOneWidget);

      // Open Ask modal -> empty submit shows inline error -> valid submit succeeds
      await tester.tap(find.text('Tanya'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Kirim Pertanyaan'));
      await tester.pumpAndSettle();
      expect(find.text('Detail pertanyaan tidak boleh kosong.'), findsOneWidget);

      await tester.enterText(find.byType(TextField).last, 'Berapa kali penyiraman selada?');
      await tester.tap(find.text('Kirim Pertanyaan'));
      await tester.pumpAndSettle();
      expect(backend.requests, contains('POST /api/discussions'));
    });
  });

  testWidgets('Seller workspace: Greenhouse, Products, Orders, Verification flows', (tester) async {
    final backend = _FakeBackend();
    final state = AppState(apiClient: ApiClient(client: backend.createClient()));
    await state.init();
    await state.loginAuth('tok-seller', backend._sellerUser());

    // SellerDashboardScreen uniform 4 stat boxes
    await _runWithOverflowCapture(tester, const Size(360, 740), 1.0, () async {
      await tester.pumpWidget(_wrapScreen(state, const SellerDashboardScreen()));
      await tester.pumpAndSettle();
      final sizes = ['UNIT GREENHOUSE', 'BATCH TANAMAN', 'PERINGATAN', 'PRODUK TOKO']
          .map((label) => tester.getSize(find.ancestor(of: find.text(label), matching: find.byType(AgriStatCard))))
          .toList();
      for (final s in sizes) {
        expect(s, sizes.first);
      }
    });

    // GreenhouseWorkspaceScreen
    await _runWithOverflowCapture(tester, const Size(360, 740), 1.0, () async {
      await tester.pumpWidget(_wrapScreen(state, const GreenhouseWorkspaceScreen()));
      await tester.pumpAndSettle();
      expect(find.text('Greenhouse Blok A Telkom'), findsWidgets);
      expect(find.text('Cabai Rawit Merah'), findsOneWidget);

      // Lingkungan tab
      await tester.ensureVisible(find.text('Lingkungan'));
      await tester.tap(find.text('Lingkungan'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Simpan Lingkungan'));
      await tester.tap(find.text('Simpan Lingkungan'));
      await tester.pumpAndSettle();
      expect(backend.requests, contains('POST /api/greenhouses/1/environment-logs'));

      // Perawatan tab & resolve recommendation
      await tester.tap(find.text('Perawatan'));
      await tester.pumpAndSettle();
      expect(find.text('Kelembapan Udara Perlu Dipantau'), findsOneWidget);
      await tester.tap(find.text('Tandai Ditangani'));
      await tester.pumpAndSettle();
      expect(backend.recommendationResolved, isTrue);

      // Panen & Jual tab
      await tester.ensureVisible(find.text('Panen & Jual'));
      await tester.tap(find.text('Panen & Jual'));
      await tester.pumpAndSettle();
      expect(find.textContaining('12 kg'), findsOneWidget);
    });

    // SellerOrdersScreen status advance
    await _runWithOverflowCapture(tester, const Size(360, 740), 1.0, () async {
      await tester.pumpWidget(_wrapScreen(state, const SellerOrdersScreen()));
      await tester.pumpAndSettle();
      expect(find.text('ORD-20261229-XY9012'), findsNothing);
      expect(find.text('ORD-20261229-SLR01'), findsOneWidget);
      await tester.tap(find.text('Konfirmasi Pesanan'));
      await tester.pumpAndSettle();
      expect(backend.sellerOrderStatus, 'confirmed');
    });

    // SellerProductsScreen form validation
    await _runWithOverflowCapture(tester, const Size(360, 740), 1.0, () async {
      await tester.pumpWidget(_wrapScreen(state, const SellerProductsScreen()));
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.add_rounded));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Simpan Produk'));
      await tester.tap(find.text('Simpan Produk'));
      await tester.pumpAndSettle();
      expect(find.text('Nama dan deskripsi produk wajib diisi.'), findsOneWidget);
    });
  });

  testWidgets('Admin workspace: Dashboard, Users verification, Content management', (tester) async {
    final backend = _FakeBackend();
    backend.sellerVerificationStatus = 'pending';
    final state = AppState(apiClient: ApiClient(client: backend.createClient()));
    await state.init();
    await state.loginAuth('tok-admin', backend._adminUser());

    await _runWithOverflowCapture(tester, const Size(360, 740), 1.0, () async {
      await tester.pumpWidget(_wrapScreen(state, const AdminDashboardScreen()));
      await tester.pumpAndSettle();
      final sizes = ['TOTAL PENGGUNA', 'SELLER PENDING', 'MODUL EDUKASI', 'BERITA & FORUM']
          .map((label) => tester.getSize(find.ancestor(of: find.text(label), matching: find.byType(AgriStatCard))))
          .toList();
      for (final s in sizes) {
        expect(s, sizes.first);
      }
    });

    await _runWithOverflowCapture(tester, const Size(360, 740), 1.0, () async {
      await tester.pumpWidget(_wrapScreen(state, const AdminUsersScreen()));
      await tester.pumpAndSettle();
      expect(find.text('Calon Penjual Tanaman Hias'), findsOneWidget);

      await tester.tap(find.text('Verifikasi'));
      await tester.pumpAndSettle();
      // Reject without reason -> inline sheet error
      await tester.tap(find.text('Tolak'));
      await tester.pumpAndSettle();
      expect(find.text('Alasan penolakan wajib diisi.'), findsOneWidget);

      // Approve seller
      await tester.tap(find.text('Setujui Seller'));
      await tester.pumpAndSettle();
      expect(backend.sellerVerificationStatus, 'approved');
    });

    await _runWithOverflowCapture(tester, const Size(360, 740), 1.0, () async {
      await tester.pumpWidget(_wrapScreen(state, const AdminContentScreen()));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Forum (1)'));
      await tester.tap(find.text('Forum (1)'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Jawab'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Simpan'));
      await tester.pumpAndSettle();
      expect(backend.requests, contains('PUT /api/discussions/1'));
    });
  });

  testWidgets('Responsive layout matrix: zero overflow across 320px (1.0x & 1.4x), 360px (1.25x), 412px, 640x360 landscape, and 800px', (tester) async {
    final sizes = [
      (const Size(320, 568), 1.0),
      (const Size(320, 568), 1.4),
      (const Size(360, 740), 1.25),
      (const Size(375, 667), 1.0),
      (const Size(412, 915), 1.0),
      (const Size(640, 360), 1.0),
      (const Size(800, 1280), 1.0),
    ];

    for (final (size, scale) in sizes) {
      final backend = _FakeBackend();
      final buyerState = AppState(apiClient: ApiClient(client: backend.createClient()));
      await buyerState.init();
      await buyerState.loginAuth('tok-buyer', backend._buyerUser());
      await buyerState.addToCart({
        'id': 1,
        'seller_id': 1,
        'name': 'Bibit Cabai Rawit F1 Ori 212 Super Pedas Kemasan Polybag',
        'price': 15000,
        'stock': 12,
        'unit': 'polybag',
        'seller': {
          'id': 1,
          'store_name': 'Kebun Hijau Nusantara',
          'supported_gates': ['gate_1', 'indomaret_podomoro'],
        },
      });

      final sellerState = AppState(apiClient: ApiClient(client: backend.createClient()));
      await sellerState.init();
      await sellerState.loginAuth('tok-seller', backend._sellerUser());

      final rejectedSellerState = AppState(apiClient: ApiClient(client: backend.createClient()));
      await rejectedSellerState.init();
      await rejectedSellerState.loginAuth('tok-rej', backend._pendingSellerUser(rejected: true));

      final adminState = AppState(apiClient: ApiClient(client: backend.createClient()));
      await adminState.init();
      await adminState.loginAuth('tok-admin', backend._adminUser());

      final targets = <(String, AppState, Widget)>[
        ('CartCheckoutScreen', buyerState, const CartCheckoutScreen()),
        ('BuyerOrdersScreen', buyerState, const BuyerOrdersScreen()),
        ('AccountProfileScreen', buyerState, const AccountProfileScreen()),
        ('ModuleDetailScreen', buyerState, const ModuleDetailScreen(moduleId: 1, allModules: [])),
        ('NewsDetailScreen', buyerState, const NewsDetailScreen(newsId: 1, allNews: [])),
        ('SellerDashboardScreen', sellerState, const SellerDashboardScreen()),
        ('SellerVerificationScreen', rejectedSellerState, const SellerVerificationScreen()),
        ('GreenhouseWorkspaceScreen', sellerState, const GreenhouseWorkspaceScreen()),
        ('SellerProductsScreen', sellerState, const SellerProductsScreen()),
        ('SellerOrdersScreen', sellerState, const SellerOrdersScreen()),
        ('SellerProfileScreen', sellerState, const SellerProfileScreen()),
        ('AdminDashboardScreen', adminState, const AdminDashboardScreen()),
        ('AdminUsersScreen', adminState, const AdminUsersScreen()),
        ('AdminContentScreen', adminState, const AdminContentScreen()),
      ];

      // Test MainShell all 5 tabs at this size & scale
      await _runWithOverflowCapture(tester, size, scale, () async {
        await tester.pumpWidget(
          MediaQuery(
            data: MediaQueryData(size: size, textScaler: TextScaler.linear(scale)),
            child: AgrilensApp(appState: buyerState),
          ),
        );
        await tester.pumpAndSettle();
        for (final tab in ['Pasar', 'AI Lens', 'Edukasi', 'Workspace', 'Beranda']) {
          await tester.tap(find.text(tab));
          await tester.pumpAndSettle();
        }
      });

      // Test LensAiScreen expanded history items (both plant_vision and soil_manual)
      await _runWithOverflowCapture(tester, size, scale, () async {
        await tester.pumpWidget(_wrapScreen(sellerState, const LensAiScreen(), textScale: scale));
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.text('Riwayat'));
        await tester.tap(find.text('Riwayat'));
        await tester.pumpAndSettle();
        await tester.tap(find.textContaining('Tanah pH 6.5'));
        await tester.pumpAndSettle();
        await tester.dragUntilVisible(
          find.textContaining('Cabai Rawit Merah').first,
          find.byType(ListView).first,
          const Offset(0, -200),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.textContaining('Cabai Rawit Merah').first);
        await tester.pumpAndSettle();
      });

      // Test every dedicated screen at this size & scale
      for (final (_, st, screen) in targets) {
        await _runWithOverflowCapture(tester, size, scale, () async {
          await tester.pumpWidget(_wrapScreen(st, screen, textScale: scale));
          await tester.pumpAndSettle();
        });
      }
    }
  });
}
