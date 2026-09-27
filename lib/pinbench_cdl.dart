/// The Circuit Description Language: how one saved circuit — its parts, where
/// they sit, and the wires between them — is written down.
///
/// ```dart
/// final circuit = CdlParser.parse(source);
/// final text = CdlWriter.write(circuit);
/// ```
///
/// The format is specified in `doc/CDL.md`.
library;

export 'src/cdl_parser.dart';
export 'src/cdl_writer.dart';
export 'src/circuit_data.dart';
