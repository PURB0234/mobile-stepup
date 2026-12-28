import 'package:flutter/material.dart';

import '../models/user.dart';
import '../services/api_service.dart';
import '../services/reward_service.dart';
import 'reward_page.dart';
import 'challenge_page.dart';
import 'section_page.dart';

const _green = Color(0xFF176B4D);
const _darkGreen = Color(0xFF104B38);
const _mint = Color(0xFFE8F4ED);
const _ink = Color(0xFF17251E);
const _muted = Color(0xFF718078);

class HomePage extends StatefulWidget {
  const HomePage({
    super.key,
    required this.user,
    required this.onLogout,
    required this.api,
  });

  final AppUser user;
  final Future<void> Function() onLogout;
  final ApiService api;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  bool _loggingOut = false;
  int _selectedIndex = 0;
  late int _points;

  @override
  void initState() {
    super.initState();
    _points = widget.user.points;
  }

  void _onPointsChanged(int value) {
    setState(() => _points = value);
  }

  Future<void> _logout() async {
    setState(() => _loggingOut = true);
    try {
      await widget.onLogout();
    } finally {
      if (mounted) setState(() => _loggingOut = false);
    }
  }

  String get _firstName {
    final name = widget.user.name.trim();
    if (name.isEmpty) return 'Teman';
    return name.split(RegExp(r'\s+')).first;
  }

  @override
  Widget build(BuildContext context) {
    final user = widget.user;
    return Scaffold(
      backgroundColor: const Color(0xFFF6F8F6),
      body: IndexedStack(
        index: _selectedIndex,
        children: [
          SafeArea(
        bottom: false,
        child: CustomScrollView(
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
              sliver: SliverList(
                delegate: SliverChildListDelegate([
                  _buildTopBar(),
                  const SizedBox(height: 26),
                  Text(
                    'Halo, $_firstName 👋',
                    style: const TextStyle(
                      color: _ink,
                      fontSize: 27,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.7,
                    ),
                  ),
                  const SizedBox(height: 5),
                  const Text(
                    'Satu langkah kecil, progres besar.',
                    style: TextStyle(color: _muted, fontSize: 14),
                  ),
                  const SizedBox(height: 22),
                  _buildPointsCard(_points),
                  const SizedBox(height: 26),
                  const _SectionHeading(
                    title: 'Aktivitas hari ini',
                    subtitle: 'Pantau perjalanan aktifmu',
                  ),
                  const SizedBox(height: 13),
                  _buildActivityCard(),
                  const SizedBox(height: 26),
                  const _SectionHeading(
                    title: 'Jelajahi StepUp',
                    subtitle: 'Lebih banyak alasan untuk terus bergerak',
                  ),
                  const SizedBox(height: 13),
                  _buildFeatureGrid(),
                  const SizedBox(height: 26),
                  _buildProfileCard(user),
                  const SizedBox(height: 20),
                  const Center(
                    child: Text(
                      'WALK  •  EARN  •  REDEEM',
                      style: TextStyle(
                        color: Color(0xFF9AA79F),
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 2,
                      ),
                    ),
                  ),
                ]),
              ),
            ),
          ],
        ),
      ),
          RewardPage(service: RewardService(widget.api), points: _points, userId: user.id, onPointsChanged: _onPointsChanged, onLogout: _logout, isAdmin: (user.role ?? '').toLowerCase() == 'admin'),
          ChallengePage(api: widget.api, userId: user.id, onPointsChanged: _onPointsChanged, onLogout: _logout),
          SectionPage(section: StepUpSection.social, onLogout: _logout),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (index) {
          setState(() => _selectedIndex = index);
        },
        backgroundColor: Colors.white,
        indicatorColor: _mint,
        elevation: 8,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.card_giftcard_outlined),
            selectedIcon: Icon(Icons.card_giftcard_rounded),
            label: 'Reward',
          ),
          NavigationDestination(
            icon: Icon(Icons.flag_outlined),
            selectedIcon: Icon(Icons.flag_rounded),
            label: 'Challenge',
          ),
          NavigationDestination(
            icon: Icon(Icons.groups_outlined),
            selectedIcon: Icon(Icons.groups_rounded),
            label: 'Social',
          ),
        ],
      ),
    );
  }

  Widget _buildTopBar() {
    return Row(
      children: [
        Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: _mint,
            borderRadius: BorderRadius.circular(14),
          ),
          child: const Icon(Icons.directions_walk_rounded, color: _green, size: 25),
        ),
        const SizedBox(width: 10),
        const Text(
          'StepUp',
          style: TextStyle(
            color: _darkGreen,
            fontSize: 21,
            fontWeight: FontWeight.w900,
            letterSpacing: -0.6,
          ),
        ),
        const Spacer(),
        IconButton(
          tooltip: 'Keluar',
          onPressed: _loggingOut ? null : _logout,
          style: IconButton.styleFrom(
            backgroundColor: Colors.white,
            foregroundColor: _ink,
            fixedSize: const Size(42, 42),
          ),
          icon: _loggingOut
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.logout_rounded, size: 20),
        ),
      ],
    );
  }

  Widget _buildPointsCard(int points) {
    return Container(
      padding: const EdgeInsets.all(21),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [_green, _darkGreen],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(25),
        boxShadow: [
          BoxShadow(
            color: _green.withValues(alpha: 0.18),
            blurRadius: 22,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'TOTAL POIN KAMU',
                  style: TextStyle(
                    color: Color(0xFFD3E8DB),
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.4,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.13),
                  borderRadius: BorderRadius.circular(30),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.stars_rounded, color: Color(0xFFFFD66B), size: 16),
                    SizedBox(width: 5),
                    Text(
                      'STEP POINTS',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 9,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.8,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 9),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                points.toString(),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 39,
                  height: 1.05,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -1.2,
                ),
              ),
              const Padding(
                padding: EdgeInsets.only(left: 8, bottom: 5),
                child: Text(
                  'poin',
                  style: TextStyle(color: Color(0xFFD3E8DB), fontSize: 14),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Container(height: 1, color: Colors.white.withValues(alpha: 0.18)),
          const SizedBox(height: 14),
          const Row(
            children: [
              Icon(Icons.card_giftcard_rounded, color: Color(0xFFFFD66B), size: 19),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Kumpulkan poin dan tukarkan dengan reward menarik.',
                  style: TextStyle(color: Colors.white, fontSize: 12, height: 1.4),
                ),
              ),
              Icon(Icons.arrow_forward_rounded, color: Colors.white, size: 18),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildActivityCard() {
    return Container(
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0xFFE9EEEA)),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: _mint,
                  borderRadius: BorderRadius.circular(13),
                ),
                child: const Icon(Icons.directions_walk_rounded, color: _green),
              ),
              const SizedBox(width: 11),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Pelacak langkah',
                      style: TextStyle(color: _ink, fontWeight: FontWeight.w800),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Hubungkan aktivitas untuk mulai menghitung',
                      style: TextStyle(color: _muted, fontSize: 11),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.lock_clock_rounded, color: _muted, size: 19),
            ],
          ),
          const SizedBox(height: 17),
          const Divider(height: 1, color: Color(0xFFEEF1EE)),
          const SizedBox(height: 14),
          const Row(
            children: [
              Expanded(child: _ActivityMetric(icon: Icons.directions_walk_rounded, label: 'Langkah')),
              _MetricDivider(),
              Expanded(child: _ActivityMetric(icon: Icons.local_fire_department_rounded, label: 'Kalori')),
              _MetricDivider(),
              Expanded(child: _ActivityMetric(icon: Icons.route_rounded, label: 'Jarak')),
            ],
          ),
          const SizedBox(height: 13),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: const Color(0xFFF5F7F5),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Text(
              'Data langkah belum tersedia. Integrasi sensor aktivitas akan ditambahkan pada tahap berikutnya.',
              textAlign: TextAlign.center,
              style: TextStyle(color: _muted, fontSize: 10, height: 1.45),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFeatureGrid() {
    return const Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _FeatureTile(
                icon: Icons.flag_rounded,
                title: 'Tantangan',
                subtitle: 'Capai target harian',
                color: Color(0xFFEAF2FF),
                iconColor: Color(0xFF4779C7),
              ),
            ),
            SizedBox(width: 12),
            Expanded(
              child: _FeatureTile(
                icon: Icons.card_giftcard_rounded,
                title: 'Reward',
                subtitle: 'Tukar poinmu',
                color: Color(0xFFFFF2E5),
                iconColor: Color(0xFFD58A35),
              ),
            ),
          ],
        ),
        SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _FeatureTile(
                icon: Icons.groups_rounded,
                title: 'Komunitas',
                subtitle: 'Bergerak bersama',
                color: Color(0xFFF2EBFF),
                iconColor: Color(0xFF8561C5),
              ),
            ),
            SizedBox(width: 12),
            Expanded(
              child: _FeatureTile(
                icon: Icons.leaderboard_rounded,
                title: 'Leaderboard',
                subtitle: 'Lihat progres teman',
                color: Color(0xFFE5F5F1),
                iconColor: Color(0xFF31927A),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildProfileCard(AppUser user) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(19),
        border: Border.all(color: const Color(0xFFE9EEEA)),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 23,
            backgroundColor: _mint,
            child: Text(
              user.name.isNotEmpty ? user.name.trim()[0].toUpperCase() : 'S',
              style: const TextStyle(color: _green, fontWeight: FontWeight.w900),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  user.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: _ink, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 3),
                Text(
                  user.email,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: _muted, fontSize: 11),
                ),
              ],
            ),
          ),
          const Icon(Icons.verified_user_outlined, color: _green, size: 20),
        ],
      ),
    );
  }
}

