import 'package:drift/native.dart';
import 'package:english_edu/data/db/app_database.dart';
import 'package:english_edu/data/repositories/drift_game_session_repository.dart';
import 'package:english_edu/domain/value_objects/game_session.dart';
import 'package:test/test.dart';

final _now = DateTime.utc(2026, 12, 8, 12);

void main() {
  late AppDatabase db;
  late DriftGameSessionRepository repo;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    repo = DriftGameSessionRepository(db);
  });

  tearDown(() => db.close());

  test('should_record_and_read_session', () async {
    await repo.record(
      GameSession(gameType: 'cloze', completedAt: _now, accuracyPercent: 100),
    );

    final all = await repo.getAll();
    expect(all, hasLength(1));
    expect(all.single.gameType, 'cloze');
    expect(all.single.accuracyPercent, 100);
    expect(all.single.completedAt, _now);
  });

  test('should_keep_insertion_order_and_nullable_fields', () async {
    await repo.record(
      GameSession(gameType: 'lesson', completedAt: _now, level: 'b1'),
    );
    await repo.record(GameSession(gameType: 'typing', completedAt: _now));

    final all = await repo.getAll();
    expect(all.map((s) => s.gameType), ['lesson', 'typing']);
    expect(all.first.level, 'b1');
    expect(all.last.accuracyPercent, isNull);
    expect(all.last.level, isNull);
  });
}
