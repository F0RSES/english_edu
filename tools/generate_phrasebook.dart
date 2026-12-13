import 'dart:async';
import 'dart:convert';
import 'dart:io';

/// Прокси AI (ADR-019): ключ модели живёт на воркере, клиент его не знает.
const _proxyUrl = 'https://english-edu-ai.forses17.workers.dev/';

/// Тип запроса генерации фраз разговорника (Phase 65b).
const _generateType = 'generate_phrases';

/// Уровни CEFR: все комбинации со всеми разделами.
const _levels = ['A1', 'A2', 'B1', 'B2', 'C1', 'C2'];

/// Разделы разговорника: имена совпадают с категориями в приложении.
const _categories = [
  'Приветствия',
  'Ресторан',
  'Аэропорт',
  'Покупки',
  'Идиомы',
  'Small talk',
  'Деловые переговоры',
];

const _requestDelay = Duration(milliseconds: 200);
const _attempts = 2;
const _requestTimeout = Duration(seconds: 60);

/// Чекпоинт: обработанные комбинации level|category переживают обрыв.
const _checkpointPath = 'phrasebook_checkpoint.json';

const _seedPath = 'assets/seed/phrasebook_v2.json';
const _limitFlag = '--limit=';

/// Генерирует фразы разговорника A1–C2 через AI-прокси (Phase 65b).
///
/// Запуск: `dart run tools/generate_phrasebook.dart [--limit=N]`
/// (--limit — число комбинаций для dry-run).
///
/// Worker должен поддерживать тип `generate_phrases` (добавляет владелец,
/// BL-150). Промпт для Worker:
///
/// «Ты — составитель разговорника. Сгенерируй 20 живых, полезных фраз для
/// уровня {level} (A1, A2, B1, B2, C1, C2) на тему {category} (Приветствия,
/// В ресторане, В аэропорту, Small talk, Деловые переговоры и т.д.).
/// Верни СТРОГО JSON: {"phrases": [{"en": "фраза на английском",
/// "ru": "перевод", "category": "категория", "level": "уровень"}]}».
///
/// Скрипт проходит все комбинации уровней и разделов, валидирует ответ
/// (en/ru непустые, level/category совпадают с запросом), дедуплицирует
/// по en без учёта регистра, сливает с существующим phrasebook_v2.json
/// (существующие фразы сохраняются), присваивает последовательные id и
/// пишет seed со schemaVersion 2. После каждого запроса — чекпоинт;
/// повторный запуск продолжает с места обрыва. Retry 1 раз при ошибке,
/// задержка 200 мс между запросами.
///
/// Стартовый контент v2 создан без Worker (сеть недоступна в среде
/// разработки); скрипт — инструмент пополнения/регенерации.
Future<void> main(List<String> args) async {
  final limit = _limit(args);
  final existing = _readExisting();
  final checkpoint = _readCheckpoint();
  final seen = {for (final p in existing) '${p['phrase']}'.toLowerCase()};
  final collected = <Map<String, Object?>>[...existing];

  final client = HttpClient()..connectionTimeout = const Duration(seconds: 30);
  var processed = 0;
  try {
    for (final level in _levels) {
      for (final category in _categories) {
        if (limit != null && processed >= limit) {
          break;
        }
        final key = '$level|$category';
        if (checkpoint.contains(key)) {
          continue;
        }
        processed++;
        try {
          final phrases = await _request(client, level, category);
          for (final item in phrases) {
            final en = '${item['en']}'.trim();
            final ru = '${item['ru']}'.trim();
            if (en.isEmpty || ru.isEmpty) {
              continue;
            }
            if (!seen.add(en.toLowerCase())) {
              continue;
            }
            collected.add({
              'phrase': en,
              'translation': ru,
              'category': category,
              'level': level.toLowerCase(),
            });
          }
          checkpoint.add(key);
          _writeCheckpoint(checkpoint);
          stdout.writeln(
            '$key: +${phrases.length} (total ${collected.length})',
          );
        } on Object catch (error) {
          stderr.writeln('$key FAILED: $error');
        }
        await Future<void>.delayed(_requestDelay);
      }
    }
  } finally {
    client.close(force: true);
  }

  for (var i = 0; i < collected.length; i++) {
    collected[i]['id'] = i + 1;
  }
  final payload = {'schemaVersion': 2, 'phrases': collected};
  await File(
    _seedPath,
  ).writeAsString('${const JsonEncoder.withIndent('  ').convert(payload)}\n');
  stdout.writeln('Wrote ${collected.length} phrases to $_seedPath');
}

