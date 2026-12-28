import 'package:flutter/material.dart';
import '../models/challenge.dart';
import '../models/user.dart';
import '../services/api_service.dart';
import '../services/challenge_service.dart';

const _green = Color(0xFF176B4D);
const _darkGreen = Color(0xFF104B38);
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
    setState(() => _future = _loadChallenges());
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
    final ratio = item.goalValue <= 0 ? 0.0 : (progress / item.goalValue).clamp(0.0, 1.0).toDouble();
    return Stack(children: [
      Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(22),
          boxShadow: const [BoxShadow(color: Color(0x14000000), blurRadius: 18, offset: Offset(0, 7))],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(22),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            _banner(item, ratio),
            _cardBody(item, busy),
          ]),
        ),
      ),
      Positioned.fill(
        child: IgnorePointer(
          child: DecoratedBox(
            decoration: BoxDecoration(borderRadius: BorderRadius.circular(22), border: Border.all(color: const Color(0xFFE7ECE8))),
          ),
        ),
      ),
    ]);
  }

  Widget _banner(Challenge item, double ratio) {
    const bannerHeight = 196.0;
    const curveDepth = 22.0;
    final percent = (ratio * 100).round();
    final joined = item.isJoined;
    return ClipPath(
      clipper: const _BannerCurveClipper(height: bannerHeight, depth: curveDepth),
      child: Container(
        height: bannerHeight + curveDepth,
        decoration: const BoxDecoration(gradient: LinearGradient(colors: [_green, _darkGreen], begin: Alignment.topLeft, end: Alignment.bottomRight)),
        child: Stack(children: [
          Positioned(right: -56, top: -46, child: _bubble(178, const Color(0x14FFFFFF))),
          Positioned(right: 54, bottom: 26, child: _bubble(58, const Color(0x10FFFFFF))),
          Positioned(left: -30, top: 58, child: _bubble(88, const Color(0x0FFFFFFF))),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 16, 18, curveDepth + 14),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Container(width: 42, height: 42, decoration: BoxDecoration(color: const Color(0x2EFFFFFF), borderRadius: BorderRadius.circular(13)), child: const Icon(Icons.directions_walk_rounded, color: Colors.white, size: 24)),
                const Spacer(),
                _bannerChip(item, percent),
              ]),
              const SizedBox(height: 12),
              const Text('TARGET', style: TextStyle(color: Color(0xB8FFFFFF), fontSize: 9, fontWeight: FontWeight.w800, letterSpacing: 1.5)),
              const SizedBox(height: 3),
              Text('${_number(item.goalValue)} ${item.unitLabel}', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontSize: 23, fontWeight: FontWeight.w800, height: 1.1, letterSpacing: -0.3)),
              const SizedBox(height: 6),
              if (joined) ...[
                ClipRRect(borderRadius: BorderRadius.circular(20), child: LinearProgressIndicator(value: ratio, minHeight: 7, backgroundColor: const Color(0x33FFFFFF), color: item.isCompleted ? const Color(0xFFFFD25E) : Colors.white)),
                const SizedBox(height: 7),
                Text('${_number(item.currentProgress)} dari ${_number(item.goalValue)} ${item.unitLabel}', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Color(0xFFCFE6D9), fontSize: 10, fontWeight: FontWeight.w600)),
              ] else
                Text(item.description.isEmpty ? 'Selesaikan target aktivitas dan kumpulkan poin.' : item.description, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Color(0xFFD5E9DE), fontSize: 11, height: 1.35)),
            ]),
          ),
        ]),
      ),
    );
  }

  String _number(int value) {
    final digits = value.abs().toString();
    final chunked = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      if (i > 0 && (digits.length - i) % 3 == 0) chunked.write('.');
      chunked.write(digits[i]);
    }
    return (value < 0 ? '-' : '') + chunked.toString();
  }

  Widget _bannerChip(Challenge item, int percent) {
    final label = item.isCompleted ? 'Selesai' : (item.isJoined ? '$percent% selesai' : '${item.participantsCount} peserta');
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(color: const Color(0x26FFFFFF), borderRadius: BorderRadius.circular(20)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(item.isJoined ? Icons.insights_rounded : Icons.groups_rounded, size: 12, color: const Color(0xFFEAF6EF)),
        const SizedBox(width: 5),
        Text(label, style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w800)),
      ]),
    );
  }

  Widget _bubble(double size, Color color) => Container(width: size, height: size, decoration: BoxDecoration(color: color, shape: BoxShape.circle));

  Widget _cardBody(Challenge item, bool busy) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
          Expanded(child: Text(item.title, textAlign: TextAlign.center, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: _ink, fontSize: 15, fontWeight: FontWeight.w800, height: 1.25))),
          const SizedBox(width: 14),
          _rewardBlock(item.rewardPoints),
        ]),
        const SizedBox(height: 16),
        _cardButton(item, busy),
      ]),
    );
  }

  Widget _rewardBlock(int points) => Column(crossAxisAlignment: CrossAxisAlignment.end, mainAxisSize: MainAxisSize.min, children: [
    const Text('Poin', style: TextStyle(color: _muted, fontSize: 9, fontWeight: FontWeight.w700, letterSpacing: 0.6)),
    const SizedBox(height: 3),
    Row(mainAxisSize: MainAxisSize.min, children: [
      const Icon(Icons.stars_rounded, size: 12, color: Color(0xFFD59A21)),
      const SizedBox(width: 3),
      Text('+$points', style: const TextStyle(color: Color(0xFF9A6A0C), fontSize: 13, fontWeight: FontWeight.w800)),
    ]),
  ]);

  Widget _cardButton(Challenge item, bool busy) {
    final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(26));
    final size = const Size.fromHeight(48);
    const labelStyle = TextStyle(fontSize: 13, fontWeight: FontWeight.w800);
    if (item.isCompleted) {
      return OutlinedButton.icon(
        onPressed: null,
        icon: const Icon(Icons.check_circle_rounded, size: 18),
        label: const Text('Challenge selesai', style: labelStyle),
        style: OutlinedButton.styleFrom(shape: shape, minimumSize: size, disabledForegroundColor: _green, side: const BorderSide(color: Color(0xFFCFDCD4))),
      );
    }
    final style = FilledButton.styleFrom(backgroundColor: _green, foregroundColor: Colors.white, shape: shape, minimumSize: size, disabledBackgroundColor: const Color(0xFF9DBBAD));
    if (item.isJoined) {
      return FilledButton.icon(
        onPressed: busy ? null : () => _editProgress(item),
        style: style,
        icon: busy ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Icon(Icons.edit_note_rounded, size: 19),
        label: Text(busy ? 'Memproses...' : 'Update progres', style: labelStyle),
      );
    }
    return FilledButton(
      onPressed: busy ? null : () => _join(item),
      style: style,
      child: busy ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Text('Gabung challenge', style: labelStyle),
    );
  }
}

class _BannerCurveClipper extends CustomClipper<Path> {
  const _BannerCurveClipper({required this.height, required this.depth});
  final double height;
  final double depth;
  @override
  Path getClip(Size size) => Path()
    ..moveTo(0, 0)
    ..lineTo(size.width, 0)
    ..lineTo(size.width, height)
    ..quadraticBezierTo(size.width / 2, height + depth * 2, 0, height)
    ..close();
  @override
  bool shouldReclip(covariant _BannerCurveClipper oldClipper) => oldClipper.height != height || oldClipper.depth != depth;
}
