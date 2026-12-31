import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../config/app_config.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/agri_widgets.dart';
import 'cart_checkout_screen.dart';

class MarketplaceScreen extends StatefulWidget {
  const MarketplaceScreen({super.key});

  @override
  State<MarketplaceScreen> createState() => _MarketplaceScreenState();
}

class _MarketplaceScreenState extends State<MarketplaceScreen> {
  List<Map<String, dynamic>> _products = [];
  List<Map<String, dynamic>> _sellers = [];
  bool _loading = true;
  String _viewMode = 'products'; // 'products' | 'stores'
  String _search = '';
  String _category = 'Semua';
  int? _expandedSellerId;
  bool _initializedOnce = false;
  int _lastDataVersion = -1;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final version = context.watch<AppState>().dataVersion;
    if (!_initializedOnce) {
      _initializedOnce = true;
      _lastDataVersion = version;
      _loadData();
    } else if (version != _lastDataVersion) {
      _lastDataVersion = version;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _loadData();
      });
    }
  }

  Future<void> _loadData() async {
    final app = context.read<AppState>();
    setState(() => _loading = true);
    try {
      final results = await Future.wait([
        app.api.get('/api/marketplace/products'),
        app.api.get('/api/marketplace/sellers'),
      ]);
      if (!mounted) return;
      final pList = (results[0]?['products'] as List? ?? [])
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();
      final sList = (results[1]?['sellers'] as List? ?? [])
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();
      setState(() {
        _products = pList;
        _sellers = sList;
      });
    } catch (e) {
      if (mounted) showAgriToast(context, e.toString(), tone: AgriTone.rose);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  List<String> get _categories {
    final cats = <String>{'Semua'};
    for (final p in _products) {
      final cat = p['category']?.toString();
      if (cat != null && cat.isNotEmpty) cats.add(cat);
    }
    return cats.toList();
  }

  List<Map<String, dynamic>> get _filteredProducts {
    final q = _search.trim().toLowerCase();
    return _products.where((item) {
      final matchCat = _category == 'Semua' || item['category'] == _category;
      if (!matchCat) return false;
      if (q.isEmpty) return true;
      return (item['name']?.toString().toLowerCase().contains(q) ?? false) ||
          (item['description']?.toString().toLowerCase().contains(q) ?? false) ||
          (item['category']?.toString().toLowerCase().contains(q) ?? false) ||
          (item['seller']?['store_name']?.toString().toLowerCase().contains(q) ?? false);
    }).toList();
  }

  List<Map<String, dynamic>> _sellerProductsFor(int sellerId) {
    final q = _search.trim().toLowerCase();
    return _products.where((p) {
      final sId = (p['seller_id'] as num?)?.toInt() ?? (p['seller']?['id'] as num?)?.toInt();
      if (sId != sellerId) return false;
      if (_category != 'Semua' && p['category'] != _category) return false;
      if (q.isEmpty) return true;
      return (p['name']?.toString().toLowerCase().contains(q) ?? false) ||
          (p['description']?.toString().toLowerCase().contains(q) ?? false) ||
          (p['category']?.toString().toLowerCase().contains(q) ?? false);
    }).toList();
  }

  List<Map<String, dynamic>> get _filteredSellers {
    final q = _search.trim().toLowerCase();
    return _sellers.where((s) {
      final sid = (s['id'] as num?)?.toInt() ?? 0;
      final inCat = _products.where((p) {
        final psId = (p['seller_id'] as num?)?.toInt() ?? (p['seller']?['id'] as num?)?.toInt();
        return psId == sid && (_category == 'Semua' || p['category'] == _category);
      }).toList();
      if (_category != 'Semua' && inCat.isEmpty) return false;
      if (q.isEmpty) return true;
      final storeMatches = (s['store_name']?.toString().toLowerCase().contains(q) ?? false) ||
          (s['bio']?.toString().toLowerCase().contains(q) ?? false) ||
          (s['address']?.toString().toLowerCase().contains(q) ?? false);
      return storeMatches || _sellerProductsFor(sid).isNotEmpty;
    }).toList();
  }

  Future<void> _onAddToCart(Map<String, dynamic> product) async {
    final app = context.read<AppState>();
    if (!app.canUseCart) {
      showAgriToast(context, 'Fitur keranjang dan checkout hanya untuk akun Buyer.', tone: AgriTone.sky);
      return;
    }
    final ok = await app.addToCart(product, qty: 1);
    if (!mounted) return;
    if (ok) {
      showAgriToast(context, '${product['name']} ditambahkan ke keranjang COD');
    } else {
      showAgriToast(context, 'Stok produk sedang habis', tone: AgriTone.amber);
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final canBuy = app.canUseCart;

    return Scaffold(
      appBar: AgriGlassAppBar(
        title: 'Plant Marketplace',
        actions: [
          if (canBuy)
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  IconButton(
                    onPressed: () {
                      Navigator.of(context).push(agriFadeRoute(const CartCheckoutScreen()));
                    },
                    icon: const Icon(Icons.shopping_cart_outlined, color: AppColors.heading),
                    tooltip: 'Keranjang COD',
                  ),
                  if (app.cartCount > 0)
                    Positioned(
                      right: 6,
                      top: 6,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 5.5, vertical: 2),
                        decoration: BoxDecoration(
                          color: AppColors.primary,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          '${app.cartCount}',
                          style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w700),
                        ),
                      ),
                    ),
                ],
              ),
            ),
        ],
      ),
      body: RefreshIndicator(
        color: AppColors.primary,
        onRefresh: _loadData,
        child: ListView(
          padding: EdgeInsets.fromLTRB(16, 14, 16, AgriLayout.bottomNavInset(context)),
          children: [
            // Hero Banner
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [AppColors.surface, AppColors.primarySoft.withValues(alpha: 0.45)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const AgriStatusBadge(
                    label: 'Telkom Univ & Podomoro Park',
                    tone: AgriTone.green,
                    icon: Icons.location_on_outlined,
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'Tanaman Segar dari Greenhouse',
                    style: TextStyle(fontSize: 17.5, fontWeight: FontWeight.w700, color: AppColors.heading),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Pilih produk atau toko • 5 titik COD',
                    style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
                  ),
                  const SizedBox(height: 12),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: AppConfig.gateOptions
                          .map(
                            (g) => Container(
                              margin: const EdgeInsets.only(right: 8),
                              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7.5),
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                  colors: [
                                    Colors.white.withValues(alpha: 0.92),
                                    AppColors.primarySoft.withValues(alpha: 0.45),
                                  ],
                                ),
                                borderRadius: BorderRadius.circular(13),
                                border: Border.all(color: Colors.white.withValues(alpha: 0.9)),
                                boxShadow: [
                                  BoxShadow(
                                    color: AppColors.primary.withValues(alpha: 0.08),
                                    blurRadius: 10,
                                    offset: const Offset(0, 3),
                                  ),
                                ],
                              ),
                              child: Row(
                                children: [
                                  const Icon(Icons.place_rounded, size: 14, color: AppColors.primary),
                                  const SizedBox(width: 5),
                                  Text(
                                    g.label,
                                    style: const TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.heading,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          )
                          .toList(),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 14),

            // View Mode + Search + Category
            AgriCard(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: _ModeTabButton(
                          active: _viewMode == 'products',
                          icon: Icons.grid_view_rounded,
                          label: 'Produk (${_filteredProducts.length})',
                          onTap: () => setState(() => _viewMode = 'products'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _ModeTabButton(
                          active: _viewMode == 'stores',
                          icon: Icons.storefront_outlined,
                          label: 'Toko (${_filteredSellers.length})',
                          onTap: () => setState(() => _viewMode = 'stores'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    onChanged: (v) => setState(() => _search = v),
                    decoration: InputDecoration(
                      hintText: _viewMode == 'products'
                          ? 'Cari produk atau toko...'
                          : 'Cari toko atau produk...',
                      prefixIcon: const Icon(Icons.search_rounded, size: 20, color: AppColors.textSecondary),
                    ),
                  ),
                  const SizedBox(height: 12),
                  AgriFilterChips<String>(
                    value: _category,
                    onChanged: (val) => setState(() => _category = val),
                    options: _categories
                        .map((c) => AgriFilterOption(value: c, label: c))
                        .toList(),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            if (_loading) ...[
              const AgriSkeletonBox(height: 150),
              const SizedBox(height: 12),
              const AgriSkeletonBox(height: 150),
            ] else if (_viewMode == 'products') ...[
              if (_filteredProducts.isEmpty)
                const AgriEmptyState(
                  icon: Icons.inventory_2_outlined,
                  title: 'Produk tidak ditemukan',
                  description: 'Coba ubah kata kunci pencarian atau pilih kategori lain.',
                )
              else
                ..._filteredProducts.map((p) => Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: _ProductListCard(
                        product: p,
                        showSeller: true,
                        canBuy: canBuy,
                        onAdd: () => _onAddToCart(p),
                      ),
                    )),
            ] else ...[
              if (_filteredSellers.isEmpty)
                const AgriEmptyState(
                  icon: Icons.storefront_outlined,
                  title: 'Belum ada toko Seller yang sesuai',
                  description: 'Coba ubah pencarian atau kembali ke tampilan semua produk.',
                )
              else
                ..._filteredSellers.map((s) {
                  final sid = (s['id'] as num?)?.toInt() ?? 0;
                  final expanded = _expandedSellerId == sid;
                  final sellerProducts = _sellerProductsFor(sid);
                  final gateCount = (s['supported_gates'] as List?)?.length ?? AppConfig.gateOptions.length;

                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: AgriCard(
                      child: Column(
                        children: [
                          InkWell(
                            borderRadius: BorderRadius.circular(18),
                            onTap: () => setState(() => _expandedSellerId = expanded ? null : sid),
                            child: Padding(
                              padding: const EdgeInsets.all(14),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      ClipRRect(
                                        borderRadius: BorderRadius.circular(14),
                                        child: AgriNetworkImage(
                                          urlOrPath: s['logo']?.toString(),
                                          width: 56,
                                          height: 56,
                                          fallbackIcon: Icons.storefront_rounded,
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              s['store_name']?.toString() ?? 'Toko Greenhouse',
                                              style: const TextStyle(
                                                fontSize: 15,
                                                fontWeight: FontWeight.w700,
                                                color: AppColors.heading,
                                              ),
                                            ),
                                            const SizedBox(height: 4),
                                            AgriStatusBadge(
                                              label: '${sellerProducts.length} Produk',
                                              tone: AgriTone.green,
                                            ),
                                          ],
                                        ),
                                      ),
                                      Icon(
                                        expanded ? Icons.keyboard_arrow_up_rounded : Icons.keyboard_arrow_down_rounded,
                                        color: AppColors.primary,
                                      ),
                                    ],
                                  ),
                                  if ((s['bio']?.toString() ?? '').isNotEmpty) ...[
                                    const SizedBox(height: 8),
                                    Text(
                                      s['bio'].toString(),
                                      style: const TextStyle(fontSize: 12, color: AppColors.textSecondary, height: 1.35),
                                    ),
                                  ],
                                  const SizedBox(height: 8),
                                  if ((s['address']?.toString() ?? '').isNotEmpty)
                                    Row(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        const Padding(
                                          padding: EdgeInsets.only(top: 1),
                                          child: Icon(Icons.location_city_outlined, size: 13, color: AppColors.textSecondary),
                                        ),
                                        const SizedBox(width: 4),
                                        Expanded(
                                          child: Text(
                                            s['address'].toString(),
                                            style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary, height: 1.3),
                                          ),
                                        ),
                                      ],
                                    ),
                                  const SizedBox(height: 4),
                                  Row(
                                    children: [
                                      const Icon(Icons.location_on_outlined, size: 13, color: AppColors.primary),
                                      const SizedBox(width: 4),
                                      Expanded(
                                        child: Text(
                                          '$gateCount Titik COD',
                                          style: const TextStyle(
                                            fontSize: 11.5,
                                            fontWeight: FontWeight.w600,
                                            color: AppColors.primary,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                          AnimatedCrossFade(
                            firstChild: const SizedBox.shrink(),
                            secondChild: Container(
                              width: double.infinity,
                              padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
                              decoration: const BoxDecoration(
                                color: AppColors.background,
                                border: Border(top: BorderSide(color: AppColors.border)),
                                borderRadius: BorderRadius.vertical(bottom: Radius.circular(18)),
                              ),
                              child: sellerProducts.isEmpty
                                  ? const Text(
                                      'Belum ada produk aktif pada filter ini.',
                                      style: TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
                                    )
                                  : Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'Produk (${sellerProducts.length})',
                                          style: const TextStyle(
                                            fontSize: 13,
                                            fontWeight: FontWeight.w700,
                                            color: AppColors.heading,
                                          ),
                                        ),
                                        const SizedBox(height: 10),
                                        ...sellerProducts.map((p) => Padding(
                                              padding: const EdgeInsets.only(bottom: 10),
                                              child: _ProductListCard(
                                                product: p,
                                                showSeller: false,
                                                canBuy: canBuy,
                                                onAdd: () => _onAddToCart(p),
                                              ),
                                            )),
                                      ],
                                    ),
                            ),
                            crossFadeState: expanded ? CrossFadeState.showSecond : CrossFadeState.showFirst,
                            duration: const Duration(milliseconds: 220),
                          ),
                        ],
                      ),
                    ),
                  );
                }),
            ],
          ],
        ),
      ),
    );
  }
}

