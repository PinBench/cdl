import 'dart:math' as math;

import 'circuit_data.dart';

/// Writes [CircuitData] as a `.cdl` document (data -> text).
///
/// Emits a Slint-flavored element syntax — each part and wire is an
/// `id := Type { property: value; … }` block:
///
/// ```text
/// Circuit {
///     led_red := LED {
///         position: (-30, -220);
///         color: red;
///     }
///     Wire {
///         from: led_red.anode;
///         to: uno.13;
///         color: red;
///     }
/// }
/// ```
///
/// Rotation is written in degrees (`90`), and coordinates without a redundant
/// `.0`. Properties are written exactly as [PartData.properties] holds them, in
/// order: `CdlParser.parse` followed by [write] reproduces a document this
/// writer produced byte for byte, which is what lets an editor regenerate the
/// text from the circuit without marking an untouched file as changed.
abstract final class CdlWriter {
  /// Indent for a top-level element block, and for the fields inside it.
  static const _elementIndent = '    ';
  static const _fieldIndent = '        ';

  static const _header =
      '// Circuit description (.cdl) — kept in sync with the canvas.\n'
      '// Edit components and wires here or on the canvas; both update together.\n';

  static String write(CircuitData circuit) {
    final buffer = StringBuffer(_header)..writeln('Circuit {');
    for (final part in circuit.parts) {
      _writePart(buffer, part);
    }
    for (final wire in circuit.wires) {
      _writeWire(buffer, wire);
    }
    buffer.writeln('}');
    return buffer.toString();
  }

  static void _writePart(StringBuffer buffer, PartData part) {
    buffer
      ..writeln('$_elementIndent${part.id} := ${part.type} {')
      ..writeln('${_fieldIndent}position: (${_num(part.position.x)}, ${_num(part.position.y)});');

    if (part.rotationAngle != 0.0) {
      buffer.writeln('${_fieldIndent}rotation: ${_degrees(part.rotationAngle)};');
    }

    if (part.flipHorizontal || part.flipVertical) {
      final flip = '${part.flipHorizontal ? 'H' : ''}${part.flipVertical ? 'V' : ''}';
      buffer.writeln('${_fieldIndent}flip: $flip;');
    }

    for (final entry in (part.properties ?? const <String, String>{}).entries) {
      buffer.writeln('$_fieldIndent${entry.key}: ${entry.value};');
    }

    buffer.writeln('$_elementIndent}');
  }

  static void _writeWire(StringBuffer buffer, WireData wire) {
    buffer
      ..writeln('${_elementIndent}Wire {')
      ..writeln('${_fieldIndent}from: ${wire.fromId}.${wire.fromPort};')
      ..writeln('${_fieldIndent}to: ${wire.toId}.${wire.toPort};')
      ..writeln('${_fieldIndent}color: ${wire.color};');

    if (wire.bendPoints.isNotEmpty) {
      // The wire's route: the ordered waypoints it travels through, written as a
      // list of points so its shape reads at a glance.
      final points = wire.bendPoints.map((p) => '(${_num(p.x)}, ${_num(p.y)})').join(', ');
      buffer.writeln('${_fieldIndent}bends: [$points];');
    }

    buffer.writeln('$_elementIndent}');
  }

  /// A coordinate with no redundant trailing `.0` (`-320.0` -> `-320`,
  /// `12.5` -> `12.5`).
  static String _num(double value) {
    if (value == value.roundToDouble()) return value.toInt().toString();
    return value.toStringAsFixed(2).replaceAll(RegExp(r'0+$'), '').replaceAll(RegExp(r'\.$'), '');
  }

  /// A radian rotation as plain degrees (`1.5708` rad -> `90`).
  static String _degrees(double radians) => _num(radians * 180 / math.pi);
}
