import 'dart:math' as math;

import 'package:pinbench_cdl/pinbench_cdl.dart';
import 'package:test/test.dart';

/// The format on its own: text to [CircuitData] and back, with nothing of the
/// app involved. What an editor extension or a converter would rely on.
void main() {
  const document = '''
// Circuit description (.cdl) — kept in sync with the canvas.
// Edit components and wires here or on the canvas; both update together.
Circuit {
    uno := ArduinoUno {
        position: (-190, -140);
    }
    led_red := LED {
        position: (-30, -220);
        rotation: 90;
        flip: H;
        color: red;
    }
    r1 := Resistor {
        position: (12.5, 40);
        resistance: 4k7;
    }
    Wire {
        from: led_red.anode;
        to: uno.13;
        color: red;
        bends: [(1, 2), (3, 4)];
    }
    Wire {
        from: r1.a;
        to: uno.GND;
        color: black;
    }
}
''';

  group('CdlParser', () {
    final circuit = CdlParser.parse(document);

    test('reads every part and wire, in file order', () {
      expect(circuit.parts.map((p) => p.id), ['uno', 'led_red', 'r1']);
      expect(circuit.wires, hasLength(2));
    });

    test('reads position, rotation (to radians) and flip', () {
      final led = circuit.parts[1];
      expect(led.type, 'LED');
      expect(led.position, const CdlPoint(-30, -220));
      expect(led.rotationAngle, closeTo(math.pi / 2, 1e-9));
      expect(led.flipHorizontal, isTrue);
      expect(led.flipVertical, isFalse);
    });

    test('keeps properties exactly as the file spells them', () {
      expect(circuit.parts[1].properties, {'color': 'red'});
      expect(circuit.parts[2].properties, {'resistance': '4k7'});
      expect(circuit.parts[0].properties, isNull);
    });

    test('reads wire endpoints, colour name and route', () {
      final wire = circuit.wires[0];
      expect('${wire.fromId}.${wire.fromPort}', 'led_red.anode');
      expect('${wire.toId}.${wire.toPort}', 'uno.13');
      expect(wire.color, 'red');
      expect(wire.bendPoints, const [CdlPoint(1, 2), CdlPoint(3, 4)]);
    });

    test('ignores comments and skips a part without an id', () {
      final parsed = CdlParser.parse('''
Circuit {
  /* a block
     comment */
  LED { position: (0, 0); }   // no id: nothing can wire to it
  a := LED { position: (8, 8); }
}''');
      expect(parsed.parts.map((p) => p.id), ['a']);
    });
  });

  group('CdlWriter', () {
    test('reproduces a document it wrote, byte for byte', () {
      expect(CdlWriter.write(CdlParser.parse(document)), document);
    });

    test('writes whole numbers without a trailing .0', () {
      final text = CdlWriter.write(
        CircuitData(
          parts: [PartData(type: 'LED', id: 'a', position: const CdlPoint(-320, 12.5))],
          wires: [],
        ),
      );
      expect(text, contains('position: (-320, 12.5);'));
    });
  });
}