class _ModeTabButton extends StatelessWidget {
  final bool active;
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _ModeTabButton({
    required this.active,
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 10),
        decoration: BoxDecoration(
          gradient: active
              ? const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [AppColors.primary, AppColors.primaryDark],
                )
              : LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Colors.white.withValues(alpha: 0.9),
                    AppColors.background,
                  ],
                ),
          borderRadius: BorderRadius.circular(13),
          border: Border.all(
            color: active ? AppColors.primary : Colors.white.withValues(alpha: 0.9),
          ),
          boxShadow: active
              ? [
                  BoxShadow(
                    color: AppColors.primary.withValues(alpha: 0.24),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ]
              : [
                  BoxShadow(
                    color: AppColors.heading.withValues(alpha: 0.04),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 16, color: active ? Colors.white : AppColors.textSecondary),
            const SizedBox(width: 6),
            Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: active ? Colors.white : AppColors.heading,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProductListCard extends StatelessWidget {
  final Map<String, dynamic> product;
  final bool showSeller;
  final bool canBuy;
  final VoidCallback onAdd;

  const _ProductListCard({
    required this.product,
    required this.showSeller,
    required this.canBuy,
    required this.onAdd,
  });

  @override
  Widget build(BuildContext context) {
    final stock = (product['stock'] as num?)?.toInt() ?? 0;
    final unit = product['unit']?.toString() ?? 'pot';
    final sellerName = product['seller']?['store_name']?.toString();

    return AgriCard(
      padding: const EdgeInsets.all(12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Stack(
            children: [
              AgriNetworkImage(
                urlOrPath: product['image']?.toString(),
                width: 96,
                height: 104,
                borderRadius: BorderRadius.circular(14),
                fallbackIcon: Icons.local_florist_rounded,
              ),
              if (product['greenhouse_plant'] != null)
                Positioned(
                  left: 6,
                  top: 6,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.9),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: const Text(
                      'GH',
                      style: TextStyle(color: Colors.white, fontSize: 9.5, fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    AgriStatusBadge(
                      label: product['category']?.toString() ?? 'Tanaman',
                      tone: AgriTone.green,
                    ),
                    Text(
                      'Stok: $stock $unit',
                      style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.textSecondary),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                if (showSeller && sellerName != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 2),
                    child: Text(
                      sellerName,
                      style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: AppColors.primary),
                    ),
                  ),
                Text(
                  product['name']?.toString() ?? '-',
                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.heading),
                ),
                if ((product['description']?.toString() ?? '').isNotEmpty) ...[
                  const SizedBox(height: 3),
                  Text(
                    product['description']!.toString(),
                    style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary, height: 1.35),
                  ),
                ],
                const SizedBox(height: 8),
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          AppConfig.formatRupiah(product['price'] as num?),
                          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.primary),
                        ),
                        Text(
                          'per $unit',
                          style: const TextStyle(fontSize: 10.5, color: AppColors.textSecondary),
                        ),
                      ],
                    ),
                    if (canBuy)
                      ElevatedButton.icon(
                        onPressed: stock > 0 ? onAdd : null,
                        style: ElevatedButton.styleFrom(
                          minimumSize: const Size(0, 38),
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        ),
                        icon: const Icon(Icons.add_shopping_cart_rounded, size: 15),
                        label: Text(stock > 0 ? 'Beli' : 'Habis', style: const TextStyle(fontSize: 12)),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

