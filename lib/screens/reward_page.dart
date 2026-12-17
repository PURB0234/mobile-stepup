import 'package:flutter/material.dart';
import '../config/api_config.dart';
import '../models/redemption.dart';
import '../models/reward.dart';
import '../services/reward_service.dart';

const green = Color(0xFF176B4D);

class RewardPage extends StatefulWidget {
  const RewardPage({super.key, required this.service, required this.points, required this.userId, required this.onPointsChanged, required this.onLogout});
  final RewardService service;
  final int points, userId;
  final ValueChanged<int> onPointsChanged;
  final Future<void> Function() onLogout;
  @override
  State<RewardPage> createState() => _RewardPageState();
}

class _RewardPageState extends State<RewardPage> {
  late Future<List<Reward>> rewards;
  late Future<List<Redemption>> history;
  int points = 0, tab = 0;
  bool grid = true, busy = false;
  int? busyId;
  bool loggingOut = false;
  @override
  void initState() { super.initState(); points = widget.points; _load(); }
  void _load() { rewards = widget.service.fetchRewards(); history = widget.service.fetchHistory(widget.userId); }
  Future<void> _refreshRewards() async { final f = widget.service.fetchRewards(); setState(() => rewards = f); try { await f; } catch (_) {} }
  Future<void> _refreshHistory() async { final f = widget.service.fetchHistory(widget.userId); setState(() => history = f); try { await f; } catch (_) {} }

