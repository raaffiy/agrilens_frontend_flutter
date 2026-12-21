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

    showAgriFormSheet(
      context,
      title: 'Verifikasi Pengajuan Seller',
      subtitle: 'Tinjau data pemilik & toko sebelum menyetujui akses Seller',
      builder: (sheetCtx) => StatefulBuilder(
        builder: (_, setModalState) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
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
                labelText: 'Alasan Penolakan (Wajib jika menolak)',
                hintText: 'Mis. Logo toko kurang jelas atau alamat belum lengkap...',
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
                              showAgriToast(context, 'Alasan penolakan wajib diisi.', tone: AgriTone.amber);
                              return;
                            }
                            setModalState(() => verifying = true);
                            try {
                              final res = await context.read<AppState>().api.patchJson(
                                '/api/admin/users/${target['id']}/verify-seller',
                                {'status': 'rejected', 'rejection_reason': reasonCtrl.text.trim()},
                              );
                              if (!sheetCtx.mounted) return;
                              Navigator.of(sheetCtx).pop();
                              if (res?['user'] is Map && mounted) {
                                final updated = Map<String, dynamic>.from(res['user'] as Map);
                                setState(() {
                                  _users = _users.map((u) => u['id'] == updated['id'] ? updated : u).toList();
                                });
                                showAgriToast(context, 'Pengajuan Seller ditolak.', tone: AgriTone.sky);
                              }
                            } catch (e) {
                              if (mounted) showAgriToast(context, e.toString(), tone: AgriTone.rose);
                              setModalState(() => verifying = false);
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
                            setModalState(() => verifying = true);
                            try {
                              final res = await context.read<AppState>().api.patchJson(
                                '/api/admin/users/${target['id']}/verify-seller',
                                {'status': 'approved'},
                              );
                              if (!sheetCtx.mounted) return;
                              Navigator.of(sheetCtx).pop();
                              if (res?['user'] is Map && mounted) {
                                final updated = Map<String, dynamic>.from(res['user'] as Map);
                                setState(() {
                                  _users = _users.map((u) => u['id'] == updated['id'] ? updated : u).toList();
                                });
                                showAgriToast(context, 'Pengajuan Seller disetujui!');
                              }
                            } catch (e) {
                              if (mounted) showAgriToast(context, e.toString(), tone: AgriTone.rose);
                              setModalState(() => verifying = false);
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
      appBar: const AgriGlassAppBar(title: 'Manajemen Pengguna'),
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
                        Row(
                          children: [
                            SizedBox(
                              width: 110,
                              child: DropdownButtonFormField<String>(
                                initialValue: u['role']?.toString() ?? 'buyer',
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
                            const Spacer(),
                            if (u['role'] == 'seller' && sp != null) ...[
                              ElevatedButton(
                                onPressed: () => _openVerifySellerSheet(u),
                                style: ElevatedButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                                ),
                                child: Text(
                                  verStatus == 'pending' ? 'Verifikasi' : 'Detail Toko',
                                  style: const TextStyle(fontSize: 11.5),
                                ),
                              ),
                              const SizedBox(width: 6),
                            ],
                            OutlinedButton(
                              onPressed: isSelf
                                  ? null
                                  : () => _updateUser((u['id'] as num).toInt(), {'is_active': !active}),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: active ? AppColors.roseText : AppColors.primary,
                                side: BorderSide(color: active ? AppColors.roseBorder : AppColors.primarySoftBorder),
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                              ),
                              child: Text(active ? 'Nonaktifkan' : 'Aktifkan', style: const TextStyle(fontSize: 11.5)),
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
                      OutlinedButton(
                        onPressed: currentPage > 1
                            ? () {
                                _page = currentPage - 1;
                                _loadUsers();
                              }
                            : null,
                        child: const Text('Sebelumnya'),
                      ),
                      Text(
                        'Hal $currentPage / $lastPage',
                        style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: AppColors.textSecondary),
                      ),
                      OutlinedButton(
                        onPressed: currentPage < lastPage
                            ? () {
                                _page = currentPage + 1;
                                _loadUsers();
                              }
                            : null,
                        child: const Text('Berikutnya'),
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

