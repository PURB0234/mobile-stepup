import 'package:flutter/material.dart';
import '../config/api_config.dart';
import '../models/reward.dart';
import '../services/reward_service.dart';

const _green = Color(0xFF176B4D);
const _ink = Color(0xFF17251E);
const _muted = Color(0xFF718078);
const _page = Color(0xFFF6F8F6);

enum _RewardLayout { grid, list }

class RewardPage extends StatefulWidget {
  const RewardPage({super.key, required this.service, required this.points});
  final RewardService service;
  final int points;
  @override
  State<RewardPage> createState() => _RewardPageState();
}

class _RewardPageState extends State<RewardPage> {
  late Future<List<Reward>> _rewardsFuture;
  _RewardLayout _layout = _RewardLayout.grid;

  @override
  void initState() {
    super.initState();
    _rewardsFuture = widget.service.fetchRewards();
  }

  void _reload() => setState(() => _rewardsFuture = widget.service.fetchRewards());

  Future<void> _reloadAndWait() async {
    final future = widget.service.fetchRewards();
    setState(() => _rewardsFuture = future);
    try {
      await future;
    } catch (_) {
      // FutureBuilder displays the request error in the page.
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _page,
      appBar: AppBar(
        backgroundColor: _page,
        surfaceTintColor: Colors.transparent,
        title: const Text('Reward', style: TextStyle(color: _ink, fontSize: 21, fontWeight: FontWeight.w800)),
      ),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            Padding(padding: const EdgeInsets.fromLTRB(20, 6, 20, 16), child: _pointsCard()),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 13),
              child: Row(
                children: [
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Daftar reward', style: TextStyle(color: _ink, fontSize: 18, fontWeight: FontWeight.w800)),
                        SizedBox(height: 3),
                        Text('Pilih hadiah yang ingin kamu lihat.', style: TextStyle(color: _muted, fontSize: 11)),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.all(3),
                    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: const Color(0xFFE5EBE6))),
                    child: Row(children: [
                      _layoutButton(Icons.grid_view_rounded, _layout == _RewardLayout.grid, () => setState(() => _layout = _RewardLayout.grid)),
                      _layoutButton(Icons.view_list_rounded, _layout == _RewardLayout.list, () => setState(() => _layout = _RewardLayout.list)),
                    ]),
                  ),
                ],
              ),
            ),
            Expanded(
              child: FutureBuilder<List<Reward>>(
                future: _rewardsFuture,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator(color: _green));
                  if (snapshot.hasError) return _error(snapshot.error);
                  final rewards = snapshot.data ?? const <Reward>[];
                  if (rewards.isEmpty) return _empty();
                  return RefreshIndicator(
                    color: _green,
                    onRefresh: _reloadAndWait,
                    child: _layout == _RewardLayout.grid
                      ? GridView.builder(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.fromLTRB(20, 0, 20, 26),
                          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2, crossAxisSpacing: 12, mainAxisSpacing: 12, childAspectRatio: 0.62),
                          itemCount: rewards.length,
                          itemBuilder: (context, index) => _RewardGridCard(reward: rewards[index]),
                        )
                      : ListView.separated(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.fromLTRB(20, 0, 20, 26),
                          itemCount: rewards.length,
                          separatorBuilder: (_, __) => const SizedBox(height: 12),
                          itemBuilder: (context, index) => _RewardListCard(reward: rewards[index]),
                        ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _pointsCard() => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(19),
    decoration: BoxDecoration(
      gradient: const LinearGradient(colors: [_green, Color(0xFF104B38)], begin: Alignment.topLeft, end: Alignment.bottomRight),
      borderRadius: BorderRadius.circular(22),
    ),
    child: Row(children: [
      const Expanded(child: Text('POIN KAMU', style: TextStyle(color: Color(0xFFD8E9DF), fontSize: 10, fontWeight: FontWeight.w800, letterSpacing: 1.2))),
      Text('${widget.points} poin', style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w900)),
      const SizedBox(width: 8),
      const Icon(Icons.stars_rounded, color: Color(0xFFFFD66B), size: 24),
    ]),
  );

  Widget _layoutButton(IconData icon, bool selected, VoidCallback onTap) => IconButton(
    visualDensity: VisualDensity.compact,
    constraints: const BoxConstraints.tightFor(width: 36, height: 34),
    onPressed: onTap,
    style: IconButton.styleFrom(backgroundColor: selected ? const Color(0xFFE8F4ED) : Colors.transparent, foregroundColor: selected ? _green : _muted, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(9))),
    icon: Icon(icon, size: 19),
  );

  Widget _error(Object? error) => ListView(
    physics: const AlwaysScrollableScrollPhysics(),
    padding: const EdgeInsets.all(28),
    children: [
      const SizedBox(height: 55),
      const Icon(Icons.cloud_off_rounded, color: _muted, size: 48),
      const SizedBox(height: 14),
      const Text('Reward belum bisa dimuat', textAlign: TextAlign.center, style: TextStyle(color: _ink, fontSize: 16, fontWeight: FontWeight.w800)),
      const SizedBox(height: 7),
      Text(error?.toString() ?? 'Terjadi kesalahan.', textAlign: TextAlign.center, style: const TextStyle(color: _muted, fontSize: 12)),
      const SizedBox(height: 16),
      Center(child: FilledButton.icon(onPressed: _reload, style: FilledButton.styleFrom(backgroundColor: _green), icon: const Icon(Icons.refresh_rounded), label: const Text('Coba lagi'))),
    ],
  );

  Widget _empty() => ListView(
    physics: const AlwaysScrollableScrollPhysics(),
    padding: const EdgeInsets.all(28),
    children: const [
      SizedBox(height: 65),
      Icon(Icons.card_giftcard_outlined, color: _muted, size: 48),
      SizedBox(height: 14),
      Text('Belum ada reward tersedia.', textAlign: TextAlign.center, style: TextStyle(color: _ink, fontSize: 14, fontWeight: FontWeight.w700)),
    ],
  );
}

