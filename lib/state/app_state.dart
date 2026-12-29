import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/api_client.dart';

class CartItem {
  final Map<String, dynamic> product;
  final int quantity;

  const CartItem({required this.product, required this.quantity});

  int get productId => (product['id'] as num?)?.toInt() ?? 0;
  int get price => (product['price'] as num?)?.toInt() ?? 0;
  int get stock => (product['stock'] as num?)?.toInt() ?? 0;
  int get subtotal => price * quantity;

  Map<String, dynamic> toJson() => {'product': product, 'quantity': quantity};

  factory CartItem.fromJson(Map<String, dynamic> json) => CartItem(
        product: Map<String, dynamic>.from(json['product'] as Map? ?? {}),
        quantity: (json['quantity'] as num?)?.toInt() ?? 1,
      );
}

class AppState extends ChangeNotifier {
  final ApiClient api;

  Map<String, dynamic>? _user;
  String _token = '';
  List<CartItem> _cart = [];
  bool _initialized = false;
  int _navIndex = 0;
  int _dataVersion = 0;

  Map<String, dynamic>? get user => _user;
  String get token => _token;
  List<CartItem> get cart => List.unmodifiable(_cart);
  bool get isInitialized => _initialized;
  bool get isLoggedIn => _token.isNotEmpty && _user != null;
  int get navIndex => _navIndex;
  int get dataVersion => _dataVersion;

  String get role => _user?['role']?.toString() ?? '';
  bool get isAdmin => role == 'admin';
  bool get isSeller => role == 'seller';
  bool get isBuyer => role == 'buyer';
  bool get isVerifiedSeller =>
      isSeller && _user?['seller_profile']?['verification_status'] == 'approved';

  bool get canUseCart => !isLoggedIn || isBuyer;

  int get cartCount => _cart.fold<int>(0, (sum, item) => sum + item.quantity);

  AppState({ApiClient? apiClient}) : api = apiClient ?? ApiClient() {
    api.onUnauthorized = _handleUnauthorized;
  }

  void notifyDataChanged() {
    _dataVersion++;
    notifyListeners();
  }

  void setNavIndex(int index) {
    if (_navIndex != index) {
      _navIndex = index;
      notifyListeners();
    }
  }

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    _token = prefs.getString('agrilens_token') ?? '';
    final rawUser = prefs.getString('agrilens_user');
    final rawCart = prefs.getString('agrilens_cart');

    if (rawUser != null && _token.isNotEmpty) {
      try {
        _user = Map<String, dynamic>.from(jsonDecode(rawUser) as Map);
      } catch (_) {
        _user = null;
      }
    }

    if (rawCart != null) {
      try {
        final list = jsonDecode(rawCart) as List;
        _cart = list.map((e) => CartItem.fromJson(Map<String, dynamic>.from(e as Map))).toList();
      } catch (_) {
        _cart = [];
      }
    }

    api.setToken(_token);
    _initialized = true;
    notifyListeners();

    if (_token.isNotEmpty) {
      await refreshMe();
    }
  }

  Future<void> refreshMe() async {
    if (_token.isEmpty) return;
    try {
      final res = await api.get('/api/me');
      if (res is Map && res['user'] is Map) {
        await updateUser(Map<String, dynamic>.from(res['user'] as Map));
      }
    } catch (_) {
      // 401 automatically clears auth via onUnauthorized
    }
  }

  Future<void> loginAuth(String newToken, Map<String, dynamic> newUser) async {
    _token = newToken;
    _user = newUser;
    api.setToken(newToken);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('agrilens_token', newToken);
    await prefs.setString('agrilens_user', jsonEncode(newUser));
    notifyListeners();
  }

  Future<void> updateUser(Map<String, dynamic> updatedUser) async {
    _user = updatedUser;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('agrilens_user', jsonEncode(updatedUser));
    notifyListeners();
  }

  Future<void> logoutAuth() async {
    try {
      if (_token.isNotEmpty) {
        await api.postJson('/api/logout');
      }
    } catch (_) {
      // Ignore logout network error
    } finally {
      await _clearSession();
    }
  }

  void _handleUnauthorized() {
    _clearSession();
  }

  Future<void> _clearSession() async {
    _token = '';
    _user = null;
    api.setToken('');
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('agrilens_token');
    await prefs.remove('agrilens_user');
    notifyListeners();
  }

  Future<bool> addToCart(Map<String, dynamic> product, {int qty = 1}) async {
    if (isLoggedIn && !isBuyer) {
      return false;
    }
    final productId = (product['id'] as num?)?.toInt() ?? 0;
    final maxStock = (product['stock'] as num?)?.toInt() ?? 0;
    if (productId == 0 || maxStock < 1) return false;

    final idx = _cart.indexWhere((c) => c.productId == productId);
    if (idx > -1) {
      final existing = _cart[idx];
      final nextQty = (existing.quantity + qty).clamp(1, maxStock);
      _cart[idx] = CartItem(product: product, quantity: nextQty);
    } else {
      _cart.add(CartItem(product: product, quantity: qty.clamp(1, maxStock)));
    }
    await _persistCart();
    notifyListeners();
    return true;
  }

  Future<void> updateCartQty(int productId, int qty) async {
    if (qty <= 0) {
      await removeFromCart(productId);
      return;
    }
    final idx = _cart.indexWhere((c) => c.productId == productId);
    if (idx > -1) {
      final maxStock = _cart[idx].stock;
      _cart[idx] = CartItem(
        product: _cart[idx].product,
        quantity: maxStock > 0 ? qty.clamp(1, maxStock) : qty,
      );
      await _persistCart();
      notifyListeners();
    }
  }

  Future<void> removeFromCart(int productId) async {
    _cart.removeWhere((c) => c.productId == productId);
    await _persistCart();
    notifyListeners();
  }

  Future<void> clearCart() async {
    _cart.clear();
    await _persistCart();
    notifyListeners();
  }

  Future<void> _persistCart() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('agrilens_cart', jsonEncode(_cart.map((e) => e.toJson()).toList()));
  }
}

