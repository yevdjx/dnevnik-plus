import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../database/diary_database.dart';
import '../models/diary_models.dart';
import 'arc_detail.dart';
import 'arc_links_screen.dart';

/// Visual map of the links created in v1.1; does not modify the database.
class ArcMapScreen extends StatefulWidget {
  const ArcMapScreen({super.key});

  @override
  State<ArcMapScreen> createState() => _ArcMapScreenState();
}

class _ArcMapScreenState extends State<ArcMapScreen> {
  static const _accent = Color(0xFF9D783B);
  static const _background = Color(0xFFF9F4ED);
  static const _diameter = 106.0;

  List<DiaryArc> _arcs = [];
  List<ArcLink> _links = [];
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

  void _openArc(DiaryArc arc) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => ArcDetail(arc: arc)),
    );
  }

  /// Concentric rings keep small graphs readable without any added package.
  /// Ring 1 has 6 nodes, ring 2 has 12, etc.
  (double, Map<int, Offset>) _positions() {
    final count = _arcs.length;
    var ring = 1;
    var totalCapacity = 1;
    while (totalCapacity < count) {
      totalCapacity += ring * 6;
      if (totalCapacity < count) ring++;
    }
    final radius = math.max(0, ring) * 142.0;
    final canvasSize = math.max(390.0, 2 * (radius + 120));
    final center = Offset(canvasSize / 2, canvasSize / 2);
    final positions = <int, Offset>{};
    if (count == 0) return (canvasSize, positions);
    positions[_arcs.first.id] = center;
    var index = 1;
    var currentRing = 1;
    while (index < count) {
      final onRing = math.min(currentRing * 6, count - index);
      final distance = currentRing * 142.0;
      for (var slot = 0; slot < onRing; slot++) {
        final angle = -math.pi / 2 + 2 * math.pi * slot / onRing;
        positions[_arcs[index].id] = center + Offset(
          math.cos(angle) * distance,
          math.sin(angle) * distance,
        );
        index++;
      }
      currentRing++;
    }
    return (canvasSize, positions);
  }

  @override
  Widget build(BuildContext context) {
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
                        FilledButton(onPressed: _load, child: const Text('Повторить')),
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
                            'Раздвигай двумя пальцами для увеличения, двигай карту и нажимай на арки.',
                            style: TextStyle(color: Color(0xFF786E64)),
                          ),
                          const SizedBox(height: 8),
                          OutlinedButton.icon(
                            onPressed: _openLinks,
                            icon: const Icon(Icons.add_link),
                            label: const Text('Управлять связями'),
                          ),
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
                  painter: _LinkPainter(links: _links, positions: positions),
                ),
              ),
              for (var index = 0; index < _arcs.length; index++)
                Positioned(
                  left: positions[_arcs[index].id]!.dx - _diameter / 2,
                  top: positions[_arcs[index].id]!.dy - _diameter / 2,
                  width: _diameter,
                  height: _diameter,
                  child: Material(
                    color: index == 0 ? const Color(0xFFE6D1AE) : _background,
                    elevation: 3,
                    shadowColor: const Color(0x559D783B),
                    shape: CircleBorder(
                      side: BorderSide(color: _accent.withValues(alpha: 0.65), width: 1.5),
                    ),
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: () => _openArc(_arcs[index]),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              _arcs[index].name,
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
                              '${_arcs[index].entryCount} зап.',
                              style: const TextStyle(
                                fontSize: 11,
                                color: Color(0xFF786E64),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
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
  const _LinkPainter({required this.links, required this.positions});

  final List<ArcLink> links;
  final Map<int, Offset> positions;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFF9D783B)
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    for (final link in links) {
      final start = positions[link.firstId];
      final end = positions[link.secondId];
      if (start != null && end != null) canvas.drawLine(start, end, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _LinkPainter oldDelegate) =>
      oldDelegate.links != links || oldDelegate.positions != positions;
}
