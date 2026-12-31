import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../state/app_state.dart';
import '../../theme/app_theme.dart';
import '../../widgets/agri_widgets.dart';

class AdminUsersScreen extends StatefulWidget {
  const AdminUsersScreen({super.key});

  @override
  State<AdminUsersScreen> createState() => _AdminUsersScreenState();
}

class _AdminUsersScreenState extends State<AdminUsersScreen> {
  List<Map<String, dynamic>> _users = [];
  Map<String, dynamic>? _pagination;
  bool _loading = true;
  int _page = 1;
  String _search = '';
  String _roleFilter = '';
  String _sellerStatusFilter = '';

  @override
  void initState() {
    super.initState();
    _loadUsers();
  }

  Future<void> _loadUsers() async {
    final app = context.read<AppState>();
    setState(() => _loading = true);
    try {
      final params = <String, String>{
        'per_page': '15',
        'page': '$_page',
        if (_roleFilter.isNotEmpty) 'role': _roleFilter,
        if (_sellerStatusFilter.isNotEmpty) 'seller_status': _sellerStatusFilter,
        if (_search.trim().isNotEmpty) 'search': _search.trim(),
      };
      final qs = Uri(queryParameters: params).query;
      final res = await app.api.get('/api/admin/users?$qs');
      if (!mounted) return;
      setState(() {
        _users = (res?['users'] as List? ?? []).map((e) => Map<String, dynamic>.from(e as Map)).toList();
        _pagination = res?['pagination'] is Map ? Map<String, dynamic>.from(res['pagination'] as Map) : null;
      });
    } catch (e) {
      if (mounted) showAgriToast(context, e.toString(), tone: AgriTone.rose);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _updateUser(int id, Map<String, dynamic> payload) async {
    try {
      final res = await context.read<AppState>().api.patchJson('/api/admin/users/$id', payload);
      if (!mounted) return;
      if (res?['user'] is Map) {
        final updated = Map<String, dynamic>.from(res['user'] as Map);
        setState(() {
          _users = _users.map((u) => u['id'] == updated['id'] ? updated : u).toList();
        });
      }
      showAgriToast(context, 'Data pengguna berhasil diperbarui.');
    } catch (e) {
      if (mounted) showAgriToast(context, e.toString(), tone: AgriTone.rose);
    }
  }

  void _openVerifySellerSheet(Map<String, dynamic> target) {
    final sp = target['seller_profile'] as Map? ?? {};
    final reasonCtrl = TextEditingController(text: sp['rejection_reason']?.toString() ?? '');
    bool verifying = false;
    String? sheetError;

    showAgriFormSheet(
      context,
      title: 'Verifikasi Seller',
      subtitle: 'Tinjau data pengajuan Seller',
      builder: (sheetCtx) => StatefulBuilder(
        builder: (_, setModalState) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AgriSheetErrorBanner(error: sheetError),
            Row(
              children: [
                AgriNetworkImage(
                  urlOrPath: sp['logo']?.toString(),
                  width: 64,
                  height: 64,
                  borderRadius: BorderRadius.circular(14),
                  fallbackIcon: Icons.storefront_rounded,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        sp['store_name']?.toString() ?? '-',
                        style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700, color: AppColors.heading),
                      ),
                      Text(
                        '${target['nama'] ?? '-'} • ${target['email'] ?? '-'}',
                        style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                      ),
                      Text(
                        'HP: ${target['phone'] ?? sp['phone'] ?? '-'}',
                        style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.background,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Alamat: ${sp['address'] ?? '-'}', style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 4),
                  Text('Biografi: ${sp['bio'] ?? '-'}', style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                ],
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: reasonCtrl,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Alasan Penolakan',
                hintText: 'Wajib diisi jika menolak...',
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: verifying
                        ? null
                        : () async {
                            if (reasonCtrl.text.trim().isEmpty) {
                              setModalState(() => sheetError = 'Alasan penolakan wajib diisi.');
                              return;
                            }
                            setModalState(() {
                              verifying = true;
                              sheetError = null;
                            });
                            try {
                              final res = await context.read<AppState>().api.patchJson(
                                '/api/admin/users/${target['id']}/verify-seller',
                                {'status': 'rejected', 'rejection_reason': reasonCtrl.text.trim()},
                              );
                              if (!sheetCtx.mounted) return;
                              Navigator.of(sheetCtx).pop();
                              if (res?['user'] is Map && mounted) {
                                final updated = Map<String, dynamic>.from(res['user'] as Map);
                                context.read<AppState>().notifyDataChanged();
                                setState(() {
                                  _users = _users.map((u) => u['id'] == updated['id'] ? updated : u).toList();
                                });
                                showAgriToast(context, 'Pengajuan Seller ditolak.', tone: AgriTone.sky);
                              }
                            } catch (e) {
                              setModalState(() {
                                verifying = false;
                                sheetError = e.toString();
                              });
                            }
                          },
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.roseText,
                      side: const BorderSide(color: AppColors.roseBorder),
                    ),
                    child: const Text('Tolak'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton(
                    onPressed: verifying
                        ? null
                        : () async {
                            setModalState(() {
                              verifying = true;
                              sheetError = null;
                            });
                            try {
                              final res = await context.read<AppState>().api.patchJson(
                                '/api/admin/users/${target['id']}/verify-seller',
                                {'status': 'approved'},
                              );
                              if (!sheetCtx.mounted) return;
                              Navigator.of(sheetCtx).pop();
                              if (res?['user'] is Map && mounted) {
                                final updated = Map<String, dynamic>.from(res['user'] as Map);
                                context.read<AppState>().notifyDataChanged();
                                setState(() {
                                  _users = _users.map((u) => u['id'] == updated['id'] ? updated : u).toList();
                                });
                                showAgriToast(context, 'Pengajuan Seller disetujui!');
                              }
                            } catch (e) {
                              setModalState(() {
                                verifying = false;
                                sheetError = e.toString();
                              });
                            }
                          },
                    child: Text(verifying ? 'Memproses...' : 'Setujui Seller'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final currentUserId = context.read<AppState>().user?['id'];
    final currentPage = (_pagination?['current_page'] as num?)?.toInt() ?? 1;
    final lastPage = (_pagination?['last_page'] as num?)?.toInt() ?? 1;

    return Scaffold(
      appBar: const AgriGlassAppBar(title: 'Kelola Pengguna'),
      body: RefreshIndicator(
        color: AppColors.primary,
        onRefresh: _loadUsers,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
          children: [
            AgriFilterChips<String>(
              value: _sellerStatusFilter,
              onChanged: (v) {
                setState(() {
                  _sellerStatusFilter = v;
                  if (v.isNotEmpty) _roleFilter = 'seller';
                  _page = 1;
                });
                _loadUsers();
              },
              options: const [
                AgriFilterOption(value: '', label: 'Semua'),
                AgriFilterOption(value: 'pending', label: 'Seller Pending'),
                AgriFilterOption(value: 'approved', label: 'Seller Disetujui'),
                AgriFilterOption(value: 'rejected', label: 'Seller Ditolak'),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    onChanged: (v) => _search = v,
                    onSubmitted: (_) {
                      _page = 1;
                      _loadUsers();
                    },
                    decoration: InputDecoration(
                      hintText: 'Cari nama, email, toko...',
                      suffixIcon: IconButton(
                        onPressed: () {
                          _page = 1;
                          _loadUsers();
                        },
                        icon: const Icon(Icons.search_rounded),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                SizedBox(
                  width: 115,
                  child: DropdownButtonFormField<String>(
                    initialValue: _roleFilter,
                    isExpanded: true,
                    decoration: const InputDecoration(contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 13)),
                    items: const [
                      DropdownMenuItem(value: '', child: Text('Semua', style: TextStyle(fontSize: 12))),
                      DropdownMenuItem(value: 'admin', child: Text('Admin', style: TextStyle(fontSize: 12))),
                      DropdownMenuItem(value: 'seller', child: Text('Seller', style: TextStyle(fontSize: 12))),
                      DropdownMenuItem(value: 'buyer', child: Text('Buyer', style: TextStyle(fontSize: 12))),
                    ],
                    onChanged: (v) {
                      setState(() {
                        _roleFilter = v ?? '';
                        if (_roleFilter != 'seller') _sellerStatusFilter = '';
                        _page = 1;
                      });
                      _loadUsers();
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            if (_loading) ...[
              const AgriSkeletonBox(height: 110),
              const SizedBox(height: 10),
              const AgriSkeletonBox(height: 110),
            ] else if (_users.isEmpty)
              const AgriEmptyState(
                icon: Icons.people_outline_rounded,
                title: 'Pengguna tidak ditemukan',
                description: 'Coba ubah kata kunci pencarian atau filter status.',
              )
            else ...[
              ..._users.map((u) {
                final sp = u['seller_profile'] as Map?;
                final verStatus = sp?['verification_status']?.toString();
                final isSelf = u['id'] == currentUserId;
                final active = u['is_active'] != false;

                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: AgriCard(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(u['nama']?.toString() ?? '-', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.heading)),
                                  Text(u['email']?.toString() ?? '-', style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                                  if ((u['phone']?.toString() ?? '').isNotEmpty)
                                    Text('HP: ${u['phone']}', style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary)),
                                ],
                              ),
                            ),
                            AgriStatusBadge(
                              label: active ? 'Aktif' : 'Nonaktif',
                              tone: active ? AgriTone.green : AgriTone.rose,
                            ),
                          ],
                        ),
                        if (u['role'] == 'seller' && sp != null) ...[
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  'Toko: ${sp['store_name'] ?? '-'}',
                                  style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: AppColors.primary),
                                ),
                              ),
                              AgriStatusBadge(
                                label: verStatus == 'approved'
                                    ? 'Disetujui'
                                    : verStatus == 'rejected'
                                        ? 'Ditolak'
                                        : 'Menunggu',
                                tone: verStatus == 'approved'
                                    ? AgriTone.green
                                    : verStatus == 'rejected'
                                        ? AgriTone.rose
                                        : AgriTone.amber,
                              ),
                            ],
                          ),
                        ],
                        const SizedBox(height: 10),
                        Wrap(
                          alignment: WrapAlignment.spaceBetween,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            SizedBox(
                              width: 112,
                              child: DropdownButtonFormField<String>(
                                initialValue: ['admin', 'seller', 'buyer'].contains(u['role']?.toString())
                                    ? u['role']?.toString()
                                    : 'buyer',
                                isExpanded: true,
                                decoration: const InputDecoration(
                                  contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                                ),
                                items: const [
                                  DropdownMenuItem(value: 'admin', child: Text('admin', style: TextStyle(fontSize: 12))),
                                  DropdownMenuItem(value: 'seller', child: Text('seller', style: TextStyle(fontSize: 12))),
                                  DropdownMenuItem(value: 'buyer', child: Text('buyer', style: TextStyle(fontSize: 12))),
                                ],
                                onChanged: isSelf
                                    ? null
                                    : (nextRole) {
                                        if (nextRole != null) {
                                          _updateUser((u['id'] as num).toInt(), {'role': nextRole});
                                        }
                                      },
                              ),
                            ),
                            Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              children: [
                                if (u['role'] == 'seller' && sp != null)
                                  ElevatedButton(
                                    onPressed: () => _openVerifySellerSheet(u),
                                    style: ElevatedButton.styleFrom(
                                      minimumSize: const Size(0, 38),
                                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                    ),
                                    child: Text(
                                      verStatus == 'pending' ? 'Verifikasi' : 'Detail Toko',
                                      style: const TextStyle(fontSize: 11.5),
                                    ),
                                  ),
                                OutlinedButton(
                                  onPressed: isSelf
                                      ? null
                                      : () => _updateUser((u['id'] as num).toInt(), {'is_active': !active}),
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: active ? AppColors.roseText : AppColors.primary,
                                    side: BorderSide(color: active ? AppColors.roseBorder : AppColors.primarySoftBorder),
                                    minimumSize: const Size(0, 38),
                                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                  ),
                                  child: Text(active ? 'Nonaktifkan' : 'Aktifkan', style: const TextStyle(fontSize: 11.5)),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              }),
              if (lastPage > 1)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Flexible(
                        child: OutlinedButton(
                          onPressed: currentPage > 1
                              ? () {
                                  _page = currentPage - 1;
                                  _loadUsers();
                                }
                              : null,
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                          ),
                          child: const FittedBox(fit: BoxFit.scaleDown, child: Text('Sebelumnya')),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        child: Text(
                          'Hal $currentPage / $lastPage',
                          style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: AppColors.textSecondary),
                        ),
                      ),
                      Flexible(
                        child: OutlinedButton(
                          onPressed: currentPage < lastPage
                              ? () {
                                  _page = currentPage + 1;
                                  _loadUsers();
                                }
                              : null,
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                          ),
                          child: const FittedBox(fit: BoxFit.scaleDown, child: Text('Berikutnya')),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }
}

