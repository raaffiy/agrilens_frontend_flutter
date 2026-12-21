import 'package:agrilens_flutter/config/app_config.dart';
import 'package:agrilens_flutter/main.dart';
import 'package:agrilens_flutter/state/app_state.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  testWidgets('AgriLens app renders mobile shell and bottom navigation', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    final appState = AppState();
    await appState.init();

    await tester.pumpWidget(AgrilensApp(appState: appState));
    await tester.pumpAndSettle();

    expect(find.text('Beranda'), findsOneWidget);
    expect(find.text('Pasar'), findsOneWidget);
    expect(find.text('AI Lens'), findsOneWidget);
    expect(find.text('Edukasi'), findsOneWidget);
    expect(find.text('Akun'), findsOneWidget);
    expect(find.textContaining('Telkom University'), findsWidgets);

    // Switch to Auth/Akun tab cleanly
    await tester.tap(find.text('Akun'));
    await tester.pumpAndSettle();
    expect(find.text('Masuk Sekarang'), findsOneWidget);
  });

  test('AppConfig exposes 5 Telkom University COD spots and AppState restricts cart for Seller/Admin', () async {
    SharedPreferences.setMockInitialValues({});
    expect(AppConfig.gateOptions.length, 5);
    expect(AppConfig.getGateMeta('indomaret_podomoro').label, 'Indomaret Fresh Podomoro Park');
    expect(AppConfig.getGateMeta('alfamidi_podomoro').label, 'Alfamidi Super Podomoro Park');

    final state = AppState();
    await state.init();

    final sampleProduct = {'id': 1, 'name': 'Cabai Rawit', 'price': 15000, 'stock': 5};

    // Guest / Buyer can add to cart
    expect(await state.addToCart(sampleProduct), isTrue);
    expect(state.cartCount, 1);

    // Seller cannot add to cart
    await state.loginAuth('tok', {'id': 2, 'nama': 'Seller', 'role': 'seller'});
    expect(state.canUseCart, isFalse);
    expect(await state.addToCart({'id': 2, 'name': 'Selada', 'price': 10000, 'stock': 5}), isFalse);

    // Admin cannot add to cart
    await state.loginAuth('tok2', {'id': 1, 'nama': 'Admin', 'role': 'admin'});
    expect(state.canUseCart, isFalse);
    expect(await state.addToCart({'id': 3, 'name': 'Tomat', 'price': 12000, 'stock': 5}), isFalse);
  });
}
