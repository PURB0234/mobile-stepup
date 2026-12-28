import 'package:flutter/material.dart';
import '../models/challenge.dart';
import '../models/user.dart';
import '../services/api_service.dart';
import '../services/challenge_service.dart';

const _green = Color(0xFF176B4D);
const _darkGreen = Color(0xFF104B38);
const _mint = Color(0xFFE8F4ED);
const _ink = Color(0xFF17251E);
const _muted = Color(0xFF718078);

class ChallengePage extends StatefulWidget {
  const ChallengePage({super.key, required this.api, required this.userId, required this.onPointsChanged, required this.onLogout});
  final ApiService api;
  final int userId;
  final ValueChanged<int> onPointsChanged;
  final Future<void> Function() onLogout;
  @override
  State<ChallengePage> createState() => _ChallengePageState();
}

class _ChallengePageState extends State<ChallengePage> {
  late final ChallengeService _service = ChallengeService(widget.api);
  late Future<List<Challenge>> _future;
  final Set<int> _busy = {};
  final Map<int, Challenge> _participations = {};
  @override
  void initState() { super.initState(); _future = _loadChallenges(); }

  Future<List<Challenge>> _loadChallenges() async {
    final items = await _service.getChallenges();
    return items.map((item) => _participations[item.id] ?? item).toList();
  }

  Future<void> _reload() async {
    setState(() => _future = _service.getChallenges());
    await _future;
  }

