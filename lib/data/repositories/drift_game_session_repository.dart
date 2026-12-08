import 'package:drift/drift.dart';
import 'package:english_edu/data/db/app_database.dart';
import 'package:english_edu/domain/repositories/game_session_repository.dart';
import 'package:english_edu/domain/value_objects/game_session.dart';

/// `GameSessionRepository` поверх Drift (Phase 57d, ADR-053).
final class DriftGameSessionRepository implements GameSessionRepository {
  /// Создаёт репозиторий поверх открытой базы.
  const DriftGameSessionRepository(this._db);

  final AppDatabase _db;

  @override
  Future<void> record(GameSession session) async {
    await _db
        .into(_db.gameSessions)
        .insert(
          GameSessionsCompanion.insert(
            gameType: session.gameType,
            completedAtUtc: session.completedAt.millisecondsSinceEpoch,
            accuracyPercent: Value(session.accuracyPercent),
            level: Value(session.level),
          ),
        );
  }

  @override
  Future<List<GameSession>> getAll() async {
    final rows = await (_db.select(
      _db.gameSessions,
    )..orderBy([(t) => OrderingTerm.asc(t.id)])).get();
    return [
      for (final row in rows)
        GameSession(
          gameType: row.gameType,
          completedAt: DateTime.fromMillisecondsSinceEpoch(
            row.completedAtUtc,
            isUtc: true,
          ),
          accuracyPercent: row.accuracyPercent,
          level: row.level,
        ),
    ];
  }
}
