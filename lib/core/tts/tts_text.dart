/// Подготовка текста к озвучке (Phase 76b, ADR-073).
///
/// Функции публичные и чистые (без Flutter): переиспользуются кнопкой
/// «Прослушать» в чате и голосовым режимом Phase 76c.
library;

final RegExp _imagePattern = RegExp(r'!\[([^\]]*)\]\([^)]*\)');
final RegExp _linkPattern = RegExp(r'\[([^\]]*)\]\([^)]*\)');
final RegExp _fencePattern = RegExp(
  r'^[ \t]*(?:`{3,}|~{3,})[^\n]*',
  multiLine: true,
);
final RegExp _blockquotePattern = RegExp(
  r'^[ \t]*(?:>[ \t]*)+',
  multiLine: true,
);
final RegExp _headingPattern = RegExp(r'^[ \t]*#{1,6}[ \t]+', multiLine: true);
final RegExp _listPattern = RegExp(
  r'^[ \t]*(?:[-*+][ \t]+|\d+[.)][ \t]+)',
  multiLine: true,
);
final RegExp _spacesPattern = RegExp(r'[ \t]+');
final RegExp _blankLinesPattern = RegExp(r'\n{2,}');

/// Убирает Markdown-разметку из [text], оставляя произносимый текст.
///
/// Изображения `![alt](url)` → alt, ссылки `[text](url)` → text; строки
/// ограждений код-блоков (```/~~~) удаляются, содержимое сохраняется (примеры
/// предложений нужно произносить); inline-код, заголовки, цитаты и маркеры
/// списков (`-`, `*`, `+`, `1.`, `1)`) снимаются, текст остаётся; маркеры
/// акцента `*`, `_`, `#`, `~~` и обратные кавычки удаляются.
///
/// Ограничения (приняты, ADR-073): `_` внутри слов (snake_case) тоже
/// удаляется; горизонтальные линейки и reference-ссылки не разбираются.
String stripMarkdownForTts(String text) {
  var result = text;
  // Изображения раньше ссылок: иначе ссылочный regex съест только alt,
  // оставив восклицательный знак.
  result = result.replaceAllMapped(_imagePattern, (m) => m.group(1)!);
  result = result.replaceAllMapped(_linkPattern, (m) => m.group(1)!);
  result = result.replaceAll(_fencePattern, '');
  result = result.replaceAll('`', '');
  result = result.replaceAll(_blockquotePattern, '');
  result = result.replaceAll(_headingPattern, '');
  result = result.replaceAll(_listPattern, '');
  // Парные маркеры раньше одиночных: '**' не должен оставить '*'.
  result = result
      .replaceAll('**', '')
      .replaceAll('__', '')
      .replaceAll('~~', '')
      .replaceAll('*', '')
      .replaceAll('_', '')
      .replaceAll('#', '');
  result = result.replaceAll(_spacesPattern, ' ');
  result = result.replaceAll(_blankLinesPattern, '\n');
  return result.trim();
}

/// Разбивает очищенный [text] на предложения для последовательного синтеза.
///
/// Границы — `.`, `!`, `?` перед пробелом и переносы строк; пунктуация
/// сохраняется (движок использует её для просодии). Разбиение наивное:
/// аббревиатуры («e.g.», «Mr.») считаются концом предложения — принято
/// владельцем (ADR-073). Десятичные числа («3.14») не режутся: после точки
/// нет пробела. Пустые части отбрасываются.
List<String> splitTtsSentences(String text) {
  final parts = text.split(RegExp(r'(?<=[.!?])\s+|\n+'));
  final sentences = <String>[];
  for (final part in parts) {
    final trimmed = part.trim();
    if (trimmed.isNotEmpty) {
      sentences.add(trimmed);
    }
  }
  return sentences;
}
