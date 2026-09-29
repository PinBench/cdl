import 'package:meta/meta.dart';

/// A point on the canvas, in the `.cdl`'s pixels: a part's position, or one
/// waypoint of a wire's route.
@immutable
class CdlPoint {
  final double x;
  final double y;

  const CdlPoint(this.x, this.y);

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
class PartData {
  final String type;
  final String id;
  final CdlPoint position;
  final double rotationAngle;
  final bool flipHorizontal;
  final bool flipVertical;
  final Map<String, String>? properties;

  PartData({
    required this.type,
    required this.id,
    required this.position,
    this.rotationAngle = 0.0,
    this.flipHorizontal = false,
    this.flipVertical = false,
    this.properties,
  });
}

/// One `Wire { … }` element of a `.cdl` document: the two
/// `partId.port` endpoints, a [color] name, and the waypoints of its route.
class WireData {
  final String fromId;
  final String fromPort;
  final String toId;
  final String toPort;
  final String color;
  final List<CdlPoint> bendPoints;

  WireData({
    required this.fromId,
    required this.fromPort,
    required this.toId,
    required this.toPort,
    this.color = 'green',
    this.bendPoints = const [],
  });
}

/// A whole `.cdl` document: its parts and wires, in file order.
class CircuitData {
  final List<PartData> parts;
  final List<WireData> wires;

  CircuitData({required this.parts, required this.wires});
}
