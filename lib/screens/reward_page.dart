import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../config/api_config.dart';
import '../models/redemption.dart';
import '../models/reward.dart';
import '../services/reward_service.dart';

const green = Color(0xFF176B4D);

class RewardPage extends StatefulWidget {
  const RewardPage({super.key, required this.service, required this.points, required this.userId, required this.onPointsChanged, required this.onLogout, this.isAdmin = false});
  final RewardService service;
  final int points, userId;
  final ValueChanged<int> onPointsChanged;
  final Future<void> Function() onLogout;
  final bool isAdmin;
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
  Future<void> _refreshRewards() async { final f = widget.service.fetchRewards(); setState(() { rewards = f; }); try { await f; } catch (_) {} }
  Future<void> _refreshHistory() async { final f = widget.service.fetchHistory(widget.userId); setState(() { history = f; }); try { await f; } catch (_) {} }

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


  Future<void> _showDetail(Reward r) async {
    try {
      final item = await widget.service.fetchReward(r.id);
      if (!mounted) return;
      await showDialog<void>(context: context, builder: (c) => AlertDialog(
        title: Text(item.name),
        content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Center(child: _image(item.image, 180)), const SizedBox(height: 12),
          Text(item.description), const SizedBox(height: 10),
          Text('${item.points} poin • Stok ${item.stock}', style: const TextStyle(color: green, fontWeight: FontWeight.bold)),
        ])),
        actions: [
          if (widget.isAdmin) TextButton(onPressed: () { Navigator.pop(c); _showRewardForm(item); }, child: const Text('Edit')),
          if (widget.isAdmin) TextButton(onPressed: () { Navigator.pop(c); _deleteReward(item); }, child: const Text('Hapus')),
          if (!widget.isAdmin) FilledButton(onPressed: item.stock > 0 && points >= item.points ? () { Navigator.pop(c); _redeem(item); } : null, child: const Text('Tukar')),
          TextButton(onPressed: () => Navigator.pop(c), child: const Text('Tutup')),
        ],
      ));
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  Future<void> _showRewardForm([Reward? item]) async {
    final key = GlobalKey<FormState>();
    final name = TextEditingController(text: item?.name ?? '');
    final desc = TextEditingController(text: item?.description ?? '');
    final cost = TextEditingController(text: item?.points.toString() ?? '');
    final stock = TextEditingController(text: item?.stock.toString() ?? '');
    final image = TextEditingController(text: item?.image ?? '');
    XFile? selectedImage;
    final picker = ImagePicker();
    final saved = await showDialog<bool>(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (c, setDialogState) => AlertDialog(
        title: Text(item == null ? 'Tambah Reward' : 'Edit Reward'),
        content: SizedBox(
          width: 420,
          child: Form(
            key: key,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: name,
                    decoration: const InputDecoration(labelText: 'Nama reward'),
                    validator: (v) => v == null || v.trim().isEmpty ? 'Wajib diisi' : null,
                  ),
                  TextFormField(
                    controller: desc,
                    minLines: 2,
                    maxLines: 4,
                    decoration: const InputDecoration(labelText: 'Deskripsi'),
                    validator: (v) => v == null || v.trim().isEmpty ? 'Wajib diisi' : null,
                  ),
                  TextFormField(
                    controller: cost,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Poin'),
                    validator: _validateNumber,
                  ),
                  TextFormField(
                    controller: stock,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Stok'),
                    validator: _validateNumber,
                  ),
                  TextFormField(
                    controller: image,
                    decoration: const InputDecoration(labelText: 'Path / URL gambar (opsional)'),
                  ),
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    onPressed: () async {
                      try {
                        final picked = await picker.pickImage(
                          source: ImageSource.gallery,
                          imageQuality: 85,
                          maxWidth: 1600,
                        );
                        if (picked != null) {
                          setDialogState(() => selectedImage = picked);
                        }
                      } catch (e) {
                        if (c.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('Gagal memilih gambar: $e')),
                          );
                        }
                      }
                    },
                    icon: const Icon(Icons.photo_library_outlined),
                    label: Text(selectedImage == null ? 'Pilih gambar dari galeri' : 'Ganti gambar'),
                  ),
                  if (selectedImage != null)
                    Text(
                      'Dipilih: ${selectedImage!.name}',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                ],
              ),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () {
              if (key.currentState!.validate()) {
                Navigator.pop(c, true);
              }
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
      ),
    );
    if (saved == true && mounted) {
      try {
        final p = int.parse(cost.text.trim()), st = int.parse(stock.text.trim());
        if (item == null) {
          await widget.service.createReward(name: name.text.trim(), description: desc.text.trim(), points: p, stock: st, image: image.text, imageFilePath: selectedImage?.path);
        } else {
          await widget.service.updateReward(item.id, name: name.text.trim(), description: desc.text.trim(), points: p, stock: st, image: image.text, imageFilePath: selectedImage?.path);
        }
        if (!mounted) return;
        await _refreshRewards();
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(item == null ? 'Reward ditambahkan.' : 'Reward diperbarui.')));
      } catch (e) {
        if (mounted) {
          await showDialog<void>(
            context: context,
            barrierDismissible: false,
            builder: (dialogContext) => AlertDialog(
              title: const Row(
                children: [
                  Icon(Icons.error_outline, color: Colors.red),
                  SizedBox(width: 8),
                  Expanded(child: Text('Gagal menyimpan reward')),
                ],
              ),
              content: SingleChildScrollView(
                child: SelectableText(
                  e.toString(),
                  style: const TextStyle(fontSize: 14),
                ),
              ),
              actions: [
                FilledButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: const Text('Tutup'),
                ),
              ],
            ),
          );
        }
      }
    }
    name.dispose(); desc.dispose(); cost.dispose(); stock.dispose(); image.dispose();
  }

  String? _validateNumber(String? value) {
    final n = int.tryParse(value?.trim() ?? '');
    return n == null || n < 0 ? 'Masukkan angka 0 atau lebih' : null;
  }

  Future<void> _deleteReward(Reward item) async {
    final yes = await showDialog<bool>(context: context, builder: (c) => AlertDialog(
      title: const Text('Hapus reward?'),
      content: Text('Hapus "${item.name}"? Tindakan ini tidak dapat dibatalkan.'),
      actions: [TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Batal')), FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Hapus'))],
    ));
    if (yes != true) return;
    try {
      await widget.service.deleteReward(item.id);
      if (!mounted) return;
      await _refreshRewards();
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Reward berhasil dihapus.')));
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  Future<void> _logout() async {
    setState(() => loggingOut = true);
    try { await widget.onLogout(); } finally { if (mounted) setState(() => loggingOut = false); }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xFFF6F8F6),
    appBar: AppBar(title: const Text('Reward'), backgroundColor: const Color(0xFFF6F8F6), actions: [if (widget.isAdmin) IconButton(tooltip: 'Tambah reward', onPressed: () => _showRewardForm(), icon: const Icon(Icons.add)), IconButton(onPressed: () => setState(_load), icon: const Icon(Icons.refresh)), IconButton(tooltip: 'Keluar', onPressed: loggingOut ? null : _logout, icon: loggingOut ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.logout_rounded))]),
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

  Widget _rewardCard(Reward r) => GestureDetector(
    onTap: () => _showDetail(r),
    child: Card(
      clipBehavior: Clip.antiAlias,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Expanded(child: _image(r.image, 112)),
        Padding(padding: const EdgeInsets.all(9), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(r.name, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.bold)),
          Text('${r.points} poin • Stok ${r.stock}', style: const TextStyle(color: green, fontSize: 11)),
          const SizedBox(height: 6),
          SizedBox(height: 34, child: FilledButton(
            onPressed: widget.isAdmin ? () => _showDetail(r) : r.stock > 0 && points >= r.points && !busy ? () => _redeem(r) : null,
            child: Text(widget.isAdmin ? 'Kelola' : busyId == r.id ? 'Memproses...' : r.stock < 1 ? 'Stok habis' : points < r.points ? 'Poin kurang' : 'Tukar'),
          )),
        ])),
      ]),
    ),
  );

  Widget _rewardListCard(Reward r) => GestureDetector(
    onTap: () => _showDetail(r),
    child: Card(child: Padding(padding: const EdgeInsets.all(10), child: Row(children: [
      _image(r.image, 92), const SizedBox(width: 12),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(r.name, style: const TextStyle(fontWeight: FontWeight.bold)),
        Text(r.description, maxLines: 2, overflow: TextOverflow.ellipsis),
        Text('${r.points} poin • Stok ${r.stock}', style: const TextStyle(color: green)),
        const SizedBox(height: 5),
        SizedBox(height: 34, child: FilledButton(
          onPressed: !widget.isAdmin && r.stock > 0 && points >= r.points && !busy ? () => _redeem(r) : null,
          child: Text(widget.isAdmin ? 'Kelola' : busyId == r.id ? 'Memproses...' : r.stock < 1 ? 'Stok habis' : points < r.points ? 'Poin kurang' : 'Tukar'),
        )),
      ])),
    ]))),
  );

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
