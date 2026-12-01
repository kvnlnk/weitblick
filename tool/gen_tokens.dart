/// Generates `packages/weitblick_ui/lib/src/tokens.g.dart` from `design/tokens.json`.
///
/// Run from anywhere inside the repository:
///
/// ```sh
/// melos run gen                       # regenerate the file
/// dart run tool/gen_tokens.dart --check   # exit code 1 if the file is out of date
/// dart run tool/gen_tokens.dart --out some/file.dart   # write somewhere else
/// ```
///
/// The output is formatted with `dart format` (page width 100), so running the generator twice
/// yields no diff.
library;

import 'dart:convert';
import 'dart:io';

/// Path of the token source, relative to the repository root.
const tokensPath = 'design/tokens.json';

/// Path of the generated file, relative to the repository root.
const outputPath = 'packages/weitblick_ui/lib/src/tokens.g.dart';

/// Package that bundles the fonts (used as `TextStyle.package`).
const fontPackage = 'weitblick_ui';

Future<void> main(List<String> args) async {
  final check = args.contains('--check');
  final outIndex = args.indexOf('--out');
  final root = findRepoRoot(Directory.current);
  final out = outIndex >= 0 && outIndex + 1 < args.length
      ? File(args[outIndex + 1])
      : File('${root.path}/$outputPath');

  final json = jsonDecode(File('${root.path}/$tokensPath').readAsStringSync());
  final source = await formatDart(generateTokensSource(json as Map<String, Object?>));

  if (check) {
    final current = out.existsSync() ? out.readAsStringSync() : '';
    if (current != source) {
      stderr.writeln('${out.path} is out of date. Run `melos run gen`.');
      exitCode = 1;
    } else {
      stdout.writeln('${out.path} is up to date.');
    }
    return;
  }

  out
    ..parent.createSync(recursive: true)
    ..writeAsStringSync(source);
  stdout.writeln('Wrote ${out.path}.');
}

/// Walks up from [start] until a directory containing [tokensPath] is found.
Directory findRepoRoot(Directory start) {
  var dir = start.absolute;
  while (true) {
    if (File('${dir.path}/$tokensPath').existsSync()) return dir;
    final parent = dir.parent;
    if (parent.path == dir.path) {
      throw StateError('Could not find $tokensPath above ${start.path}.');
    }
    dir = parent;
  }
}

/// Formats [source] with `dart format` (page width 100).
Future<String> formatDart(String source) async {
  final tmp = Directory.systemTemp.createTempSync('weitblick_tokens_');
  try {
    final file = File('${tmp.path}/tokens.g.dart')..writeAsStringSync(source);
    final result = await Process.run('dart', [
      'format',
      '--page-width=100',
      '--language-version=3.14',
      file.path,
    ]);
    if (result.exitCode != 0) {
      throw ProcessException('dart', ['format'], '${result.stderr}', result.exitCode);
    }
    return file.readAsStringSync();
  } finally {
    tmp.deleteSync(recursive: true);
  }
}

/// Turns `surface-raised` into `surfaceRaised`.
String camelCase(String name) {
  final parts = name.split(RegExp('[-_ ]+'));
  return parts.first +
      parts.skip(1).map((p) => p.isEmpty ? p : p[0].toUpperCase() + p.substring(1)).join();
}

/// Converts `#RRGGBB` or `#RRGGBBAA` into a Dart `Color(0xAARRGGBB)` literal.
String colorLiteral(String hex) {
  final h = hex.replaceFirst('#', '').toUpperCase();
  if (!RegExp(r'^[0-9A-F]{6}([0-9A-F]{2})?$').hasMatch(h)) {
    throw FormatException('Not a hex color: $hex');
  }
  final argb = h.length == 6 ? 'FF$h' : h.substring(6) + h.substring(0, 6);
  return 'Color(0x$argb)';
}

/// Parses `"56px"` (or a number) into a Dart double literal without trailing `.0`.
String pxLiteral(Object? value) {
  final text = value.toString().replaceFirst(RegExp(r'px$'), '').trim();
  final number = num.parse(text);
  return number == number.roundToDouble() ? number.toInt().toString() : number.toString();
}

