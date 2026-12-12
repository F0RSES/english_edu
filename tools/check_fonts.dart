// CLI-инструмент: вывод в консоль — его назначение (Phase 63a).
// ignore_for_file: avoid_print
import 'dart:io';
import 'dart:typed_data';

/// Базовый диапазон кириллицы.
const _cyrillicStart = 0x0400;
const _cyrillicEnd = 0x04FF;

/// Русский алфавит А-я: обязательное ядро для магазина.
const _russianStart = 0x0410;
const _russianEnd = 0x044F;

/// Латиница A-z.
const _latinStart = 0x0041;
const _latinEnd = 0x007A;

/// Проверяет шрифты каталога на покрытие кириллицы и латиницы (Phase 63a).
///
/// Читает таблицу cmap (форматы 0/4/6/12) и считает покрытые символы
/// диапазонов 0x0400–0x04FF и 0x0041–0x007A. Шрифт проходит, если полностью
/// покрыты буквы: русский алфавит А-я (64) и латинские A-Z/a-z (52);
/// пунктуация между Z и a ([\]^_`) в критерий не входит.
/// Запуск: `dart run tools/check_fonts.dart [dir]` (по умолчанию assets/fonts).
void main(List<String> args) {
  final path = args.isEmpty ? 'assets/fonts' : args.first;
  final dir = Directory(path);
  if (!dir.existsSync()) {
    stderr.writeln('Directory not found: $path');
    exitCode = 1;
    return;
  }
  final files =
      dir
          .listSync()
          .whereType<File>()
          .where((f) => f.path.endsWith('.ttf') || f.path.endsWith('.otf'))
          .toList()
        ..sort((a, b) => a.path.compareTo(b.path));
  final passed = <String>[];
  for (final file in files) {
    final name = file.uri.pathSegments.last;
    try {
      final report = _check(file.readAsBytesSync());
      final ok = report.russian == 64 && report.latinLetters == 52;
      print(
        '$name: cyrillic ${report.cyrillic}/256, '
        'russian ${report.russian}/64, latin ${report.latin}/58, '
        'letters ${report.latinLetters}/52 '
        '-> ${ok ? 'PASS' : 'FAIL'}',
      );
      if (!ok) {
        print('  missing: ${report.missing}');
      }
      if (ok) {
        passed.add(name);
      }
    } on Object catch (error) {
      print('$name: ERROR $error');
    }
  }
  print('---');
  print('Passed (${passed.length}): ${passed.join(', ')}');
}

/// Считает покрытые символы трёх диапазонов по всем подтаблицам cmap.
({int cyrillic, int russian, int latin, int latinLetters, String missing})
_check(Uint8List bytes) {
  final data = ByteData.sublistView(bytes);
  final numTables = data.getUint16(4);
  int? cmapOffset;
  for (var i = 0; i < numTables; i++) {
    final record = 12 + i * 16;
    final tag = String.fromCharCodes(bytes.sublist(record, record + 4));
    if (tag == 'cmap') {
      cmapOffset = data.getUint32(record + 8);
      break;
    }
  }
  if (cmapOffset == null) {
    throw const FormatException('no cmap table');
  }
  final subCount = data.getUint16(cmapOffset + 2);
  final subtables = <_Subtable>[];
  for (var i = 0; i < subCount; i++) {
    final record = cmapOffset + 4 + i * 8;
    final offset = cmapOffset + data.getUint32(record + 4);
    subtables.add(_Subtable(data, offset));
  }
  bool has(int code) => subtables.any((s) => s.covers(code));
  final missing = <int>[];
  int count(int from, int to, {bool track = false}) {
    var n = 0;
    for (var c = from; c <= to; c++) {
      if (has(c)) {
        n++;
      } else if (track) {
        missing.add(c);
      }
    }
    return n;
  }

  // Буквы латиницы: A-Z и a-z, без пунктуации 0x005B–0x0060.
  final latinLetters =
      count(0x0041, 0x005A, track: true) + count(0x0061, 0x007A, track: true);
  return (
    cyrillic: count(_cyrillicStart, _cyrillicEnd),
    russian: count(_russianStart, _russianEnd, track: true),
    latin: count(_latinStart, _latinEnd),
    latinLetters: latinLetters,
    missing: missing.map(String.fromCharCode).join(),
  );
}

/// Подтаблица cmap: формат 0/4/6/12, остальные — не покрыто.
class _Subtable {
  _Subtable(this._data, this._offset) : _format = _data.getUint16(_offset) {
    if (_format == 4) {
      _segCount = _data.getUint16(_offset + 6) ~/ 2;
    } else if (_format == 12) {
      _groups = _data.getUint32(_offset + 12);
    }
  }

  final ByteData _data;
  final int _offset;
  final int _format;
  int _segCount = 0;
  int _groups = 0;

  /// Покрыт ли символ [code] (ненулевой glyph id).
  bool covers(int code) {
    switch (_format) {
      case 0:
        return code <= 255 && _data.getUint8(_offset + 6 + code) != 0;
      case 4:
        return _coversFormat4(code);
      case 6:
        final first = _data.getUint16(_offset + 6);
        final count = _data.getUint16(_offset + 8);
        if (code < first || code >= first + count) {
          return false;
        }
        return _data.getUint16(_offset + 10 + (code - first) * 2) != 0;
      case 12:
        return _coversFormat12(code);
      default:
        return false;
    }
  }

  bool _coversFormat4(int code) {
    final endBase = _offset + 14;
    final startBase = endBase + _segCount * 2 + 2;
    final deltaBase = startBase + _segCount * 2;
    final rangeBase = deltaBase + _segCount * 2;
    for (var i = 0; i < _segCount; i++) {
      final end = _data.getUint16(endBase + i * 2);
      if (code > end) {
        continue;
      }
      final start = _data.getUint16(startBase + i * 2);
      if (code < start) {
        return false;
      }
      final delta = _data.getInt16(deltaBase + i * 2);
      final rangeOffset = _data.getUint16(rangeBase + i * 2);
      int glyph;
      if (rangeOffset == 0) {
        glyph = (code + delta) & 0xFFFF;
      } else {
        final address = rangeBase + i * 2 + rangeOffset + (code - start) * 2;
        glyph = _data.getUint16(address);
        if (glyph != 0) {
          glyph = (glyph + delta) & 0xFFFF;
        }
      }
      return glyph != 0;
    }
    return false;
  }

  bool _coversFormat12(int code) {
    for (var i = 0; i < _groups; i++) {
      final record = _offset + 16 + i * 12;
      final start = _data.getUint32(record);
      final end = _data.getUint32(record + 4);
      if (code < start) {
        return false;
      }
      if (code <= end) {
        final glyph = _data.getUint32(record + 8) + (code - start);
        return glyph != 0;
      }
    }
    return false;
  }
}