  Future<void> _redeem(Reward r) async {
    if (busy || r.stock < 1 || points < r.points) return;
    final yes = await showDialog<bool>(context: context, builder: (c) => AlertDialog(
      title: const Text('Konfirmasi penukaran'),
      content: Text('Tukar "' + r.name + '" dengan ' + r.points.toString() + ' poin? Sisa poin: ' + (points-r.points).toString() + '.'),
      actions: [TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Batal')), FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Ya, tukarkan'))],
    ));
    if (yes != true || !mounted) return;
    setState(() { busy = true; busyId = r.id; });
    try {
      final remaining = await widget.service.redeem(r.id);
      if (!mounted) return;
      setState(() { points = remaining; busy = false; busyId = null; rewards = widget.service.fetchRewards(); history = widget.service.fetchHistory(widget.userId); });
      widget.onPointsChanged(remaining);
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Reward berhasil ditukar!')));
    } catch (e) {
      if (!mounted) return;
      setState(() { busy = false; busyId = null; });
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  Future<void> _logout() async {
    setState(() => loggingOut = true);
    try { await widget.onLogout(); } finally { if (mounted) setState(() => loggingOut = false); }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xFFF6F8F6),
    appBar: AppBar(title: const Text('Reward'), backgroundColor: const Color(0xFFF6F8F6), actions: [IconButton(onPressed: () => setState(_load), icon: const Icon(Icons.refresh)), IconButton(tooltip: 'Keluar', onPressed: loggingOut ? null : _logout, icon: loggingOut ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.logout_rounded))]),
    body: Column(children: [
      Container(margin: const EdgeInsets.fromLTRB(18, 8, 18, 14), padding: const EdgeInsets.all(18), decoration: BoxDecoration(color: green, borderRadius: BorderRadius.circular(18)), child: Row(children: [const Expanded(child: Text('POIN KAMU', style: TextStyle(color: Colors.white))), Text(points.toString() + ' poin', style: const TextStyle(color: Colors.white, fontSize: 23, fontWeight: FontWeight.bold))])),
      Padding(padding: const EdgeInsets.symmetric(horizontal: 18), child: SegmentedButton<int>(segments: const [ButtonSegment(value: 0, label: Text('Katalog')), ButtonSegment(value: 1, label: Text('Riwayat'))], selected: {tab}, onSelectionChanged: (s) => setState(() => tab = s.first))),
      if (tab == 0) Padding(padding: const EdgeInsets.fromLTRB(18, 12, 18, 8), child: Row(children: [const Expanded(child: Text('Daftar reward', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17))), IconButton(onPressed: () => setState(() => grid = true), icon: Icon(Icons.grid_view, color: grid ? green : Colors.grey)), IconButton(onPressed: () => setState(() => grid = false), icon: Icon(Icons.view_list, color: !grid ? green : Colors.grey))])),
      Expanded(child: tab == 0 ? _catalog() : _history()),
    ]),
  );

  Widget _catalog() => FutureBuilder<List<Reward>>(future: rewards, builder: (c,s) {
    if (s.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
    if (s.hasError) return _error(s.error, _refreshRewards);
    final data = s.data ?? [];
    if (data.isEmpty) return const Center(child: Text('Belum ada reward tersedia.'));
    return RefreshIndicator(onRefresh: _refreshRewards, child: grid
      ? GridView.builder(padding: const EdgeInsets.all(14), gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2, childAspectRatio: .58, crossAxisSpacing: 12, mainAxisSpacing: 12), itemCount: data.length, itemBuilder: (c,i) => _rewardCard(data[i]))
      : ListView.separated(padding: const EdgeInsets.all(14), itemCount: data.length, separatorBuilder: (_,__) => const SizedBox(height: 10), itemBuilder: (c,i) => _rewardListCard(data[i])));
  });

  Widget _history() => FutureBuilder<List<Redemption>>(future: history, builder: (c,s) {
    if (s.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
    if (s.hasError) return _error(s.error, _refreshHistory);
    final data = s.data ?? [];
    if (data.isEmpty) return const Center(child: Text('Kamu belum pernah menukarkan reward.'));
    return RefreshIndicator(onRefresh: _refreshHistory, child: ListView.separated(padding: const EdgeInsets.all(14), itemCount: data.length, separatorBuilder: (_,__) => const SizedBox(height: 10), itemBuilder: (c,i) {
      final x = data[i];
      return Card(child: ListTile(leading: _image(x.rewardImage, 52), title: Text(x.rewardName), subtitle: Text(_date(x.redeemedAt)), trailing: Text('-' + x.pointsUsed.toString() + ' poin', style: const TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold))));
    }));
  });

  Widget _rewardCard(Reward r) => Card(clipBehavior: Clip.antiAlias, child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [Expanded(child: _image(r.image, 112)), Padding(padding: const EdgeInsets.all(9), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(r.name, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.bold)), Text(r.points.toString() + ' poin • Stok ' + r.stock.toString(), style: const TextStyle(color: green, fontSize: 11)), const SizedBox(height: 6), SizedBox(height: 34, child: FilledButton(onPressed: r.stock > 0 && points >= r.points && !busy ? () => _redeem(r) : null, child: Text(busyId == r.id ? 'Memproses...' : r.stock < 1 ? 'Stok habis' : points < r.points ? 'Poin kurang' : 'Tukar')))]))]));

  Widget _rewardListCard(Reward r) => Card(child: Padding(padding: const EdgeInsets.all(10), child: Row(children: [_image(r.image, 92), const SizedBox(width: 12), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(r.name, style: const TextStyle(fontWeight: FontWeight.bold)), Text(r.description, maxLines: 2, overflow: TextOverflow.ellipsis), Text(r.points.toString() + ' poin • Stok ' + r.stock.toString(), style: const TextStyle(color: green)), const SizedBox(height: 5), SizedBox(height: 34, child: FilledButton(onPressed: r.stock > 0 && points >= r.points && !busy ? () => _redeem(r) : null, child: Text(busyId == r.id ? 'Memproses...' : r.stock < 1 ? 'Stok habis' : points < r.points ? 'Poin kurang' : 'Tukar'))) ]))])));

  Widget _image(String? path, double size) {
    if (path == null || path.isEmpty) return Container(width: size, height: size, color: const Color(0xFFE8F4ED), child: const Icon(Icons.card_giftcard, color: green));
    final parsed = Uri.tryParse(path);
    var url = path;
    if (parsed == null || !parsed.hasScheme) { final api = Uri.parse(ApiConfig.baseUrl); var base = api.path; if (base.endsWith('/api')) base = base.substring(0, base.length-4); url = api.replace(path: base + '/uploads/' + (path.startsWith('uploads/') ? path.substring(8) : path)).toString(); }
    return Image.network(url, width: size, height: size, fit: BoxFit.cover, errorBuilder: (_,__,___) => Container(width: size, height: size, color: const Color(0xFFE8F4ED), child: const Icon(Icons.card_giftcard, color: green)));
  }

  Widget _error(Object? e, Future<void> Function() retry) => Center(child: Padding(padding: const EdgeInsets.all(24), child: Column(mainAxisSize: MainAxisSize.min, children: [Text(e.toString(), textAlign: TextAlign.center), const SizedBox(height: 10), FilledButton(onPressed: retry, child: const Text('Coba lagi'))])));
  String _date(DateTime? d) => d == null ? 'Tanggal tidak tersedia' : d.toLocal().toString().substring(0,16);
}
