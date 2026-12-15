import 'package:english_edu/core/tts/tts_text.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('stripMarkdownForTts', () {
    test('should_remove_emphasis_markers_when_bold_italic', () {
      expect(
        stripMarkdownForTts('**bold** and *italic* and _under_ and __strong__'),
        'bold and italic and under and strong',
      );
    });

    test('should_remove_strikethrough_when_tilde_markers', () {
      expect(stripMarkdownForTts('~~old~~ new'), 'old new');
    });

    test('should_remove_heading_markers_when_hashes', () {
      expect(stripMarkdownForTts('## Title\nBody text'), 'Title\nBody text');
    });

    test('should_remove_blockquote_markers_when_gt', () {
      expect(stripMarkdownForTts('> quoted line\n> more'), 'quoted line\nmore');
    });

    test('should_keep_link_text_when_url_link', () {
      expect(
        stripMarkdownForTts('See [the docs](https://example.com/x) now'),
        'See the docs now',
      );
    });

    test('should_keep_alt_text_when_image', () {
      expect(
        stripMarkdownForTts('Look: ![cat photo](https://x.dev/y.png)!'),
        'Look: cat photo!',
      );
    });

    test('should_remove_backticks_when_inline_code', () {
      expect(stripMarkdownForTts('Use `print` here'), 'Use print here');
    });

    test('should_remove_fences_but_keep_content_when_code_block', () {
      expect(
        stripMarkdownForTts('Example:\n```dart\nI like tea.\n```\nDone.'),
        'Example:\nI like tea.\nDone.',
      );
    });

    test('should_remove_tilde_fences_when_code_block', () {
      expect(stripMarkdownForTts('~~~\nHello world.\n~~~'), 'Hello world.');
    });

    test('should_remove_markers_but_keep_text_when_unordered_list', () {
      expect(
        stripMarkdownForTts('- one\n- two\n* three\n+ four'),
        'one\ntwo\nthree\nfour',
      );
    });

    test('should_remove_markers_but_keep_text_when_ordered_list', () {
      expect(
        stripMarkdownForTts('1. first\n2. second\n3) third'),
        'first\nsecond\nthird',
      );
    });

    test('should_keep_indented_text_when_nested_list', () {
      expect(stripMarkdownForTts('  - nested item'), 'nested item');
    });

    test('should_strip_all_markers_when_mixed_markdown', () {
      const source =
          '## Rule\n'
          '> **Important:** use _articles_.\n'
          '- [a link](https://x.dev)\n'
          '1. `code` word\n'
          '~~skip~~ keep';
      expect(
        stripMarkdownForTts(source),
        'Rule\nImportant: use articles.\na link\ncode word\nskip keep',
      );
    });

    test('should_return_empty_when_only_markers', () {
      expect(stripMarkdownForTts('***\n###\n> '), '');
    });

    test('should_keep_plain_text_when_no_markdown', () {
      expect(stripMarkdownForTts('Hello world'), 'Hello world');
    });

    test('should_keep_punctuation_when_sentences', () {
      expect(stripMarkdownForTts('Great! Really? Yes.'), 'Great! Really? Yes.');
    });

    test('should_return_empty_when_empty_input', () {
      expect(stripMarkdownForTts(''), '');
      expect(stripMarkdownForTts('   \n  '), '');
    });
  });

  group('splitTtsSentences', () {
    test('should_split_by_punctuation_when_multiple_sentences', () {
      expect(splitTtsSentences('One. Two! Three?'), ['One.', 'Two!', 'Three?']);
    });

    test('should_split_by_newlines_when_paragraphs', () {
      expect(splitTtsSentences('First line\nSecond line'), [
        'First line',
        'Second line',
      ]);
    });

    test('should_return_single_when_no_punctuation', () {
      expect(splitTtsSentences('just words'), ['just words']);
    });

    test('should_drop_empty_parts_when_blank_lines', () {
      expect(splitTtsSentences('Hello.\n\n\nWorld.'), ['Hello.', 'World.']);
    });

    test('should_return_empty_when_blank_input', () {
      expect(splitTtsSentences(''), isEmpty);
      expect(splitTtsSentences('   \n  '), isEmpty);
    });

    test('should_not_split_when_decimal_number', () {
      expect(splitTtsSentences('Pi is 3.14 exactly'), ['Pi is 3.14 exactly']);
    });

    test('should_keep_ellipsis_when_splitting_after_it', () {
      expect(splitTtsSentences('Wait... Then go.'), ['Wait...', 'Then go.']);
    });

    test('should_split_naively_when_abbreviation', () {
      // Принятое ограничение (ADR-073): «e.g.» режется как конец предложения.
      expect(splitTtsSentences('Use it, e.g. here.'), [
        'Use it, e.g.',
        'here.',
      ]);
    });
  });
}
