import 'dart:math' as math;

import 'circuit_data.dart';
import 'text.dart';

/// Reads a `.cdl` document into [CircuitData] (text -> data).
///
/// The format is an element syntax — `Circuit { id := Type { … } Wire { from: …
/// } }` — that `CdlWriter` writes and this parser reads. Properties come back
/// exactly as the file spells them: this is the format, not an application's
/// view of it.
abstract final class CdlParser {
  static CircuitData parse(String code) => _parseElementFormat(cleanLines(code).toList());

  /// `id := Type {` or a bare `Type {` (e.g. `Wire {`, or the `Circuit {` root).
  static final _elementHeaderRegex = RegExp(r'^(?:(\w+)\s*:=\s*)?(\w+)\s*\{');
  static final _tupleRegex = RegExp(r'\(\s*(-?[\d.]+)\s*(?:px)?\s*,\s*(-?[\d.]+)\s*(?:px)?\s*\)');
  static final _portRegex = RegExp(r'(\w+)\.(\S+)');
  // Pulls one axis out of the legacy `position: (x: <n>, y: <n>)` form; tolerates
  // a `px` suffix.
  static final _xAxisRegex = RegExp(r'x\s*:\s*(-?[\d.]+)');
  static final _yAxisRegex = RegExp(r'y\s*:\s*(-?[\d.]+)');

  static CircuitData _parseElementFormat(List<String> lines) {
    final parts = <PartData>[];
    final wires = <WireData>[];

    var i = 0;
    while (i < lines.length) {
      final header = _elementHeaderRegex.firstMatch(lines[i]);
      final type = header?.group(2);
      if (header == null || type == 'Circuit') {
        // The `Circuit {` root, the closing `}`, or a stray line: skip.
        i++;
        continue;
      }

      final end = _blockEnd(lines, i);
      if (type == 'Wire') {
        final wire = _parseWireBlock(lines, i, end);
        if (wire != null) wires.add(wire);
      } else {
        final part = _parsePartBlock(lines, i, end, id: header.group(1), type: type!);
        if (part != null) parts.add(part);
      }
      i = end + 1;
    }

    return CircuitData(parts: parts, wires: wires);
  }

  /// Index of the line closing the block that opens at [start] (the first line
  /// at or after [start] containing `}`). Element blocks don't nest, so exact.
  static int _blockEnd(List<String> lines, int start) {
    if (lines[start].contains('}')) return start;
    for (var i = start + 1; i < lines.length; i++) {
      if (lines[i].contains('}')) return i;
    }
    return lines.length - 1;
  }

  /// A `key: value` field of block line [k], with the `id := Type {` header, any
  /// braces, and the trailing `;` stripped — or null if the line has no field.
  static (String key, String value)? _fieldOf(List<String> lines, int start, int k) {
    var s = lines[k];
    if (k == start) {
      final brace = s.indexOf('{');
      if (brace >= 0) s = s.substring(brace + 1);
    }
    final close = s.indexOf('}');
    if (close >= 0) s = s.substring(0, close);
    s = s.trim();
    if (s.endsWith(';')) s = s.substring(0, s.length - 1).trim();
    if (s.isEmpty) return null;
    final colon = s.indexOf(':');
    if (colon < 0) return null;
    return (s.substring(0, colon).trim(), s.substring(colon + 1).trim());
  }

  static PartData? _parsePartBlock(
    List<String> lines,
    int start,
    int end, {
    required String? id,
    required String type,
  }) {
    if (id == null) return null; // an unnamed component can't be wired; skip.

    var x = 0.0;
    var y = 0.0;
    var rotation = 0.0;
    var flipHorizontal = false;
    var flipVertical = false;
    Map<String, String>? properties;

    for (var k = start; k <= end; k++) {
      final field = _fieldOf(lines, start, k);
      if (field == null) continue;
      final (key, value) = field;

      switch (key) {
        case 'position': // `position: (<x>, <y>)`, or the legacy `(x: <n>, y: <n>)`
          final tuple = _tupleRegex.firstMatch(value);
          if (tuple != null) {
            x = double.tryParse(tuple.group(1)!) ?? 0;
            y = double.tryParse(tuple.group(2)!) ?? 0;
          } else {
            final mx = _xAxisRegex.firstMatch(value);
            final my = _yAxisRegex.firstMatch(value);
            if (mx != null) x = double.tryParse(mx.group(1)!) ?? 0;
            if (my != null) y = double.tryParse(my.group(1)!) ?? 0;
          }
        case 'x': // tolerate separate `x:` / `y:` fields too.
          x = _number(value);
        case 'y':
          y = _number(value);
        case 'rotation':
          rotation = _number(value) * math.pi / 180;
        case 'flip':
          flipHorizontal = value.contains('H');
          flipVertical = value.contains('V');
        default:
          // Any other field is a property of the part, kept as written.
          (properties ??= {})[key] = stripQuotes(value);
      }
    }

    return PartData(
      id: id,
      type: type,
      position: CdlPoint(x, y),
      rotationAngle: rotation,
      flipHorizontal: flipHorizontal,
      flipVertical: flipVertical,
      properties: properties,
    );
  }

  static WireData? _parseWireBlock(List<String> lines, int start, int end) {
    String? fromId;
    String? fromPort;
    String? toId;
    String? toPort;
    var color = 'green';
    final bendPoints = <CdlPoint>[];

    for (var k = start; k <= end; k++) {
      final field = _fieldOf(lines, start, k);
      if (field == null) continue;
      final (key, value) = field;

      switch (key) {
        case 'from':
          final m = _portRegex.firstMatch(value);
          if (m != null) {
            fromId = m.group(1);
            fromPort = m.group(2);
          }
        case 'to':
          final m = _portRegex.firstMatch(value);
          if (m != null) {
            toId = m.group(1);
            toPort = m.group(2);
          }
        case 'color':
          color = stripQuotes(value);
        case 'bends' || 'bend': // `bend` is the pre-`bends` spelling.
          for (final m in _tupleRegex.allMatches(value)) {
            bendPoints.add(
              CdlPoint(double.tryParse(m.group(1)!) ?? 0, double.tryParse(m.group(2)!) ?? 0),
            );
          }
      }
    }

    if (fromId == null || fromPort == null || toId == null || toPort == null) return null;

    return WireData(
      fromId: fromId,
      fromPort: fromPort,
      toId: toId,
      toPort: toPort,
      color: color,
      bendPoints: bendPoints,
    );
  }

  /// Parses a leading number, tolerating a trailing unit (`90deg`, `-30px`).
  static double _number(String value) {
    final match = RegExp(r'-?[\d.]+').firstMatch(value);
    return match != null ? double.tryParse(match.group(0)!) ?? 0 : 0;
  }
}
