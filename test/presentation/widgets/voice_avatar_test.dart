import 'package:english_edu/domain/value_objects/shop_catalog.dart';
import 'package:english_edu/domain/value_objects/shop_item_type.dart';
import 'package:english_edu/presentation/widgets/voice_avatar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('should_have_unique_avatars_when_all_voices_rendered', (
    tester,
  ) async {
    final voiceIds = ShopCatalog.items
        .where((item) => item.type == ShopItemType.ttsVoice)
        .map((item) => item.id)
        .toList();
    expect(voiceIds, hasLength(7));

    final specs = <String>{};
    for (final id in voiceIds) {
      await tester.pumpWidget(
        MaterialApp(home: VoiceAvatar(itemId: id, size: 48)),
      );
      final avatar = tester.widget<CircleAvatar>(find.byType(CircleAvatar));
      final icon = tester.widget<Icon>(find.byType(Icon));
      specs.add('${icon.icon}|${avatar.backgroundColor}');
    }
    // У каждого из 7 голосов своя пара иконка+цвет (Phase 74).
    expect(specs, hasLength(7));
  });

  testWidgets('should_render_fallback_when_id_unknown', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: VoiceAvatar(itemId: 'voice_unknown', size: 48)),
    );

    expect(find.byType(CircleAvatar), findsOneWidget);
    expect(find.byIcon(Icons.person), findsOneWidget);
  });

  testWidgets('should_render_in_both_themes_when_voice_avatar_shown', (
    tester,
  ) async {
    for (final theme in [ThemeData.light(), ThemeData.dark()]) {
      await tester.pumpWidget(
        MaterialApp(
          theme: theme,
          home: const VoiceAvatar(itemId: 'voice_standard', size: 48),
        ),
      );
      final avatar = tester.widget<CircleAvatar>(find.byType(CircleAvatar));
      expect(avatar.backgroundColor, isNotNull);
      expect(find.byType(Icon), findsOneWidget);
    }
  });
}
