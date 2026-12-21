import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../config/app_config.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/agri_widgets.dart';
import 'auth_screen.dart';
import 'buyer/buyer_orders_screen.dart';

class _SellerCartGroup {
  final int sellerId;
  final String storeName;
  final List<String> supportedGates;
  final List<CartItem> items = [];
  int total = 0;

  _SellerCartGroup({
    required this.sellerId,
    required this.storeName,
    required this.supportedGates,
  });
}

class CartCheckoutScreen extends StatefulWidget {
  const CartCheckoutScreen({super.key});

  @override
  State<CartCheckoutScreen> createState() => _CartCheckoutScreenState();
}

class _CartCheckoutScreenState extends State<CartCheckoutScreen> {
  int? _selectedSellerId;
  String _gateCode = 'gate_1';
  final _meetupCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    final user = context.read<AppState>().user;
    if (user?['phone'] != null) {
      _phoneCtrl.text = user!['phone'].toString();
    }
  }

  @override
  void dispose() {
    _meetupCtrl.dispose();
    _phoneCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  List<_SellerCartGroup> _groupCart(List<CartItem> cart) {
    final map = <int, _SellerCartGroup>{};
    for (final item in cart) {
      final sellerMap = item.product['seller'] as Map?;
      final sId = (item.product['seller_id'] as num?)?.toInt() ??
          (sellerMap?['id'] as num?)?.toInt() ??
          0;
      if (!map.containsKey(sId)) {
        final rawGates = (sellerMap?['supported_gates'] as List?)?.map((e) => e.toString()).toList() ??
            AppConfig.gateOptions.map((g) => g.code).toList();
        map[sId] = _SellerCartGroup(
          sellerId: sId,
          storeName: sellerMap?['store_name']?.toString() ?? 'Toko Greenhouse',
          supportedGates: rawGates,
        );
      }
      map[sId]!.items.add(item);
      map[sId]!.total += item.subtotal;
    }
    return map.values.toList();
  }

  Future<void> _submitOrder(_SellerCartGroup group, String effectiveGate) async {
    final app = context.read<AppState>();
    if (!app.isLoggedIn) {
      showAgriToast(context, 'Silakan login terlebih dahulu untuk checkout COD.', tone: AgriTone.sky);
      Navigator.of(context).push(agriFadeRoute(const AuthScreen(redirectPopOnSuccess: true)));
      return;
    }

    if (!app.isBuyer) {
      showAgriToast(context, 'Hanya akun Buyer yang diperbolehkan checkout.', tone: AgriTone.rose);
      return;
    }

    if (_phoneCtrl.text.trim().isEmpty) {
      showAgriToast(context, 'Nomor HP / WhatsApp pembeli wajib diisi.', tone: AgriTone.amber);
      return;
    }

    setState(() => _submitting = true);
    try {
      await app.api.postJson('/api/orders', {
        'seller_id': group.sellerId,
        'gate_code': effectiveGate,
        'meetup_note': _meetupCtrl.text.trim().isEmpty ? null : _meetupCtrl.text.trim(),
        'buyer_phone': _phoneCtrl.text.trim(),
        'notes': _notesCtrl.text.trim().isEmpty ? null : _notesCtrl.text.trim(),
        'items': group.items
            .map((e) => {'product_id': e.productId, 'quantity': e.quantity})
            .toList(),
      });

      final allGroups = _groupCart(app.cart);
      if (allGroups.length <= 1) {
        await app.clearCart();
      } else {
        for (final entry in group.items) {
          await app.removeFromCart(entry.productId);
        }
      }

      if (!mounted) return;
      showAgriToast(context, 'Pesanan COD berhasil dibuat! Pantau kesiapan Seller di menu Pesanan Saya.');
      Navigator.of(context).pushReplacement(agriFadeRoute(const BuyerOrdersScreen()));
    } catch (e) {
      if (mounted) showAgriToast(context, e.toString(), tone: AgriTone.rose);
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();

    if (app.isLoggedIn && !app.isBuyer) {
      return Scaffold(
        appBar: const AgriGlassAppBar(title: 'Keranjang & Checkout'),
        body: Padding(
          padding: const EdgeInsets.all(20),
          child: Center(
            child: AgriEmptyState(
              icon: Icons.shopping_cart_outlined,
              title: 'Keranjang & Checkout Khusus Buyer',
              description:
                  'Akun Seller dan Admin tidak diperbolehkan melakukan pembelian atau checkout produk di Marketplace.',
              action: ElevatedButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Kembali'),
              ),
            ),
          ),
        ),
      );
    }

    final groups = _groupCart(app.cart);
    if (groups.isEmpty) {
      return Scaffold(
        appBar: const AgriGlassAppBar(title: 'Keranjang COD'),
        body: Padding(
          padding: const EdgeInsets.all(20),
          child: Center(
            child: AgriEmptyState(
              icon: Icons.shopping_bag_outlined,
              title: 'Keranjang Belanja Kosong',
              description:
                  'Jelajahi katalog tanaman sehat dari berbagai greenhouse dan pilih titik temu COD di kawasan Telkom University.',
              action: ElevatedButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Lihat Katalog Tanaman'),
              ),
            ),
          ),
        ),
      );
    }

    final activeGroup = groups.firstWhere(
      (g) => g.sellerId == _selectedSellerId,
      orElse: () => groups.first,
    );

    final availableGates = AppConfig.gateOptions
        .where((g) => activeGroup.supportedGates.contains(g.code))
        .toList();
    final effectiveGates = availableGates.isEmpty ? AppConfig.gateOptions : availableGates;
    final effectiveGateCode = effectiveGates.any((g) => g.code == _gateCode)
        ? _gateCode
        : effectiveGates.first.code;

    return Scaffold(
      appBar: const AgriGlassAppBar(title: 'Keranjang & Checkout COD'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 30),
        children: [
          const Text(
            'Pilih titik pertemuan langsung di kawasan Telkom University & Podomoro Park untuk serah terima tanaman dan pembayaran tunai (COD).',
            style: TextStyle(fontSize: 12.5, color: AppColors.textSecondary, height: 1.45),
          ),
          const SizedBox(height: 12),

          if (groups.length > 1) ...[
            AgriFilterChips<int>(
              value: activeGroup.sellerId,
              onChanged: (id) => setState(() => _selectedSellerId = id),
              options: groups
                  .map((g) => AgriFilterOption<int>(
                        value: g.sellerId,
                        label: '${g.storeName} (${g.items.length})',
                        icon: Icons.storefront_outlined,
                      ))
                  .toList(),
            ),
            const SizedBox(height: 14),
          ],

          // Cart items
          AgriCard(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        color: AppColors.primarySoft,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(Icons.storefront_rounded, size: 18, color: AppColors.primary),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        activeGroup.storeName,
                        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.heading),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                const Divider(),
                const SizedBox(height: 12),
                ...activeGroup.items.map((entry) {
                  return Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppColors.background,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Row(
                      children: [
                        AgriNetworkImage(
                          urlOrPath: entry.product['image']?.toString(),
                          width: 58,
                          height: 58,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                entry.product['name']?.toString() ?? '-',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: AppColors.heading),
                              ),
                              Text(
                                '${AppConfig.formatRupiah(entry.price)} / ${entry.product['unit'] ?? 'pot'}',
                                style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: AppColors.primary),
                              ),
                              Text(
                                'Stok tersisa: ${entry.stock}',
                                style: const TextStyle(fontSize: 10.5, color: AppColors.textSecondary),
                              ),
                            ],
                          ),
                        ),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            _QtyButton(
                              icon: Icons.remove,
                              onTap: () => app.updateCartQty(entry.productId, entry.quantity - 1),
                            ),
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 8),
                              child: Text(
                                '${entry.quantity}',
                                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
                              ),
                            ),
                            _QtyButton(
                              icon: Icons.add,
                              onTap: () => app.updateCartQty(entry.productId, entry.quantity + 1),
                            ),
                            IconButton(
                              onPressed: () => app.removeFromCart(entry.productId),
                              icon: const Icon(Icons.delete_outline_rounded, color: AppColors.roseText, size: 20),
                              visualDensity: VisualDensity.compact,
                            ),
                          ],
                        ),
                      ],
                    ),
                  );
                }),
              ],
            ),
          ),

          const SizedBox(height: 16),

          // Checkout Form
          AgriCard(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Detail Pertemuan & COD',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.heading),
                ),
                const SizedBox(height: 12),
                if (!app.isLoggedIn) ...[
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.amberBg,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.amberBorder),
                    ),
                    child: Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'Anda perlu login terlebih dahulu agar pesanan COD tercatat di akun Anda.',
                            style: TextStyle(fontSize: 12, color: AppColors.amberText),
                          ),
                        ),
                        const SizedBox(width: 8),
                        ElevatedButton(
                          onPressed: () => Navigator.of(context).push(
                            agriFadeRoute(const AuthScreen(redirectPopOnSuccess: true)),
                          ),
                          style: ElevatedButton.styleFrom(backgroundColor: AppColors.amberText),
                          child: const Text('Login', style: TextStyle(fontSize: 12)),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                ],
                const Text(
                  'Pilih Lokasi Pertemuan COD (Kawasan Telkom University)',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.textSecondary),
                ),
                const SizedBox(height: 8),
                ...effectiveGates.map((g) {
                  final selected = effectiveGateCode == g.code;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: InkWell(
                      onTap: () => setState(() => _gateCode = g.code),
                      borderRadius: BorderRadius.circular(14),
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: selected ? AppColors.primarySoft.withValues(alpha: 0.65) : AppColors.background,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: selected ? AppColors.primary : AppColors.border),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.location_on_rounded,
                              size: 20,
                              color: selected ? AppColors.primary : AppColors.textSecondary,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    g.label,
                                    style: const TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.heading,
                                    ),
                                  ),
                                  Text(
                                    g.description,
                                    style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
                                  ),
                                ],
                              ),
                            ),
                            if (selected)
                              const Icon(Icons.check_circle_rounded, color: AppColors.primary, size: 20),
                          ],
                        ),
                      ),
                    ),
                  );
                }),
                const SizedBox(height: 10),
                TextField(
                  controller: _phoneCtrl,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(
                    labelText: 'No. HP / WhatsApp Pembeli',
                    hintText: '0812xxxxxxxx',
                    prefixIcon: Icon(Icons.phone_outlined, size: 19),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _meetupCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Catatan Waktu Pertemuan (Opsional)',
                    hintText: 'Mis. Besok pukul 15:30 WIB',
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _notesCtrl,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Catatan Pesanan (Opsional)',
                    hintText: 'Mis. Mohon pilih bibit yang batangnya kokoh',
                  ),
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.primarySoft.withValues(alpha: 0.55),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.primarySoftBorder),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Row(
                        children: [
                          Icon(Icons.payments_outlined, color: AppColors.primary, size: 20),
                          SizedBox(width: 8),
                          Text(
                            'Total Bayar COD',
                            style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: AppColors.heading),
                          ),
                        ],
                      ),
                      Text(
                        AppConfig.formatRupiah(activeGroup.total),
                        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.primary),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _submitting ? null : () => _submitOrder(activeGroup, effectiveGateCode),
                    child: Text(_submitting ? 'Memproses Pesanan...' : 'Buat Pesanan COD'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _QtyButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _QtyButton({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        width: 26,
        height: 26,
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: AppColors.border),
        ),
        child: Icon(icon, size: 15, color: AppColors.heading),
      ),
    );
  }
}

