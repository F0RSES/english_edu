import 'package:english_edu/core/theme/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:markdown/markdown.dart' as md;

/// Отступ текста списка от маркера (Phase 45).
const _listIndent = 24.0;

/// Радиус скругления блока кода (Phase 45).
const _codeBlockRadius = 12.0;

/// Внутренний отступ блока кода.
const _codeBlockPadding = EdgeInsets.all(12);

/// Вертикальный отступ между блоками Markdown.
const _blockSpacing = 8.0;

/// Markdown-рендер ответа ассистента (Phase 45, ADR-047).
///
/// Формат ответов модели — Markdown (жирный, списки, код, таблицы);
/// пользовательские сообщения остаются обычным Text. Стили наследуют
/// тему: текст onSurface, ключевые слова — мягкий фиолетовый/w600
/// (Phase 48, по brightness темы), блоки кода — surfaceContainerLow со
/// скруглением и тонкой рамкой (фон отличим от пузыря
/// surfaceContainerHighest). Длинные строки код-блоков переносятся по
/// словам на новую строку (Phase 64c): горизонтальный скролл пакета
/// отключён кастомным builder'ом тега `pre`, ширина блока — 100%.
/// Ссылки инертны: onTapLink не задан, пакет не открывает URL сам.
class AssistantMarkdown extends StatelessWidget {
  /// Создаёт рендер для [data] — Markdown-текста ответа ассистента.
  const AssistantMarkdown({required this.data, super.key});

  /// Markdown-текст ответа.
  final String data;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final base = Theme.of(context).textTheme.bodyMedium;
    final textStyle = base?.copyWith(color: scheme.onSurface);
    final strongColor = AppColors.accentPurple(context);
    final codeStyle = textStyle?.copyWith(
      fontFamily: 'monospace',
      backgroundColor: scheme.surfaceContainerLow,
    );
    return MarkdownBody(
      data: data,
      // Код-блоки переносятся по словам вместо горизонтального скролла
      // (64c): пакетный builder 'pre' заменяется своим.
      builders: {'pre': _WrappingCodeBuilder(codeStyle: codeStyle)},
      styleSheet: MarkdownStyleSheet(
        p: textStyle,
        // Phase 48: мягкий фиолетовый акцент, читаемый в обеих темах.
        strong: textStyle?.copyWith(
          color: strongColor,
          fontWeight: FontWeight.w600,
        ),
        em: textStyle?.copyWith(fontStyle: FontStyle.italic),
        a: textStyle?.copyWith(color: scheme.primary),
        code: codeStyle,
        codeblockPadding: _codeBlockPadding,
        codeblockDecoration: BoxDecoration(
          // Phase 47: фон отличим от пузыря (surfaceContainerHighest).
          color: scheme.surfaceContainerLow,
          borderRadius: BorderRadius.circular(_codeBlockRadius),
          border: Border.all(color: scheme.outlineVariant),
        ),
        listIndent: _listIndent,
        listBullet: textStyle,
        blockSpacing: _blockSpacing,
        tableHead: textStyle?.copyWith(fontWeight: FontWeight.bold),
        tableBody: textStyle,
        tableBorder: TableBorder.all(color: scheme.outlineVariant),
      ),
    );
  }
}

/// Код-блок с переносом по словам (Phase 64c).
///
/// Пакет по умолчанию оборачивает `pre` в горизонтальный
/// SingleChildScrollView; этот builder возвращает обычный Text с
/// softWrap на всю ширину блока. Декорацию (фон/рамка/скругление)
/// пакет применяет сам в visitElementAfter. preferredStyle для 'pre'
/// у пакета — стиль абзаца, поэтому code-стиль передаётся явно.
class _WrappingCodeBuilder extends MarkdownElementBuilder {
  _WrappingCodeBuilder({required this.codeStyle});

  final TextStyle? codeStyle;

  @override
  Widget? visitText(md.Text text, TextStyle? preferredStyle) {
    // Пакетный formatText обрезает один хвостовой перевод строки.
    final code = text.text.replaceAll(RegExp(r'\n$'), '');
    return Padding(
      padding: _codeBlockPadding,
      child: SizedBox(
        width: double.infinity,
        child: Text(code, softWrap: true, style: codeStyle),
      ),
    );
  }
}
