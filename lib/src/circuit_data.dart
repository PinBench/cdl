import 'package:meta/meta.dart';

/// A point on the canvas, in the `.cdl`'s pixels: a part's position, or one
/// waypoint of a wire's route.
@immutable
class const CdlPoint(final double x, final double y) {
  @override
  bool operator ==(Object other) => other is CdlPoint && other.x == x && other.y == y;

  @override
  int get hashCode => Object.hash(x, y);

  @override
  String toString() => 'CdlPoint($x, $y)';
}

/// One `id := Type { … }` element of a `.cdl` document. [type] is the part
/// type token (e.g. `LED`, `ArduinoUno`) and [id] the document-local name wires
/// refer to it by.
///
/// [position] is the element's `position: (x, y)`. [rotationAngle] is in
/// radians; the file writes degrees. [properties] are every other field of the
/// element, as the file spells them — keys and values are the document's, not
/// any application's.
class PartData({
  required final String type,
  required final String id,
  required final CdlPoint position,
  final double rotationAngle = 0.0,
  final bool flipHorizontal = false,
  final bool flipVertical = false,
  final Map<String, String>? properties,
});

/// One `Wire { … }` element of a `.cdl` document: the two
/// `partId.port` endpoints, a [color] name, and the waypoints of its route.
class WireData({
  required final String fromId,
  required final String fromPort,
  required final String toId,
  required final String toPort,
  final String color = 'green',
  final List<CdlPoint> bendPoints = const [],
});

/// A whole `.cdl` document: its parts and wires, in file order.
class CircuitData({required final List<PartData> parts, required final List<WireData> wires});
