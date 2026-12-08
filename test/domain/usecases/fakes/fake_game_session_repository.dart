import 'package:english_edu/domain/repositories/game_session_repository.dart';
import 'package:english_edu/domain/value_objects/game_session.dart';

/// In-memory game session repository for tests.
final class FakeGameSessionRepository implements GameSessionRepository {
  /// Creates a journal with optional initial [sessions].
  FakeGameSessionRepository([List<GameSession>? sessions])
    : _sessions = [...?sessions];

  final List<GameSession> _sessions;

  /// Recorded sessions for assertions.
  List<GameSession> get sessions => _sessions;

  @override
  Future<void> record(GameSession session) async => _sessions.add(session);

  @override
  Future<List<GameSession>> getAll() async => List.of(_sessions);
}