  void _message(String value) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)..hideCurrentSnackBar()..showSnackBar(SnackBar(content: Text(value)));
  }

  Future<void> _join(Challenge item) async {
    setState(() => _busy.add(item.id));
    try {
      await _service.join(item.id);
      _participations[item.id] = item.copyWith(currentProgress: 0, completionStatus: 'in_progress');
      _message('Berhasil bergabung dengan challenge.');
      await _reload();
    } on ApiException catch (e) { _message(e.message); }
    catch (_) { _message('Tidak dapat bergabung. Coba lagi.'); }
    finally { if (mounted) setState(() => _busy.remove(item.id)); }
  }

  Future<void> _editProgress(Challenge item) async {
    final controller = TextEditingController(text: item.currentProgress.toString());
    final formKey = GlobalKey<FormState>();
    final value = await showDialog<int>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Update progres'),
        content: Form(
          key: formKey,
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Masukkan total progres ' + item.title + '.'),
            const SizedBox(height: 12),
            TextFormField(
              controller: controller,
              autofocus: true,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(labelText: 'Total ' + item.unitLabel, suffixText: item.unitLabel),
              validator: (text) {
                final n = int.tryParse((text ?? '').trim());
                if (n == null || n < 0) return 'Masukkan angka 0 atau lebih.';
                if (n < item.currentProgress) return 'Progres tidak boleh lebih kecil dari sebelumnya.';
                if (n > item.goalValue) return 'Maksimal ' + item.goalValue.toString() + '.';
                return null;
              },
            ),
            const SizedBox(height: 6),
            Text('Target: ' + item.goalValue.toString() + ' ' + item.unitLabel, style: const TextStyle(color: _muted, fontSize: 12)),
          ]),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
          FilledButton(onPressed: () {
            if (formKey.currentState!.validate()) Navigator.pop(ctx, int.parse(controller.text.trim()));
          }, child: const Text('Simpan')),
        ],
      ),
    );
    controller.dispose();
    if (value == null) return;
    setState(() => _busy.add(item.id));
    try {
      final participant = await _service.updateProgress(id: item.id, progress: value);
      final updatedProgress = int.tryParse(participant['current_progress']?.toString() ?? '') ?? value;
      final updatedStatus = participant['completion_status']?.toString() ?? 'in_progress';
      _participations[item.id] = item.copyWith(currentProgress: updatedProgress, completionStatus: updatedStatus);
      if (updatedStatus == 'completed') {
        try {
          final profile = await widget.api.get('me', authenticated: true);
          final data = profile['data'];
          if (data is Map) widget.onPointsChanged(AppUser.fromJson(Map<String, dynamic>.from(data)).points);
        } catch (_) {}
        _message('Challenge selesai! Poin diproses oleh server.');
      } else {
        _message('Progres berhasil diperbarui.');
      }
      await _reload();
    } on ApiException catch (e) { _message(e.message); }
    catch (_) { _message('Tidak dapat memperbarui progres. Coba lagi.'); }
    finally { if (mounted) setState(() => _busy.remove(item.id)); }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xFFF6F8F6),
    appBar: AppBar(
      backgroundColor: const Color(0xFFF6F8F6),
      surfaceTintColor: Colors.transparent,
      title: const Text('Challenge', style: TextStyle(color: _ink, fontWeight: FontWeight.w800)),
      actions: [IconButton(tooltip: 'Keluar', onPressed: widget.onLogout, icon: const Icon(Icons.logout_rounded))],
    ),
    body: RefreshIndicator(
      color: _green,
      onRefresh: _reload,
      child: FutureBuilder<List<Challenge>>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
          if (snapshot.hasError) return _emptyState('Tidak dapat memuat challenge.', snapshot.error.toString(), true);
          final items = (snapshot.data ?? []).where((c) => c.status.toLowerCase() == 'active').toList();
          if (items.isEmpty) return _emptyState('Belum ada challenge aktif.', 'Tarik layar ke bawah untuk memuat ulang.', false);
          return ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(18, 8, 18, 28),
            children: [
              _intro(),
              const SizedBox(height: 22),
              const Text('Tantangan tersedia', style: TextStyle(color: _ink, fontSize: 18, fontWeight: FontWeight.w800)),
              const SizedBox(height: 5),
              const Text('Pilih tantangan, gabung, lalu catat progresmu.', style: TextStyle(color: _muted, fontSize: 12)),
              const SizedBox(height: 14),
              ...items.map((item) => Padding(padding: const EdgeInsets.only(bottom: 13), child: _challengeCard(item))),
            ],
          );
        },
      ),
    ),
  );

  Widget _emptyState(String title, String detail, bool retry) => ListView(
    physics: const AlwaysScrollableScrollPhysics(),
    padding: const EdgeInsets.all(24),
    children: [
      const SizedBox(height: 90),
      const Icon(Icons.flag_outlined, size: 44, color: _muted),
      const SizedBox(height: 12),
      Text(title, textAlign: TextAlign.center, style: const TextStyle(color: _ink, fontWeight: FontWeight.w700)),
      const SizedBox(height: 6),
      Text(detail, textAlign: TextAlign.center, style: const TextStyle(color: _muted, fontSize: 12)),
      if (retry) ...[
        const SizedBox(height: 12),
        Center(child: FilledButton(onPressed: _reload, child: const Text('Coba lagi'))),
      ],
    ],
  );

  Widget _intro() => Container(
    padding: const EdgeInsets.all(20),
    decoration: BoxDecoration(gradient: const LinearGradient(colors: [_green, _darkGreen], begin: Alignment.topLeft, end: Alignment.bottomRight), borderRadius: BorderRadius.circular(23)),
    child: const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Icon(Icons.flag_rounded, color: Colors.white, size: 28),
      SizedBox(height: 13),
      Text('Tantang dirimu untuk lebih aktif.', style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w800)),
      SizedBox(height: 7),
      Text('Ikuti target aktivitas, catat progres secara manual, dan raih Step Points.', style: TextStyle(color: Color(0xFFD8E9DF), fontSize: 12, height: 1.5)),
    ]),
  );

  Widget _challengeCard(Challenge item) {
    final busy = _busy.contains(item.id);
    final progress = item.currentProgress.clamp(0, item.goalValue);
    final ratio = item.goalValue <= 0 ? 0.0 : progress / item.goalValue;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(19), border: Border.all(color: const Color(0xFFE7ECE8))),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Container(width: 43, height: 43, decoration: BoxDecoration(color: _mint, borderRadius: BorderRadius.circular(13)), child: const Icon(Icons.directions_walk_rounded, color: _green)),
          const SizedBox(width: 11),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(item.title, style: const TextStyle(color: _ink, fontSize: 14, fontWeight: FontWeight.w800)),
            const SizedBox(height: 3),
            Text(item.description.isEmpty ? 'Selesaikan target aktivitas dan kumpulkan poin.' : item.description, style: const TextStyle(color: _muted, fontSize: 11, height: 1.4)),
          ])),
          const SizedBox(width: 8),
          _pointsTag(item.rewardPoints),
        ]),
        const SizedBox(height: 15),
        Row(children: [
          const Text('Target', style: TextStyle(color: _muted, fontSize: 11)),
          const Spacer(),
          Text(item.goalValue.toString() + ' ' + item.unitLabel, style: const TextStyle(color: _ink, fontSize: 12, fontWeight: FontWeight.w700)),
        ]),
        if (item.isJoined) ...[
          const SizedBox(height: 12),
          Row(children: [
            Text(progress.toString() + ' / ' + item.goalValue.toString() + ' ' + item.unitLabel, style: const TextStyle(color: _ink, fontSize: 11, fontWeight: FontWeight.w700)),
            const Spacer(),
            Text((ratio * 100).round().toString() + '%', style: const TextStyle(color: _green, fontSize: 11, fontWeight: FontWeight.w800)),
          ]),
          const SizedBox(height: 7),
          ClipRRect(borderRadius: BorderRadius.circular(20), child: LinearProgressIndicator(value: ratio.clamp(0.0, 1.0).toDouble(), minHeight: 8, backgroundColor: const Color(0xFFEDF1EE), color: item.isCompleted ? const Color(0xFFDAA520) : _green)),
          const SizedBox(height: 13),
        ] else ...[
          const SizedBox(height: 8),
          Text(item.participantsCount.toString() + ' peserta telah bergabung', style: const TextStyle(color: _muted, fontSize: 10)),
          const SizedBox(height: 13),
        ],
        SizedBox(width: double.infinity, child: item.isCompleted
          ? OutlinedButton.icon(onPressed: null, icon: const Icon(Icons.check_circle_rounded), label: const Text('Challenge selesai'))
          : item.isJoined
            ? FilledButton.icon(onPressed: busy ? null : () => _editProgress(item), icon: busy ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.edit_note_rounded), label: Text(busy ? 'Memproses...' : 'Update progres'))
            : FilledButton(onPressed: busy ? null : () => _join(item), child: busy ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)) : const Text('Gabung challenge')),
        ),
      ]),
    );
  }

  Widget _pointsTag(int points) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
    decoration: BoxDecoration(color: const Color(0xFFFFF5DD), borderRadius: BorderRadius.circular(20)),
    child: Row(mainAxisSize: MainAxisSize.min, children: [
      const Icon(Icons.stars_rounded, size: 13, color: Color(0xFFD59A21)),
      const SizedBox(width: 4),
      Text('+' + points.toString(), style: const TextStyle(color: Color(0xFF9A6A0C), fontSize: 10, fontWeight: FontWeight.w800)),
    ]),
  );
}
