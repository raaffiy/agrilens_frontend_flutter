import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../config/app_config.dart';
import '../../state/app_state.dart';
import '../../theme/app_theme.dart';
import '../../widgets/agri_widgets.dart';

class SellerOrdersScreen extends StatefulWidget {
  const SellerOrdersScreen({super.key});

  @override
  State<SellerOrdersScreen> createState() => _SellerOrdersScreenState();
}

class _SellerOrdersScreenState extends State<SellerOrdersScreen> {
  List<Map<String, dynamic>> _orders = [];
  bool _loading = true;
  String _gateFilter = '';

  static const Map<String, (String nextStatus, String label)> _nextActions = {
    'pending': ('confirmed', 'Konfirmasi Pesanan'),
    'confirmed': ('preparing', 'Siapkan Tanaman'),
    'preparing': ('ready_at_gate', 'Tandai Siap di Gate'),
    'ready_at_gate': ('completed', 'Selesai & Terima COD'),
  };

  @override
  void initState() {
    super.initState();
    _loadOrders();
  }

  Future<void> _loadOrders() async {
    final app = context.read<AppState>();
    setState(() => _loading = true);
    try {
      final qs = _gateFilter.isNotEmpty ? '?gate_code=$_gateFilter' : '';
      final res = await app.api.get('/api/seller/orders$qs');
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

  Future<void> _updateStatus(int orderId, String nextStatus) async {
    try {
      final res = await context.read<AppState>().api.patchJson(
        '/api/seller/orders/$orderId/status',
        {'status': nextStatus},
      );
      if (!mounted) return;
      if (res?['order'] is Map) {
        final updated = Map<String, dynamic>.from(res['order'] as Map);
        setState(() {
          _orders = _orders.map((o) => o['id'] == updated['id'] ? updated : o).toList();
        });
      }
      showAgriToast(context, 'Status: ${AppConfig.getOrderStatusMeta(nextStatus).label}');
    } catch (e) {
      if (mounted) showAgriToast(context, e.toString(), tone: AgriTone.rose);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const AgriGlassAppBar(title: 'Pesanan COD'),
      body: RefreshIndicator(
        color: AppColors.primary,
        onRefresh: _loadOrders,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
          children: [
            AgriFilterChips<String>(
              value: _gateFilter,
              onChanged: (v) {
                setState(() => _gateFilter = v);
                _loadOrders();
              },
              options: [
                const AgriFilterOption(value: '', label: 'Semua Lokasi'),
                ...AppConfig.gateOptions.map(
                  (g) => AgriFilterOption(value: g.code, label: g.label, icon: Icons.location_on_outlined),
                ),
              ],
            ),
            const SizedBox(height: 14),
            if (_loading) ...[
              const AgriSkeletonBox(height: 160),
              const SizedBox(height: 12),
              const AgriSkeletonBox(height: 160),
            ] else if (_orders.isEmpty)
              const AgriEmptyState(
                icon: Icons.assignment_outlined,
                title: 'Belum ada pesanan masuk',
                description: 'Pesanan COD pada lokasi pilihan akan tampil di sini.',
              )
            else
              ..._orders.map((order) {
                final status = order['status']?.toString() ?? 'pending';
                final meta = AppConfig.getOrderStatusMeta(status);
                final gate = AppConfig.getGateMeta(order['gate_code']?.toString());
                final next = _nextActions[status];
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
                          'Pembeli: ${order['buyer']?['nama'] ?? '-'} • HP: ${order['buyer_phone'] ?? order['buyer']?['phone'] ?? '-'}',
                          style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                        ),
                        if ((order['notes']?.toString() ?? '').isNotEmpty) ...[
                          const SizedBox(height: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                            decoration: BoxDecoration(
                              color: AppColors.amberBg,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: AppColors.amberBorder),
                            ),
                            child: Text(
                              'Catatan: "${order['notes']}"',
                              style: const TextStyle(fontSize: 11.5, color: AppColors.amberText),
                            ),
                          ),
                        ],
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
                                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.amberText),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        AgriOrderStepper(status: status),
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
                                      'COD • ${order['payment_status'] == 'paid' ? 'Lunas' : 'Tagih COD'}',
                                      style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: AppColors.primary),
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
                        if (!['completed', 'cancelled'].contains(status)) ...[
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              OutlinedButton.icon(
                                onPressed: () => _updateStatus((order['id'] as num).toInt(), 'cancelled'),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: AppColors.roseText,
                                  side: const BorderSide(color: AppColors.roseBorder),
                                ),
                                icon: const Icon(Icons.cancel_outlined, size: 17),
                                label: const Text('Batal'),
                              ),
                              const SizedBox(width: 10),
                              if (next != null)
                                Expanded(
                                  child: ElevatedButton.icon(
                                    onPressed: () => _updateStatus((order['id'] as num).toInt(), next.$1),
                                    icon: const Icon(Icons.check_circle_outline, size: 17),
                                    label: FittedBox(fit: BoxFit.scaleDown, child: Text(next.$2)),
                                  ),
                                ),
                            ],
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

