// lib/screens/lobby_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vargy_buzzer/models/game_session.dart';
import 'package:vargy_buzzer/providers/game_providers.dart';
import 'game_screen.dart';

class LobbyScreen extends ConsumerWidget {
  final String roomId;
  final String playerId;
  final bool isHost;

  const LobbyScreen({
    super.key,
    required this.roomId,
    required this.playerId,
    this.isHost = false,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Παρακολουθούμε το Stream του συγκεκριμένου δωματίου
    final sessionAsync = ref.watch(sessionStreamProvider(roomId));

    return Scaffold(
      appBar: AppBar(
        title: const Text("Lobby"),
        actions: [
          IconButton(
            icon: const Icon(Icons.exit_to_app),
            onPressed: () {
              Navigator.pop(context); // Έξοδος
            },
          ),
        ],
      ),
      body: sessionAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, stack) => Center(child: Text('Error: $err')),
        data: (session) {
          if (session.status != GameStatus.waiting) {
            return GameScreen(
              session: session,
              playerId: playerId,
              isHost: isHost,
            );
          }
          return Column(
            children: [
              // 1. Εμφάνιση Κωδικού Δωματίου (Big & Bold)
              Container(
                padding: const EdgeInsets.all(30),
                color: Colors.amber.withValues(alpha: 0.2),
                width: double.infinity,
                child: Column(
                  children: [
                    const Text(
                      "Κωδικός Δωματίου:",
                      style: TextStyle(fontSize: 16),
                    ),
                    Text(
                      roomId, // ΕΔΩ ΕΙΝΑΙ Ο ΚΩΔΙΚΟΣ ΠΟΥ ΖΗΤΟΥΣΕΣ
                      style: const TextStyle(
                        fontSize: 40,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 5,
                      ),
                    ),
                    const Text(
                      "Πείτε στους φίλους σας να βάλουν αυτόν τον κωδικό!",
                    ),
                    Text(
                      "Κατηγορία: ${session.category}",
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Colors.blue,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 20),
              const Text(
                "Συνδεδεμένοι Παίκτες:",
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),

              // 2. Λίστα παικτών
              Expanded(
                child: ListView.builder(
                  itemCount: session.players.length,
                  itemBuilder: (context, index) {
                    final player = session.players[index];
                    final isMe = player.id == playerId;
                    return Card(
                      margin: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 5,
                      ),
                      color: isMe ? Colors.green[100] : null,
                      child: ListTile(
                        leading: const Icon(Icons.person),
                        title: Text(player.name + (isMe ? " (Εσύ)" : "")),
                        trailing: player.id == session.hostId
                            ? const Chip(label: Text("HOST"))
                            : null,
                      ),
                    );
                  },
                ),
              ),

              // 3. Κουμπί Έναρξης (Μόνο για τον Host)
              if (isHost)
                Padding(
                  padding: const EdgeInsets.all(20.0),
                  child: SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: () {
                        ref.read(gameServiceProvider).startGame(roomId);
                      },
                      icon: const Icon(Icons.play_arrow),
                      label: const Text("ΕΝΑΡΞΗ ΠΑΙΧΝΙΔΙΟΥ"),
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.all(20),
                        backgroundColor: Colors.green,
                        foregroundColor: Colors.white,
                      ),
                    ),
                  ),
                ),

              if (!isHost)
                const Padding(
                  padding: EdgeInsets.all(20.0),
                  child: Text(
                    "Αναμονή για τον Host...",
                    style: TextStyle(fontStyle: FontStyle.italic),
                  ),
                ),
              Text(
                "Κατηγορία: ${session.category}",
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Colors.blue,
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
