// lib/models/game_session.dart
import 'package:cloud_firestore/cloud_firestore.dart';

enum GameStatus { waiting, active, reveal, finished }

class Player {
  final String id;
  final String name;
  final int score;

  Player({required this.id, required this.name, required this.score});

  factory Player.fromJson(String id, Map<String, dynamic> data) {
    return Player(
      id: id,
      name: data['name'] ?? 'Unknown',
      score: data['score'] ?? 0,
    );
  }
}

class GameSession {
  final String id;
  final String hostId;
  final GameStatus status;
  final String category; // ΝΕΟ: Η κατηγορία
  final bool?
  currentRoundCorrectAnswer; // ΝΕΟ: Η σωστή απάντηση που όρισε ο Host
  final Map<String, bool>
  currentAnswers; // ΝΕΟ: Οι απαντήσεις των παικτών (ID -> Answer)
  final List<Player> players;

  GameSession({
    required this.id,
    required this.hostId,
    required this.status,
    required this.category,
    this.currentRoundCorrectAnswer,
    required this.currentAnswers,
    required this.players,
  });

  factory GameSession.fromSnapshot(DocumentSnapshot doc) {
    Map<String, dynamic> data = doc.data() as Map<String, dynamic>;

    var playersMap = data['players'] as Map<String, dynamic>? ?? {};
    List<Player> playersList = [];
    playersMap.forEach((key, value) {
      playersList.add(Player.fromJson(key, value));
    });

    return GameSession(
      id: doc.id,
      hostId: data['hostId'] ?? '',
      status: _parseStatus(data['status']),
      category: data['category'] ?? 'Γενικές Γνώσεις',
      currentRoundCorrectAnswer: data['currentRoundCorrectAnswer'],
      currentAnswers: Map<String, bool>.from(data['currentAnswers'] ?? {}),
      players: playersList,
    );
  }

  static GameStatus _parseStatus(String? status) {
    switch (status) {
      case 'ACTIVE':
        return GameStatus.active;
      case 'REVEAL':
        return GameStatus.reveal;
      case 'FINISHED':
        return GameStatus.finished;
      default:
        return GameStatus.waiting;
    }
  }
}