class _RewardGridCard extends StatelessWidget {
  const _RewardGridCard({required this.reward});
  final Reward reward;

  @override
  Widget build(BuildContext context) => Container(
    clipBehavior: Clip.antiAlias,
    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(17), border: Border.all(color: const Color(0xFFE8EDE9))),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Expanded(flex: 4, child: SizedBox(width: double.infinity, child: _RewardImage(path: reward.image))),
      Expanded(
        flex: 5,
        child: Padding(
          padding: const EdgeInsets.all(11),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(reward.name, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: _ink, fontSize: 13, fontWeight: FontWeight.w800)),
            if (reward.description.isNotEmpty) ...[
              const SizedBox(height: 4),
              Expanded(child: Text(reward.description, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: _muted, fontSize: 10, height: 1.35))),
            ] else const Spacer(),
            Row(children: [
              const Icon(Icons.stars_rounded, color: Color(0xFFD69A32), size: 16),
              const SizedBox(width: 4),
              Expanded(child: Text('${reward.points} poin', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: _green, fontSize: 12, fontWeight: FontWeight.w900))),
            ]),
            const SizedBox(height: 5),
            _StockLabel(stock: reward.stock),
          ]),
        ),
      ),
    ]),
  );
}

class _RewardListCard extends StatelessWidget {
  const _RewardListCard({required this.reward});
  final Reward reward;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(11),
    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(17), border: Border.all(color: const Color(0xFFE8EDE9))),
    child: Row(children: [
      ClipRRect(borderRadius: BorderRadius.circular(12), child: SizedBox(width: 104, height: 112, child: _RewardImage(path: reward.image))),
      const SizedBox(width: 13),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(reward.name, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: _ink, fontSize: 14, fontWeight: FontWeight.w800)),
        if (reward.description.isNotEmpty) ...[
          const SizedBox(height: 5),
          Text(reward.description, maxLines: 3, overflow: TextOverflow.ellipsis, style: const TextStyle(color: _muted, fontSize: 11, height: 1.35)),
        ],
        const SizedBox(height: 9),
        Row(children: [
          const Icon(Icons.stars_rounded, color: Color(0xFFD69A32), size: 16),
          const SizedBox(width: 4),
          Text('${reward.points} poin', style: const TextStyle(color: _green, fontSize: 12, fontWeight: FontWeight.w900)),
        ]),
        const SizedBox(height: 5),
        _StockLabel(stock: reward.stock),
      ])),
    ]),
  );
}

class _StockLabel extends StatelessWidget {
  const _StockLabel({required this.stock});
  final int stock;

  @override
  Widget build(BuildContext context) {
    final available = stock > 0;
    return Row(children: [
      Icon(available ? Icons.check_circle_rounded : Icons.remove_circle_rounded, size: 13, color: available ? _green : Colors.redAccent),
      const SizedBox(width: 4),
      Text(available ? 'Stok: $stock' : 'Stok habis', style: TextStyle(color: available ? _muted : Colors.redAccent, fontSize: 10, fontWeight: FontWeight.w600)),
    ]);
  }
}

class _RewardImage extends StatelessWidget {
  const _RewardImage({required this.path});
  final String? path;

  String? get _url {
    if (path == null || path!.isEmpty) return null;
    final value = path!.trim();
    final parsed = Uri.tryParse(value);
    if (parsed != null && parsed.hasScheme) return value;
    final api = Uri.parse(ApiConfig.baseUrl);
    var basePath = api.path;
    if (basePath.endsWith('/api')) basePath = basePath.substring(0, basePath.length - 4);
    final relative = value.startsWith('uploads/') ? value : 'uploads/$value';
    return api.replace(path: '$basePath/$relative', query: null, fragment: null).toString();
  }

  @override
  Widget build(BuildContext context) {
    final url = _url;
    if (url == null) return _placeholder();
    return Image.network(url, fit: BoxFit.cover, width: double.infinity, errorBuilder: (_, __, ___) => _placeholder());
  }

  Widget _placeholder() => Container(
    color: const Color(0xFFE8F4ED),
    alignment: Alignment.center,
    child: const Icon(Icons.card_giftcard_rounded, color: _green, size: 37),
  );
}
