/// Splits the catalog's DDL/DML scripts without splitting quoted preparation
/// text or comments. Transaction boundaries are managed by sqflite, not SQL.
/// Trigger bodies (BEGIN ... END) are not part of this script format.
List<String> splitSqlStatements(String script) {
  final statements = <String>[];
  var buffer = StringBuffer();
  String? quote;
  var lineComment = false;
  var blockComment = false;
  for (var i = 0; i < script.length; i++) {
    final char = script[i];
    final next = i + 1 < script.length ? script[i + 1] : '';
    if (lineComment) {
      if (char == '\n') lineComment = false;
      continue;
    }
    if (blockComment) {
      if (char == '*' && next == '/') {
        blockComment = false;
        i++;
      }
      continue;
    }
    if (quote != null) {
      buffer.write(char);
      if (char == quote) {
        if (next == quote && quote != ']') {
          buffer.write(next);
          i++;
        } else {
          quote = null;
        }
      }
    } else if (char == '-' && next == '-') {
      lineComment = true;
      buffer.write(' ');
      i++;
    } else if (char == '/' && next == '*') {
      blockComment = true;
      buffer.write(' ');
      i++;
    } else if (char == "'" || char == '"' || char == '`' || char == '[') {
      quote = char == '[' ? ']' : char;
      buffer.write(char);
    } else if (char == ';') {
      final statement = buffer.toString().trim();
      if (statement.isNotEmpty) statements.add(statement);
      buffer = StringBuffer();
    } else {
      buffer.write(char);
    }
  }
  if (quote != null || blockComment) {
    throw const FormatException('Unterminated SQL quote or comment');
  }
  final last = buffer.toString().trim();
  if (last.isNotEmpty) statements.add(last);
  return statements;
}
