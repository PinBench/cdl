/// Lexical helpers for the `.cdl` reader.
library;

/// [source] split into trimmed, non-empty lines, with `/* block */` and
/// `// line` comments removed.
Iterable<String> cleanLines(String source) {
  final cleanSource = source.replaceAll(RegExp(r'/\*[\s\S]*?\*/'), '');
  return cleanSource
      .split('\n')
      .map((line) {
        final commentIdx = line.indexOf('//');
        return (commentIdx != -1 ? line.substring(0, commentIdx) : line).trim();
      })
      .where((line) => line.isNotEmpty);
}

/// [value] without one pair of surrounding double quotes, if it has them.
String stripQuotes(String value) {
  if (value.length >= 2 && value.startsWith('"') && value.endsWith('"')) {
    return value.substring(1, value.length - 1);
  }
  return value;
}
