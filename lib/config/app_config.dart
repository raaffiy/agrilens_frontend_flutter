import 'package:intl/intl.dart';
import '../theme/app_theme.dart';

class CodLocation {
  final String code;
  final String label;
  final String title;
  final String description;

  const CodLocation({
    required this.code,
    required this.label,
    required this.title,
    required this.description,
  });
}

class OrderStatusMeta {
  final String label;
  final AgriTone tone;
  final int step;

  const OrderStatusMeta({
    required this.label,
    required this.tone,
    required this.step,
  });
}

class AppConfig {
  AppConfig._();

  static const String rawApiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://agrilens.sikc.my.id',
  );

  static String get apiBaseUrl => rawApiBaseUrl.endsWith('/')
      ? rawApiBaseUrl.substring(0, rawApiBaseUrl.length - 1)
      : rawApiBaseUrl;

  static const List<CodLocation> gateOptions = [
    CodLocation(
      code: 'gate_1',
      label: 'Gate 1 Telkom University',
      title: 'Gate 1 Telkom University',
      description: 'Area Gerbang 1 Telkom Univ',
    ),
    CodLocation(
      code: 'gate_2',
      label: 'Gate 2 Telkom University',
      title: 'Gate 2 Telkom University',
      description: 'Area Gerbang 2 Telkom Univ',
    ),
    CodLocation(
      code: 'gate_3',
      label: 'Gate 3 Telkom University',
      title: 'Gate 3 Telkom University',
      description: 'Area Gerbang 3 Telkom Univ',
    ),
    CodLocation(
      code: 'indomaret_podomoro',
      label: 'Indomaret Fresh Podomoro Park',
      title: 'Indomaret Fresh Podomoro Park',
      description: 'Area Indomaret Fresh Podomoro',
    ),
    CodLocation(
      code: 'alfamidi_podomoro',
      label: 'Alfamidi Super Podomoro Park',
      title: 'Alfamidi Super Podomoro Park',
      description: 'Area Alfamidi Super Podomoro',
    ),
  ];

  static CodLocation getGateMeta(String? gateCode) {
    for (final g in gateOptions) {
      if (g.code == gateCode) return g;
    }
    return CodLocation(
      code: gateCode ?? '-',
      label: gateCode ?? '-',
      title: gateCode ?? '-',
      description: '',
    );
  }

  static const Map<String, OrderStatusMeta> orderStatusMeta = {
    'pending': OrderStatusMeta(label: 'Menunggu', tone: AgriTone.amber, step: 1),
    'confirmed': OrderStatusMeta(label: 'Dikonfirmasi', tone: AgriTone.sky, step: 2),
    'preparing': OrderStatusMeta(label: 'Disiapkan', tone: AgriTone.indigo, step: 3),
    'ready_at_gate': OrderStatusMeta(label: 'Siap di Gate', tone: AgriTone.green, step: 4),
    'completed': OrderStatusMeta(label: 'Selesai COD', tone: AgriTone.green, step: 5),
    'cancelled': OrderStatusMeta(label: 'Dibatalkan', tone: AgriTone.rose, step: 0),
  };

  static OrderStatusMeta getOrderStatusMeta(String? status) {
    return orderStatusMeta[status] ??
        OrderStatusMeta(label: status ?? '-', tone: AgriTone.slate, step: 1);
  }

  static String formatRupiah(num? value) {
    final amount = (value ?? 0).toInt();
    final formatter = NumberFormat.currency(locale: 'id_ID', symbol: 'Rp', decimalDigits: 0);
    return formatter.format(amount);
  }

  static String formatDate(String? iso) {
    if (iso == null || iso.trim().isEmpty) return '-';
    final parsed = DateTime.tryParse(iso);
    if (parsed == null) return iso;
    const months = [
      'Januari', 'Februari', 'Maret', 'April', 'Mei', 'Juni',
      'Juli', 'Agustus', 'September', 'Oktober', 'November', 'Desember',
    ];
    final local = parsed.toLocal();
    return '${local.day} ${months[local.month - 1]} ${local.year}';
  }

  static String formatDateTime(String? iso) {
    if (iso == null || iso.trim().isEmpty) return '-';
    final parsed = DateTime.tryParse(iso);
    if (parsed == null) return iso;
    final local = parsed.toLocal();
    final hh = local.hour.toString().padLeft(2, '0');
    final mm = local.minute.toString().padLeft(2, '0');
    return '${formatDate(iso)}, $hh:$mm';
  }

  static String resolveAssetUrl(String? path) {
    if (path == null || path.trim().isEmpty) return '';
    final clean = path.trim();
    if (clean.startsWith('http://') || clean.startsWith('https://')) return clean;
    final normalized = clean.startsWith('/') ? clean : '/$clean';
    return '$apiBaseUrl$normalized';
  }

  static String? getYouTubeVideoId(String? url) {
    if (url == null || url.isEmpty) return null;
    try {
      final clean = url.trim();
      if (clean.contains('youtu.be/')) {
        final raw = clean.split('youtu.be/')[1].split('?').first.split('&').first.split('/').first;
        return raw.isEmpty ? null : raw;
      }
      final uri = Uri.tryParse(clean);
      if (uri == null) return null;
      if (clean.contains('youtube.com/watch')) {
        final v = uri.queryParameters['v'];
        return (v != null && v.isNotEmpty) ? v : null;
      }
      if (clean.contains('youtube.com/shorts/') || clean.contains('youtube.com/embed/')) {
        final segments = uri.pathSegments;
        final idx = segments.indexWhere((s) => s == 'shorts' || s == 'embed');
        if (idx >= 0 && idx + 1 < segments.length && segments[idx + 1].isNotEmpty) {
          return segments[idx + 1];
        }
      }
    } catch (_) {
      return null;
    }
    return null;
  }

  static String getYouTubeThumbnail(String? url) {
    final id = getYouTubeVideoId(url);
    return id != null ? 'https://img.youtube.com/vi/$id/hqdefault.jpg' : '';
  }
}

