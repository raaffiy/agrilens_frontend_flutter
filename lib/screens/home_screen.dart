import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/agri_widgets.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();

    return Scaffold(
      appBar: AgriGlassAppBar(
        titleWidget: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: AppColors.primary,
                borderRadius: BorderRadius.circular(11),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.primary.withValues(alpha: 0.28),
                    blurRadius: 10,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: const Icon(Icons.eco_rounded, color: Colors.white, size: 20),
            ),
            const SizedBox(width: 10),
            RichText(
              text: const TextSpan(
                style: TextStyle(fontSize: 19, fontWeight: FontWeight.w700, color: AppColors.heading),
                children: [
                  TextSpan(text: 'Agri'),
                  TextSpan(text: 'Lens', style: TextStyle(color: AppColors.primary)),
                ],
              ),
            ),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 14),
            child: InkWell(
              onTap: () => app.setNavIndex(4),
              borderRadius: BorderRadius.circular(999),
              child: AgriStatusBadge(
                label: app.isLoggedIn ? (app.user?['nama']?.toString() ?? 'Akun') : 'Masuk',
                tone: app.isLoggedIn ? AgriTone.green : AgriTone.slate,
                icon: app.isLoggedIn ? Icons.verified_user_outlined : Icons.login_rounded,
              ),
            ),
          ),
        ],
      ),
      body: RefreshIndicator(
        color: AppColors.primary,
        onRefresh: () => app.refreshMe(),
        child: ListView(
          padding: EdgeInsets.fromLTRB(16, 16, 16, AgriLayout.bottomNavInset(context)),
          children: [
            // Hero Card
            AgriCard(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const AgriStatusBadge(
                    label: 'Beroperasi di kawasan Telkom University & sekitarnya',
                    tone: AgriTone.green,
                    icon: Icons.location_on_outlined,
                  ),
                  const SizedBox(height: 14),
                  RichText(
                    text: const TextSpan(
                      style: TextStyle(
                        fontSize: 23,
                        height: 1.25,
                        fontWeight: FontWeight.w700,
                        color: AppColors.heading,
                      ),
                      children: [
                        TextSpan(text: 'Kelola Greenhouse Cerdas, Diagnosa Tanaman, hingga Panen ke '),
                        TextSpan(text: 'Marketplace', style: TextStyle(color: AppColors.primary)),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'Platform terpadu untuk memantau pertumbuhan & lingkungan greenhouse secara terstruktur (siap IoT), menganalisis kesehatan tanaman dengan AI Camera, dan menyalurkan hasil budidaya langsung melalui titik temu COD area Telkom University.',
                    style: TextStyle(fontSize: 13, height: 1.55, color: AppColors.textSecondary),
                  ),
                  const SizedBox(height: 16),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: Stack(
                      children: [
                        Image.asset(
                          'assets/images/latarbelakang.jpeg',
                          height: 185,
                          width: double.infinity,
                          fit: BoxFit.cover,
                        ),
                        Positioned(
                          left: 10,
                          right: 10,
                          bottom: 10,
                          child: AgriGlassContainer(
                            borderRadius: BorderRadius.circular(16),
                            blurSigma: 16,
                            opacity: 0.80,
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                            child: Row(
                              children: [
                                Container(
                                  width: 34,
                                  height: 34,
                                  decoration: BoxDecoration(
                                    color: AppColors.primarySoft,
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(color: Colors.white.withValues(alpha: 0.9)),
                                  ),
                                  child: const Icon(Icons.check_circle_outline, color: AppColors.primary, size: 18),
                                ),
                                const SizedBox(width: 10),
                                const Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Monitoring Siap-IoT & COD Telkom Univ',
                                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.heading),
                                      ),
                                      Text(
                                        'Terintegrasi dari kebun hingga pembeli',
                                        style: TextStyle(fontSize: 10.5, color: AppColors.textSecondary),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: () => app.setNavIndex(4),
                          icon: const Icon(Icons.arrow_forward_rounded, size: 18),
                          label: Text(app.isLoggedIn ? 'Workspace' : 'Mulai Sekarang'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => app.setNavIndex(2),
                          icon: const Icon(Icons.camera_alt_outlined, size: 18, color: AppColors.primary),
                          label: const Text('AI Camera'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: () => app.setNavIndex(1),
                      icon: const Icon(Icons.storefront_outlined, size: 18, color: AppColors.primary),
                      label: const Text('Jelajahi Plant Marketplace'),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // 3 Pillars
            const Text(
              'Fitur Utama Ekosistem',
              style: TextStyle(fontSize: 16.5, fontWeight: FontWeight.w700, color: AppColors.heading),
            ),
            const SizedBox(height: 10),
            _FeatureTile(
              icon: Icons.park_outlined,
              tone: AgriTone.green,
              title: 'Greenhouse Management System',
              desc: 'Catat pertumbuhan tanaman, pantau suhu/kelembapan/pH (manual & siap sensor IoT), kelola jadwal perawatan, dan catat panen.',
              onTap: () => app.setNavIndex(4),
            ),
            const SizedBox(height: 10),
            _FeatureTile(
              icon: Icons.biotech_outlined,
              tone: AgriTone.teal,
              title: 'AI Camera & Analisis Tanah',
              desc: 'Identifikasi tanaman, gejala penyakit & nutrisi lewat kamera/foto, serta rekomendasi tanaman dari input manual karakteristik tanah.',
              onTap: () => app.setNavIndex(2),
            ),
            const SizedBox(height: 10),
            _FeatureTile(
              icon: Icons.location_on_outlined,
              tone: AgriTone.sky,
              title: 'Plant Marketplace Kawasan Telkom Univ',
              desc: 'Publikasikan hasil panen greenhouse ke katalog toko. Buyer memilih titik temu COD sekitar Telkom University & Podomoro Park.',
              onTap: () => app.setNavIndex(1),
            ),

            const SizedBox(height: 18),

            // Latar Belakang
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.primarySoft.withValues(alpha: 0.45),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: AppColors.primarySoftBorder),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const AgriStatusBadge(label: 'Tentang Platform', tone: AgriTone.green),
                  const SizedBox(height: 10),
                  const Text(
                    'Latar Belakang AgriLens',
                    style: TextStyle(fontSize: 17.5, fontWeight: FontWeight.w700, color: AppColors.heading),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'AgriLens lahir untuk menghadirkan sistem monitoring budidaya greenhouse yang rapi, edukatif, dan terhubung langsung dengan pasar lokal di kawasan Telkom University.',
                    style: TextStyle(fontSize: 12.5, height: 1.5, color: AppColors.textSecondary),
                  ),
                  const SizedBox(height: 12),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: Image.asset(
                      'assets/images/latarbelakang2.jpeg',
                      height: 155,
                      width: double.infinity,
                      fit: BoxFit.cover,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 18),

            const Text(
              'Manfaat AgriLens',
              style: TextStyle(fontSize: 16.5, fontWeight: FontWeight.w700, color: AppColors.heading),
            ),
            const SizedBox(height: 10),
            const IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: _BenefitCard(
                      icon: Icons.menu_book_outlined,
                      title: 'Edukasi Terarah',
                      desc: 'Modul tanam, pupuk & jadwal perawatan otomatis.',
                    ),
                  ),
                  SizedBox(width: 10),
                  Expanded(
                    child: _BenefitCard(
                      icon: Icons.sensors_outlined,
                      title: 'Data Siap IoT',
                      desc: 'Catat suhu, kelembapan & pH siap integrasi sensor.',
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            const IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: _BenefitCard(
                      icon: Icons.verified_user_outlined,
                      title: 'COD Aman Telkom',
                      desc: '5 titik temu sekitar Telkom Univ & Podomoro Park.',
                    ),
                  ),
                  SizedBox(width: 10),
                  Expanded(
                    child: _BenefitCard(
                      icon: Icons.trending_up_rounded,
                      title: 'Panen ke Katalog',
                      desc: 'Riwayat panen terhubung ke stok marketplace.',
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 14),
            AgriCard(
              onTap: () => app.setNavIndex(3),
              padding: const EdgeInsets.all(15),
              color: AppColors.primary,
              borderColor: AppColors.primary,
              child: const Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Modul, Berita & Forum Diskusi',
                          style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w700),
                        ),
                        SizedBox(height: 4),
                        Text(
                          'Pelajari teknik budidaya greenhouse atau tanyakan langsung di komunitas.',
                          style: TextStyle(color: Color(0xFFDCEBDD), fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(width: 10),
                  Icon(Icons.arrow_forward_ios_rounded, color: Colors.white, size: 17),
                ],
              ),
            ),

            const SizedBox(height: 14),
            const Center(
              child: Text(
                'Beroperasi di kawasan Telkom University & Podomoro Park\n© AgriLens — Modern Natural Agritech',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 11, color: AppColors.textSecondary, height: 1.45),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FeatureTile extends StatelessWidget {
  final IconData icon;
  final AgriTone tone;
  final String title;
  final String desc;
  final VoidCallback onTap;

  const _FeatureTile({
    required this.icon,
    required this.tone,
    required this.title,
    required this.desc,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final (bg, fg, _) = toneColors(tone);
    return AgriCard(
      onTap: onTap,
      padding: const EdgeInsets.all(16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, color: fg, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700, color: AppColors.heading),
                ),
                const SizedBox(height: 4),
                Text(
                  desc,
                  style: const TextStyle(fontSize: 12, height: 1.45, color: AppColors.textSecondary),
                ),
              ],
            ),
          ),
          const Icon(Icons.chevron_right_rounded, color: AppColors.textSecondary),
        ],
      ),
    );
  }
}

class _BenefitCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String desc;

  const _BenefitCard({required this.icon, required this.title, required this.desc});

  @override
  Widget build(BuildContext context) {
    return AgriCard(
      padding: const EdgeInsets.all(13),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: AppColors.primarySoft,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: AppColors.primary, size: 19),
          ),
          const SizedBox(height: 10),
          Text(
            title,
            style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: AppColors.heading),
          ),
          const SizedBox(height: 3),
          Text(
            desc,
            style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary, height: 1.35),
          ),
        ],
      ),
    );
  }
}