class _SectionHeading extends StatelessWidget {
  const _SectionHeading({required this.title, required this.subtitle});

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            color: _ink,
            fontSize: 18,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.3,
          ),
        ),
        const SizedBox(height: 3),
        Text(subtitle, style: const TextStyle(color: _muted, fontSize: 12)),
      ],
    );
  }
}

class _ActivityMetric extends StatelessWidget {
  const _ActivityMetric({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Icon(icon, color: _green, size: 19),
        const SizedBox(height: 7),
        const Text(
          '--',
          style: TextStyle(color: _ink, fontSize: 18, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 2),
        Text(label, style: const TextStyle(color: _muted, fontSize: 10)),
      ],
    );
  }
}

class _MetricDivider extends StatelessWidget {
  const _MetricDivider();

  @override
  Widget build(BuildContext context) {
    return Container(width: 1, height: 39, color: const Color(0xFFEEF1EE));
  }
}

class _FeatureTile extends StatelessWidget {
  const _FeatureTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.color,
    required this.iconColor,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Color color;
  final Color iconColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 112),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(19),
        border: Border.all(color: const Color(0xFFE9EEEA)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: iconColor, size: 20),
          ),
          const SizedBox(height: 10),
          Text(
            title,
            style: const TextStyle(color: _ink, fontSize: 13, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 2),
          Text(subtitle, style: const TextStyle(color: _muted, fontSize: 10)),
        ],
      ),
    );
  }
}
