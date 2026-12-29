import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../config/app_config.dart';
import '../../state/app_state.dart';
import '../../theme/app_theme.dart';
import '../../widgets/agri_widgets.dart';

class BuyerOrdersScreen extends StatefulWidget {
  const BuyerOrdersScreen({super.key});

  @override
  State<BuyerOrdersScreen> createState() => _BuyerOrdersScreenState();
}

class _BuyerOrdersScreenState extends State<BuyerOrdersScreen> {
  List<Map<String, dynamic>> _orders = [];
  bool _loading = true;
  String _filterStatus = 'all';

  @override
  void initState() {
    super.initState();
    _loadOrders();
  }

  Future<void> _loadOrders() async {
    final app = context.read<AppState>();
    setState(() => _loading = true);
    try {
      final res = await app.api.get('/api/orders');
      if (!mounted) return;
      final list = (res?['orders'] as List? ?? [])
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();
      setState(() => _orders = list);
    } catch (e) {
      if (mounted) showAgriToast(context, e.toString(), tone: AgriTone.rose);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _cancelOrder(int id) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Batalkan Pesanan?'),
        content: const Text('Stok akan dikembalikan ke toko Seller.'),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('Tidak')),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.roseText),
            child: const Text('Batalkan'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    try {
      final res = await context.read<AppState>().api.patchJson('/api/orders/$id/cancel');
      if (!mounted) return;
      if (res?['order'] is Map) {
        final updated = Map<String, dynamic>.from(res['order'] as Map);
        setState(() {
          _orders = _orders.map((o) => o['id'] == updated['id'] ? updated : o).toList();
        });
      }
      showAgriToast(context, 'Pesanan berhasil dibatalkan.', tone: AgriTone.sky);
    } catch (e) {
      if (mounted) showAgriToast(context, e.toString(), tone: AgriTone.rose);
    }
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _filterStatus == 'all'
        ? _orders
        : _orders.where((o) => o['status'] == _filterStatus).toList();

    final activeCount = _orders.where((o) => !['completed', 'cancelled'].contains(o['status'])).length;
    final readyCount = _orders.where((o) => o['status'] == 'ready_at_gate').length;
    final doneCount = _orders.where((o) => o['status'] == 'completed').length;

    return Scaffold(
      appBar: const AgriGlassAppBar(title: 'Pesanan COD Saya'),
      body: RefreshIndicator(
        color: AppColors.primary,
        onRefresh: _loadOrders,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: AgriStatCard(
                    label: 'Berjalan',
                    value: '$activeCount',
                    icon: Icons.pending_actions_rounded,
                    tone: AgriTone.amber,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: AgriStatCard(
                    label: 'Siap Gate',
                    value: '$readyCount',
                    icon: Icons.location_on_outlined,
                    tone: AgriTone.green,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            AgriStatCard(
              label: 'COD Selesai',
              value: '$doneCount',
              icon: Icons.payments_outlined,
              tone: AgriTone.sky,
            ),
            const SizedBox(height: 14),
            AgriFilterChips<String>(
              value: _filterStatus,
              onChanged: (v) => setState(() => _filterStatus = v),
              options: const [
                AgriFilterOption(value: 'all', label: 'Semua'),
                AgriFilterOption(value: 'pending', label: 'Menunggu'),
                AgriFilterOption(value: 'confirmed', label: 'Dikonfirmasi'),
                AgriFilterOption(value: 'preparing', label: 'Disiapkan'),
                AgriFilterOption(value: 'ready_at_gate', label: 'Siap Gate'),
                AgriFilterOption(value: 'completed', label: 'Selesai'),
              ],
            ),
            const SizedBox(height: 14),
            if (_loading) ...[
              const AgriSkeletonBox(height: 150),
              const SizedBox(height: 12),
              const AgriSkeletonBox(height: 150),
            ] else if (filtered.isEmpty)
              const AgriEmptyState(
                icon: Icons.shopping_bag_outlined,
                title: 'Belum ada pesanan',
                description: 'Pesan tanaman di Marketplace.',
              )
            else
              ...filtered.map((order) {
                final gate = AppConfig.getGateMeta(order['gate_code']?.toString());
                final meta = AppConfig.getOrderStatusMeta(order['status']?.toString());
                final items = (order['items'] as List? ?? [])
                    .map((e) => Map<String, dynamic>.from(e as Map))
                    .toList();

                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: AgriCard(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          alignment: WrapAlignment.spaceBetween,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: 8,
                          runSpacing: 6,
                          children: [
                            Text(
                              order['order_code']?.toString() ?? '-',
                              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.heading),
                            ),
                            AgriStatusBadge(label: meta.label, tone: meta.tone),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Toko: ${order['seller']?['store_name'] ?? '-'}'
                          '${(order['seller']?['phone']?.toString() ?? '').isNotEmpty ? ' (${order['seller']['phone']})' : ''}',
                          style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(
                              child: Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: AppColors.primarySoft.withValues(alpha: 0.55),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(color: AppColors.primarySoftBorder),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      gate.label,
                                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.primary),
                                    ),
                                    if ((order['meetup_note']?.toString() ?? '').isNotEmpty)
                                      Text(
                                        order['meetup_note'].toString(),
                                        style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
                                      ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                              decoration: BoxDecoration(
                                color: AppColors.amberBg,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: AppColors.amberBorder),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text('Kode Temu', style: TextStyle(fontSize: 10, color: AppColors.amberText)),
                                  Text(
                                    order['pickup_code']?.toString() ?? '-',
                                    style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.amberText,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        AgriOrderStepper(status: order['status']?.toString() ?? 'pending'),
                        const SizedBox(height: 14),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: AppColors.background,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: Column(
                            children: [
                              ...items.map((item) => Padding(
                                    padding: const EdgeInsets.only(bottom: 4),
                                    child: Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        Expanded(
                                          child: Text(
                                            '${item['product_name']} x${item['quantity']}',
                                            style: const TextStyle(fontSize: 12.5, color: AppColors.heading),
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Text(
                                          AppConfig.formatRupiah(item['subtotal'] as num?),
                                          style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
                                        ),
                                      ],
                                    ),
                                  )),
                              const Divider(height: 14),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Expanded(
                                    child: Text(
                                      'COD • ${order['payment_status'] == 'paid' ? 'Lunas' : 'Bayar di Gate'}',
                                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.primary),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: Text(
                                      AppConfig.formatRupiah(order['total_amount'] as num?),
                                      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.primary),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        if (order['status'] == 'pending') ...[
                          const SizedBox(height: 10),
                          Align(
                            alignment: Alignment.centerRight,
                            child: OutlinedButton.icon(
                              onPressed: () => _cancelOrder((order['id'] as num).toInt()),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: AppColors.roseText,
                                side: const BorderSide(color: AppColors.roseBorder),
                              ),
                              icon: const Icon(Icons.cancel_outlined, size: 17),
                              label: const Text('Batalkan Pesanan'),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                );
              }),
          ],
        ),
      ),
    );
  }
}

