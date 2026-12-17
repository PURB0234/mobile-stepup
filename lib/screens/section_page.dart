import 'package:flutter/material.dart';

const _green = Color(0xFF176B4D);
const _ink = Color(0xFF17251E);
const _muted = Color(0xFF718078);

enum StepUpSection { rewards, challenges, social }

class SectionPage extends StatelessWidget {
  const SectionPage({super.key, required this.section, required this.onLogout});

  final StepUpSection section;
  final Future<void> Function() onLogout;

  @override
  Widget build(BuildContext context) {
    final config = _config;
    return Scaffold(
      backgroundColor: const Color(0xFFF6F8F6),
      appBar: AppBar(
        backgroundColor: const Color(0xFFF6F8F6),
        surfaceTintColor: Colors.transparent,
        title: Text(config.title),
        titleTextStyle: const TextStyle(
          color: _ink,
          fontSize: 21,
          fontWeight: FontWeight.w800,
        ),
        centerTitle: false,
        actions: [IconButton(tooltip: 'Keluar', onPressed: onLogout, icon: const Icon(Icons.logout_rounded))],
      ),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [_green, Color(0xFF104B38)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(23),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(config.icon, color: Colors.white, size: 25),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    config.headline,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 21,
                      height: 1.25,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 7),
                  Text(
                    config.description,
                    style: const TextStyle(
                      color: Color(0xFFD8E9DF),
                      fontSize: 12,
                      height: 1.5,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 25),
            Text(
              config.listTitle,
              style: const TextStyle(
                color: _ink,
                fontSize: 18,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 5),
            const Text(
              'Konten akan ditampilkan di bagian ini.',
              style: TextStyle(color: _muted, fontSize: 12),
            ),
            const SizedBox(height: 14),
            ...config.sections.map(
              (item) => Padding(
                padding: const EdgeInsets.only(bottom: 11),
                child: _TemplateCard(
                  icon: item.icon,
                  title: item.title,
                  subtitle: item.subtitle,
                  tag: item.tag,
                ),
              ),
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(15),
                border: Border.all(color: const Color(0xFFE9EEEA)),
              ),
              child: const Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.info_outline_rounded, color: _green, size: 18),
                  SizedBox(width: 9),
                  Expanded(
                    child: Text(
                      'Ini masih template navigasi. Data dan aksi pada halaman ini belum dihubungkan ke API Laravel.',
                      style: TextStyle(
                        color: _muted,
                        fontSize: 11,
                        height: 1.5,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  _SectionConfig get _config {
    switch (section) {
      case StepUpSection.rewards:
        return _SectionConfig(
          title: 'Reward',
          headline: 'Poin langkahmu punya banyak manfaat.',
          description: 'Jelajahi hadiah dan penawaran yang bisa ditukar menggunakan Step Points.',
          listTitle: 'Daftar reward',
          icon: Icons.card_giftcard_rounded,
          sections: const [
            _SectionItem(Icons.local_cafe_rounded, 'Voucher makanan & minuman', 'Tukar poin dengan voucher merchant.', 'VOUCHER'),
            _SectionItem(Icons.shopping_bag_rounded, 'Diskon produk', 'Penawaran menarik dari merchant.', 'DISKON'),
            _SectionItem(Icons.history_rounded, 'Riwayat penukaran', 'Lihat reward yang pernah kamu tukarkan.', 'RIWAYAT'),
          ],
        );
      case StepUpSection.challenges:
        return _SectionConfig(
          title: 'Challenge',
          headline: 'Tantang dirimu untuk lebih aktif.',
          description: 'Ikuti target aktivitas, kumpulkan progres, dan raih poin tambahan.',
          listTitle: 'Jelajahi tantangan',
          icon: Icons.flag_rounded,
          sections: const [
            _SectionItem(Icons.today_rounded, 'Tantangan harian', 'Target sederhana yang bisa dicapai setiap hari.', 'HARIAN'),
            _SectionItem(Icons.calendar_month_rounded, 'Tantangan mingguan', 'Bangun konsistensi langkah selama seminggu.', 'MINGGUAN'),
            _SectionItem(Icons.emoji_events_rounded, 'Tantangan komunitas', 'Capai target bersama pengguna lain.', 'KOMUNITAS'),
          ],
        );
      case StepUpSection.social:
        return _SectionConfig(
          title: 'Social',
          headline: 'Bergerak lebih seru bersama komunitas.',
          description: 'Bagikan progres, temukan teman seperjalanan, dan saling menyemangati.',
          listTitle: 'Ruang komunitas',
          icon: Icons.groups_rounded,
          sections: const [
            _SectionItem(Icons.dynamic_feed_rounded, 'Community feed', 'Lihat dan bagikan aktivitas komunitas.', 'FEED'),
            _SectionItem(Icons.people_alt_rounded, 'Teman', 'Temukan pengguna dan ikuti progres mereka.', 'TEMAN'),
            _SectionItem(Icons.leaderboard_rounded, 'Leaderboard', 'Lihat peringkat dan pencapaian pengguna.', 'PERINGKAT'),
          ],
        );
    }
  }
}

class _SectionConfig {
  const _SectionConfig({
    required this.title,
    required this.headline,
    required this.description,
    required this.listTitle,
    required this.icon,
    required this.sections,
  });

  final String title;
  final String headline;
  final String description;
  final String listTitle;
  final IconData icon;
  final List<_SectionItem> sections;
}

class _SectionItem {
  const _SectionItem(this.icon, this.title, this.subtitle, this.tag);

  final IconData icon;
  final String title;
  final String subtitle;
  final String tag;
}

class _TemplateCard extends StatelessWidget {
  const _TemplateCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.tag,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final String tag;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: const Color(0xFFE9EEEA)),
      ),
      child: Row(
        children: [
          Container(
            width: 43,
            height: 43,
            decoration: BoxDecoration(
              color: const Color(0xFFE8F4ED),
              borderRadius: BorderRadius.circular(13),
            ),
            child: Icon(icon, color: _green, size: 21),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: _ink,
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: const TextStyle(color: _muted, fontSize: 11),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            tag,
            style: const TextStyle(
              color: _green,
              fontSize: 9,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.5,
            ),
          ),
        ],
      ),
    );
  }
}