int? _limit(List<String> args) {
  for (final arg in args) {
    if (arg.startsWith(_limitFlag)) {
      return int.tryParse(arg.substring(_limitFlag.length));
    }
  }
  return null;
}

List<Map<String, Object?>> _readExisting() {
  final file = File(_seedPath);
  if (!file.existsSync()) {
    return [];
  }
  final decoded = jsonDecode(file.readAsStringSync());
  if (decoded is! Map<String, Object?> || decoded['phrases'] is! List) {
    return [];
  }
  return [
    for (final item in decoded['phrases']! as List)
      if (item is Map<String, Object?>) item,
  ];
}

Set<String> _readCheckpoint() {
  final file = File(_checkpointPath);
  if (!file.existsSync()) {
    return {};
  }
  final decoded = jsonDecode(file.readAsStringSync());
  if (decoded is! Map<String, Object?> || decoded['processed'] is! List) {
    return {};
  }
  return {for (final item in decoded['processed']! as List) '$item'};
}

void _writeCheckpoint(Set<String> processed) {
  File(_checkpointPath)
      .writeAsStringSync(jsonEncode({'processed': processed.toList()}));
}

/// Запрашивает фразы для комбинации; одна повторная попытка при ошибке.
Future<List<Map<String, Object?>>> _request(
  HttpClient client,
  String level,
  String category,
) async {
  Object? lastError;
  for (var attempt = 1; attempt <= _attempts; attempt++) {
    try {
      final body = await _post(client, level, category);
      return _parse(body, level, category);
    } on Object catch (error) {
      lastError = error;
    }
  }
  throw HttpException('generation failed: $lastError');
}

Future<String> _post(HttpClient client, String level, String category) async {
  final request = await client.postUrl(Uri.parse(_proxyUrl));
  request.headers.contentType = ContentType.json;
  request.write(
    jsonEncode({'type': _generateType, 'level': level, 'category': category}),
  );
  final response = await request.close().timeout(_requestTimeout);
  if (response.statusCode != 200) {
    throw HttpException('proxy status ${response.statusCode}');
  }
  return await response.transform(utf8.decoder).join();
}

/// Валидирует ответ: объект с phrases, en/ru непустые, level/category
/// совпадают с запросом (модель иногда меняет регистр или формулировку).
List<Map<String, Object?>> _parse(String body, String level, String category) {
  final decoded = jsonDecode(body);
  if (decoded is! Map<String, Object?> || decoded['phrases'] is! List) {
    throw const FormatException('expected object with phrases');
  }
  final result = <Map<String, Object?>>[];
  for (final item in decoded['phrases']! as List) {
    if (item is! Map<String, Object?>) {
      continue;
    }
    final en = item['en'];
    final ru = item['ru'];
    if (en is! String ||
        en.trim().isEmpty ||
        ru is! String ||
        ru.trim().isEmpty) {
      continue;
    }
    final itemLevel = '${item['level'] ?? level}'.toLowerCase();
    final itemCategory = '${item['category'] ?? category}';
    if (itemLevel != level.toLowerCase() || itemCategory != category) {
      continue;
    }
    result.add({'en': en, 'ru': ru});
  }
  if (result.isEmpty) {
    throw const FormatException('no valid phrases in response');
  }
  return result;
}
