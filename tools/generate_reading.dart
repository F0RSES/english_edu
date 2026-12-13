import 'dart:async';
import 'dart:convert';
import 'dart:io';

/// Прокси AI (ADR-019): ключ модели живёт на воркере, клиент его не знает.
const _proxyUrl = 'https://english-edu-ai.forses17.workers.dev/';

/// Тип запроса генерации текстов для чтения (Phase 65c).
const _generateType = 'generate_reading';

/// Уровни CEFR: все комбинации со всеми темами.
const _levels = ['A1', 'A2', 'B1', 'B2', 'C1', 'C2'];

/// Темы текстов «Чтения» (Phase 65c).
const _topics = [
  'Путешествие',
  'Семья',
  'Технологии',
  'Природа',
  'Еда',
  'Работа',
];

const _requestDelay = Duration(milliseconds: 200);
const _attempts = 2;
const _requestTimeout = Duration(seconds: 60);

/// Чекпоинт: обработанные комбинации level|topic переживают обрыв.
const _checkpointPath = 'reading_checkpoint.json';

const _seedPath = 'assets/seed/reading_v2.json';
const _limitFlag = '--limit=';

/// Границы объёма текста в словах (требование Phase 65c).
const _minWords = 100;
const _maxWords = 200;

/// Генерирует тексты «Чтения» A1–C2 через AI-прокси (Phase 65c).
///
/// Запуск: `dart run tools/generate_reading.dart [--limit=N]`
/// (--limit — число комбинаций для dry-run).
///
/// Worker должен поддерживать тип `generate_reading` (добавляет владелец,
/// BL-152). Вход: `{type, level, topic}`. Промпт для Worker:
///
/// «Ты — автор учебных текстов для чтения. Напиши один связный текст
/// 100–200 слов для уровня {level} (A1, A2, B1, B2, C1, C2) на тему
/// {topic} (Путешествие, Семья, Технологии, Природа, Еда, Работа).
/// Лексика и грамматика строго соответствуют уровню. Верни СТРОГО JSON:
/// {"title": "заголовок", "text": "английский текст",
/// "translation": "полный русский перевод", "level": "уровень",
/// "topic": "тема"}».
///
/// Скрипт проходит все комбинации уровней и тем, валидирует ответ
/// (title/text/translation непустые, level/topic совпадают с запросом,
/// 100–200 слов), дедуплицирует по title+text без учёта регистра, сливает
/// с существующим reading_v2.json (существующие тексты сохраняются),
/// присваивает последовательные id и пишет seed со schemaVersion 2.
/// После каждого запроса — чекпоинт; повторный запуск продолжает с места
/// обрыва. Retry 1 раз при ошибке, задержка 200 мс между запросами.
///
/// Стартовый контент v2 создан без Worker (сеть недоступна в среде
/// разработки); скрипт — инструмент пополнения/регенерации.
Future<void> main(List<String> args) async {
  final limit = _limit(args);
  final existing = _readExisting();
  final checkpoint = _readCheckpoint();
  final seen = {
    for (final s in existing) _dedupKey('${s['title']}', '${s['text']}'),
  };
  final collected = <Map<String, Object?>>[...existing];

  final client = HttpClient()..connectionTimeout = const Duration(seconds: 30);
  var processed = 0;
  try {
    for (final level in _levels) {
      for (final topic in _topics) {
        if (limit != null && processed >= limit) {
          break;
        }
        final key = '$level|$topic';
        if (checkpoint.contains(key)) {
          continue;
        }
        processed++;
        try {
          final story = await _request(client, level, topic);
          final title = '${story['title']}'.trim();
          final text = '${story['text']}'.trim();
          if (seen.add(_dedupKey(title, text))) {
            collected.add({
              'title': title,
              'text': text,
              'translation': '${story['translation']}'.trim(),
              'level': level.toLowerCase(),
              'topic': topic,
            });
          }
          checkpoint.add(key);
          _writeCheckpoint(checkpoint);
          stdout.writeln('$key: +1 (total ${collected.length})');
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
  final payload = {'schemaVersion': 2, 'stories': collected};
  await File(
    _seedPath,
  ).writeAsString('${const JsonEncoder.withIndent('  ').convert(payload)}\n');
  stdout.writeln('Wrote ${collected.length} stories to $_seedPath');
}

int? _limit(List<String> args) {
  for (final arg in args) {
    if (arg.startsWith(_limitFlag)) {
      return int.tryParse(arg.substring(_limitFlag.length));
    }
  }
  return null;
}

/// Ключ дедупликации: title+text без учёта регистра (паттерн merge_stories).
String _dedupKey(String title, String text) =>
    '${title.toLowerCase()}|${text.toLowerCase()}';

List<Map<String, Object?>> _readExisting() {
  final file = File(_seedPath);
  if (!file.existsSync()) {
    return [];
  }
  final decoded = jsonDecode(file.readAsStringSync());
  if (decoded is! Map<String, Object?> || decoded['stories'] is! List) {
    return [];
  }
  return [
    for (final item in decoded['stories']! as List)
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

/// Запрашивает текст для комбинации; одна повторная попытка при ошибке.
Future<Map<String, Object?>> _request(
  HttpClient client,
  String level,
  String topic,
) async {
  Object? lastError;
  for (var attempt = 1; attempt <= _attempts; attempt++) {
    try {
      final body = await _post(client, level, topic);
      return _parse(body, level, topic);
    } on Object catch (error) {
      lastError = error;
    }
  }
  throw HttpException('generation failed: $lastError');
}

Future<String> _post(HttpClient client, String level, String topic) async {
  final request = await client.postUrl(Uri.parse(_proxyUrl));
  request.headers.contentType = ContentType.json;
  request.write(
    jsonEncode({'type': _generateType, 'level': level, 'topic': topic}),
  );
  final response = await request.close().timeout(_requestTimeout);
  if (response.statusCode != 200) {
    throw HttpException('proxy status ${response.statusCode}');
  }
  return await response.transform(utf8.decoder).join();
}

/// Валидирует ответ: объект с title/text/translation, level/topic совпадают
/// с запросом (модель иногда меняет регистр или формулировку), объём текста
/// 100–200 слов.
Map<String, Object?> _parse(String body, String level, String topic) {
  final decoded = jsonDecode(body);
  if (decoded is! Map<String, Object?>) {
    throw const FormatException('expected object with title/text');
  }
  final title = decoded['title'];
  final text = decoded['text'];
  final translation = decoded['translation'];
  if (title is! String ||
      title.trim().isEmpty ||
      text is! String ||
      text.trim().isEmpty ||
      translation is! String ||
      translation.trim().isEmpty) {
    throw const FormatException('title/text/translation must be non-empty');
  }
  final itemLevel = '${decoded['level'] ?? level}'.toLowerCase();
  final itemTopic = '${decoded['topic'] ?? topic}';
  if (itemLevel != level.toLowerCase() || itemTopic != topic) {
    throw const FormatException('level/topic mismatch');
  }
  final words = text.trim().split(RegExp(r'\s+')).length;
  if (words < _minWords || words > _maxWords) {
    throw FormatException('word count $words outside $_minWords-$_maxWords');
  }
  return {'title': title, 'text': text, 'translation': translation};
}
