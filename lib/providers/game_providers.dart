// lib/providers/game_providers.dart
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vargy_buzzer/services/game_service.dart';
import 'package:vargy_buzzer/models/game_session.dart';

// 1. Provider για το GameService (Dependency Injection)
// Αυτό μας δίνει πρόσβαση στις μεθόδους createSession, joinSession
final gameServiceProvider = Provider<GameService>((ref) {
  return GameService();
});

// 2. StreamProvider για το τρέχον Session (θα το χρησιμοποιήσουμε στο Lobby)
// Χρησιμοποιούμε .family επειδή χρειαζόμαστε το roomId ως παράμετρο
final sessionStreamProvider = StreamProvider.family<GameSession, String>((
  ref,
  roomId,
) {
  final gameService = ref.watch(gameServiceProvider);
  return gameService.sessionStream(roomId);
});
