import 'package:pinbench_cdl/src/text.dart';
import 'package:test/test.dart';

void main() {
  group('cleanLines', () {
    test('drops blank lines and trims whitespace', () {
      final lines = cleanLines('  a  \n\n   \n b ').toList();
      expect(lines, ['a', 'b']);
    });

    test('strips // line comments', () {
      final lines = cleanLines('code // trailing\n// whole line\nmore').toList();
      expect(lines, ['code', 'more']);
    });

    test('strips /* block */ comments spanning lines', () {
      // The comment (including its newline) is removed, joining the surrounding
      // text onto a single line.
      final lines = cleanLines('a /* hidden\nstill hidden */ b').toList();
      expect(lines, ['a  b']);
    });
  });

  group('stripQuotes', () {
    test('removes surrounding double quotes', () {
      expect(stripQuotes('"hello"'), 'hello');
    });

    test('leaves unquoted strings untouched', () {
      expect(stripQuotes('hello'), 'hello');
      expect(stripQuotes('"unbalanced'), '"unbalanced');
    });
  });
}