/// Wraps [text] into `///` doc comment lines of at most 100 characters at [indent].
String docComment(String text, {int indent = 2}) {
  final prefix = '${' ' * indent}/// ';
  final words = text.split(RegExp(r'\s+')).where((w) => w.isNotEmpty);
  final lines = <String>[];
  var line = StringBuffer();
  for (final word in words) {
    if (line.isNotEmpty && prefix.length + line.length + 1 + word.length > 100) {
      lines.add(line.toString());
      line = StringBuffer();
    }
    if (line.isNotEmpty) line.write(' ');
    line.write(word);
  }
  if (line.isNotEmpty) lines.add(line.toString());
  return lines.map((l) => '$prefix$l\n').join();
}

/// Extracts the first quoted family name from a CSS font stack.
String familyName(String stack) {
  final match = RegExp('"([^"]+)"').firstMatch(stack);
  return match?.group(1) ?? stack.split(',').first.trim();
}

/// Builds the (unformatted) Dart source of `tokens.g.dart` from the decoded token JSON.
String generateTokensSource(Map<String, Object?> json) {
  final color = json['color']! as Map<String, Object?>;
  final themes = [
    for (final t in (color['themes']! as List<Object?>).cast<Map<String, Object?>>())
      t['id']! as String,
  ];
  final colorTokens = (color['tokens']! as List<Object?>).cast<Map<String, Object?>>();
  final byName = {for (final t in colorTokens) t['name']! as String: t};

  String resolve(String name, String theme, [Set<String> seen = const {}]) {
    if (seen.contains(name)) throw FormatException('Alias cycle at $name');
    final token = byName[name];
    if (token == null) throw FormatException('Unknown color token: $name');
    final value = token['value'];
    final raw = value is Map ? value[theme] as String? : value as String?;
    if (raw == null) throw FormatException('Token $name has no value for theme $theme');
    final alias = RegExp(r'^\{([^}]+)\}$').firstMatch(raw.trim());
    if (alias != null) return resolve(alias.group(1)!, theme, {...seen, name});
    return raw;
  }

  final b = StringBuffer()
    ..writeln('// GENERATED CODE - DO NOT EDIT BY HAND.')
    ..writeln('// Source: $tokensPath. Regenerate with `melos run gen` (tool/gen_tokens.dart).')
    ..writeln()
    ..writeln("import 'package:material_ui/material_ui.dart';")
    ..writeln();

  // Colors.
  final fields = [for (final t in colorTokens) camelCase(t['name']! as String)];
  b
    ..writeln('/// Weitblick colors of one theme, available as a [ThemeExtension].')
    ..writeln('@immutable')
    ..writeln('final class WeitblickColors extends ThemeExtension<WeitblickColors> {')
    ..writeln('  /// Creates a color set.')
    ..writeln('  const new({');
  for (final f in fields) {
    b.writeln('    required this.$f,');
  }
  b.writeln('  });\n');
  for (final theme in themes) {
    b
      ..writeln('  /// Colors of the `$theme` theme.')
      ..writeln('  static const $theme = WeitblickColors(');
    for (final t in colorTokens) {
      final name = t['name']! as String;
      b.writeln('    ${camelCase(name)}: ${colorLiteral(resolve(name, theme))},');
    }
    b.writeln('  );\n');
  }
  for (final t in colorTokens) {
    final name = t['name']! as String;
    final value = t['value'];
    final usage = (t['usage'] as String?) ?? '';
    final alias = value is String ? ' Alias of `$value`.' : '';
    b
      ..write(docComment('`$name`: $usage$alias'))
      ..writeln('  final Color ${camelCase(name)};\n');
  }
  b
    ..writeln('  @override')
    ..writeln('  WeitblickColors copyWith({');
  for (final f in fields) {
    b.writeln('    Color? $f,');
  }
  b.writeln('  }) => WeitblickColors(');
  for (final f in fields) {
    b.writeln('    $f: $f ?? this.$f,');
  }
  b
    ..writeln('  );\n')
    ..writeln('  @override')
    ..writeln('  WeitblickColors lerp(WeitblickColors? other, double t) {')
    ..writeln('    if (other == null) return this;')
    ..writeln('    return WeitblickColors(');
  for (final f in fields) {
    b.writeln('      $f: Color.lerp($f, other.$f, t)!,');
  }
  b
    ..writeln('    );')
    ..writeln('  }\n')
    ..writeln('  @override')
    ..writeln('  bool operator ==(Object other) =>')
    ..writeln('      other is WeitblickColors &&')
    ..writeln(fields.map((f) => '      other.$f == $f').join(' &&\n'))
    ..writeln('      ;\n')
    ..writeln('  @override')
    ..writeln('  int get hashCode => Object.hashAll([${fields.join(', ')}]);')
    ..writeln('}\n');

  // Spacing.
  final spacing = ((json['spacing']! as Map<String, Object?>)['tokens']! as List<Object?>)
      .cast<Map<String, Object?>>();
  b
    ..writeln('/// Spacing on the 4 px grid, in logical pixels.')
    ..writeln('abstract final class WeitblickSpacing {');
  for (final t in spacing) {
    final name = t['name']! as String;
    b
      ..write(docComment('`$name`: ${t['usage'] ?? ''}'))
      ..writeln('  static const double ${camelCase(name)} = ${pxLiteral(t['value'])};\n');
  }
  b.writeln('}\n');

  // Radii.
  final radii = ((json['radius']! as Map<String, Object?>)['tokens']! as List<Object?>)
      .cast<Map<String, Object?>>();
  b
    ..writeln('/// Corner radii, in logical pixels.')
    ..writeln('abstract final class WeitblickRadii {');
  for (final t in radii) {
    final name = t['name']! as String;
    final field = camelCase(name.replaceFirst(RegExp('^radius-'), ''));
    b
      ..write(docComment('`$name`: ${t['usage'] ?? ''}'))
      ..writeln('  static const double $field = ${pxLiteral(t['value'])};\n');
  }
  b.writeln('}\n');

  // Fonts and text styles.
  final type = json['type']! as Map<String, Object?>;
  final families = (type['families']! as Map<String, Object?>).cast<String, String>();
  b
    ..writeln('/// Font families, bundled as assets of `package:$fontPackage`.')
    ..writeln('abstract final class WeitblickFonts {')
    ..writeln('  /// Package that bundles the fonts; pass it as `TextStyle.package`.')
    ..writeln("  static const String package = '$fontPackage';\n");
  for (final e in families.entries) {
    b
      ..writeln('  /// `${e.key}` family.')
      ..writeln("  static const String ${camelCase(e.key)} = '${familyName(e.value)}';\n");
  }
  b
    ..writeln('}\n')
    ..writeln('/// Text styles without color; the theme applies `ink` or `ink-muted`.')
    ..writeln('abstract final class WeitblickTextStyles {');
  for (final g in (type['groups']! as List<Object?>).cast<Map<String, Object?>>()) {
    final family = g['family']! as String;
    for (final s in (g['styles']! as List<Object?>).cast<Map<String, Object?>>()) {
      final name = s['name']! as String;
      final size = pxLiteral(s['fontSize']);
      final lineHeight = pxLiteral(s['lineHeight']);
      b
        ..writeln(
          '  /// `$name`: ${familyName(families[family]!)} $size/$lineHeight, '
          'weight ${s['fontWeight']}.',
        )
        ..writeln('  static const TextStyle ${camelCase(name)} = TextStyle(')
        ..writeln('    fontFamily: WeitblickFonts.${camelCase(family)},')
        ..writeln('    package: WeitblickFonts.package,')
        ..writeln('    fontSize: $size,')
        ..writeln('    height: $lineHeight / $size,')
        ..writeln('    leadingDistribution: TextLeadingDistribution.even,')
        ..writeln('    fontWeight: FontWeight.w${s['fontWeight']},')
        ..writeln('  );\n');
    }
  }
  b.writeln('}');
  return b.toString();
}
