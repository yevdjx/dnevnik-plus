import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../database/diary_database.dart';
import '../models/diary_models.dart';
import 'arc_detail.dart';
import 'arc_links_screen.dart';

/// Visual graph of existing arc relationships. No database changes.
class ArcMapScreen extends StatefulWidget {
  const ArcMapScreen({super.key});

  @override
  State<ArcMapScreen> createState() => _ArcMapScreenState();
}

class _ArcMapScreenState extends State<ArcMapScreen> {
  static const _accent = Color(0xFF9D783B);
  static const _background = Color(0xFFF9F4ED);
  static const _muted = Color(0xFF786E64);

  List<DiaryArc> _arcs = [];
  List<ArcLink> _links = [];
  int? _selectedArcId;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final db = DiaryDatabase.instance;
      final arcs = await db.getArcs();
      final links = await db.getArcLinks();
      if (!mounted) return;
      setState(() {
        _arcs = arcs;
        _links = links;
        if (!arcs.any((arc) => arc.id == _selectedArcId)) {
          _selectedArcId = null;
        }
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.toString();
        _loading = false;
      });
    }
  }

  Future<void> _openLinks() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const ArcLinksScreen()),
    );
    if (mounted) await _load();
  }

  Future<void> _openArc(DiaryArc arc) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => ArcDetail(arc: arc)),
    );
    if (mounted) await _load();
  }

  DiaryArc? get _selectedArc {
    for (final arc in _arcs) {
      if (arc.id == _selectedArcId) return arc;
    }
    return null;
  }

  Set<int> get _relatedIds {
    final selectedId = _selectedArcId;
    if (selectedId == null) return <int>{};
    final ids = <int>{};
    for (final link in _links) {
      if (link.firstId == selectedId) ids.add(link.secondId);
      if (link.secondId == selectedId) ids.add(link.firstId);
    }
    return ids;
  }

  double _diameter(DiaryArc arc) {
    // Sizes are intentionally capped to avoid overlap on dense maps.
    return (94 + math.sqrt(math.max(0, arc.entryCount)) * 13)
        .clamp(94.0, 132.0)
        .toDouble();
  }

  /// A regular polygon prevents 3 arcs from appearing in a straight line.
  /// Larger collections use concentric rings; positions are deterministic.
  (double, Map<int, Offset>) _positions() {
    final count = _arcs.length;
    final positions = <int, Offset>{};
    if (count == 0) return (520.0, positions);
    if (count == 1) {
      positions[_arcs.first.id] = const Offset(260, 260);
      return (520.0, positions);
    }

    if (count <= 8) {
      final radius = math.max(160.0, count * 30.0);
      final size = math.max(520.0, (radius + 105) * 2);
      final center = Offset(size / 2, size / 2);
      for (var i = 0; i < count; i++) {
        final angle = -math.pi / 2 + i * 2 * math.pi / count;
        positions[_arcs[i].id] = center + Offset(
          math.cos(angle) * radius,
          math.sin(angle) * radius,
        );
      }
      return (size, positions);
    }

    // Center one node only on larger graphs, then fill rings.
    final ringCount = (count - 2) ~/ 8 + 1;
    final size = math.max(580.0, 2 * (ringCount * 190.0 + 110));
    final center = Offset(size / 2, size / 2);
    positions[_arcs.first.id] = center;
    var index = 1;
    for (var ring = 1; index < count; ring++) {
      final slots = math.min(ring * 8, count - index);
      final radius = ring * 190.0;
      for (var i = 0; i < slots; i++) {
        final angle = -math.pi / 2 + i * 2 * math.pi / slots;
        positions[_arcs[index].id] = center + Offset(
          math.cos(angle) * radius,
          math.sin(angle) * radius,
        );
        index++;
      }
    }
    return (size, positions);
  }

  @override
  Widget build(BuildContext context) {
    final selected = _selectedArc;
    final relatedCount = _relatedIds.length;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Карта арок'),
        actions: [
          IconButton(
            tooltip: 'Обновить карту',
            onPressed: _loading ? null : _load,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text('Не удалось загрузить карту: $_error'),
                        const SizedBox(height: 12),
                        FilledButton(
                          onPressed: _load,
                          child: const Text('Повторить'),
                        ),
                      ],
                    ),
                  ),
                )
              : Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            'Арки: ${_arcs.length}  ·  Связи: ${_links.length}',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 4),
                          const Text(
                            'Нажми на арку, чтобы выделить её связи. Нажми повторно, чтобы открыть записи. Карту можно двигать и увеличивать.',
                            style: TextStyle(color: _muted, fontSize: 12),
                          ),
                          const SizedBox(height: 8),
                          OutlinedButton.icon(
                            onPressed: _openLinks,
                            icon: const Icon(Icons.add_link),
                            label: const Text('Управлять связями'),
                          ),
                          if (selected != null) ...[
                            const SizedBox(height: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF0E3D0),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      '${selected.name} · связей: $relatedCount',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                  TextButton(
                                    onPressed: () => _openArc(selected),
                                    child: const Text('Записи'),
                                  ),
                                  IconButton(
                                    tooltip: 'Снять выделение',
                                    icon: const Icon(Icons.close, size: 19),
                                    onPressed: () =>
                                        setState(() => _selectedArcId = null),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    Expanded(
                      child: _arcs.isEmpty
                          ? const Center(
                              child: Padding(
                                padding: EdgeInsets.all(24),
                                child: Text(
                                  'Здесь появится карта. Сначала создай арку на вкладке «Арки».',
                                  textAlign: TextAlign.center,
                                ),
                              ),
                            )
                          : _graph(),
                    ),
                  ],
                ),
    );
  }

  Widget _graph() {
    final (canvasSize, positions) = _positions();
    final relatedIds = _relatedIds;
    return ClipRect(
      child: InteractiveViewer(
        alignment: Alignment.center,
        constrained: false,
        minScale: 0.3,
        maxScale: 3,
        boundaryMargin: const EdgeInsets.all(450),
        child: SizedBox(
          width: canvasSize,
          height: canvasSize,
          child: Stack(
            children: [
              Positioned.fill(
                child: CustomPaint(
                  painter: _LinkPainter(
                    links: _links,
                    positions: positions,
                    selectedId: _selectedArcId,
                  ),
                ),
              ),
              for (final arc in _arcs)
                Positioned(
                  left: positions[arc.id]!.dx - _diameter(arc) / 2,
                  top: positions[arc.id]!.dy - _diameter(arc) / 2,
                  width: _diameter(arc),
                  height: _diameter(arc),
                  child: Builder(
                    builder: (context) {
                      final selected = arc.id == _selectedArcId;
                      final dimmed = _selectedArcId != null &&
                          !selected &&
                          !relatedIds.contains(arc.id);
                      return Opacity(
                        opacity: dimmed ? 0.38 : 1,
                        child: Material(
                          color: selected
                              ? const Color(0xFFD8B77E)
                              : relatedIds.contains(arc.id)
                                  ? const Color(0xFFEAD8B9)
                                  : _background,
                          elevation: selected ? 6 : 3,
                          shadowColor: const Color(0x559D783B),
                          shape: CircleBorder(
                            side: BorderSide(
                              color: _accent.withValues(
                                alpha: selected ? 1 : 0.65,
                              ),
                              width: selected ? 3 : 1.5,
                            ),
                          ),
                          child: InkWell(
                            customBorder: const CircleBorder(),
                            onTap: () {
                              if (_selectedArcId == arc.id) {
                                _openArc(arc);
                              } else {
                                setState(() => _selectedArcId = arc.id);
                              }
                            },
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 6),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    arc.name,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                      color: Color(0xFF302B27),
                                    ),
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    '${arc.entryCount} зап.',
                                    style: const TextStyle(
                                      fontSize: 11,
                                      color: _muted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LinkPainter extends CustomPainter {
  const _LinkPainter({
    required this.links,
    required this.positions,
    required this.selectedId,
  });

  final List<ArcLink> links;
  final Map<int, Offset> positions;
  final int? selectedId;

  @override
  void paint(Canvas canvas, Size size) {
    for (final link in links) {
      final start = positions[link.firstId];
      final end = positions[link.secondId];
      if (start == null || end == null) continue;
      final active = selectedId == null ||
          link.firstId == selectedId ||
          link.secondId == selectedId;
      final paint = Paint()
        ..color = active
            ? const Color(0xFF9D783B)
            : const Color(0x449D783B)
        ..strokeWidth = active && selectedId != null ? 4 : 2.5
        ..strokeCap = StrokeCap.round
        ..style = PaintingStyle.stroke;
      canvas.drawLine(start, end, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _LinkPainter oldDelegate) =>
      oldDelegate.links != links ||
      oldDelegate.positions != positions ||
      oldDelegate.selectedId != selectedId;
}
