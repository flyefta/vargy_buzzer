import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vargy_buzzer/models/game_session.dart';
import 'package:vargy_buzzer/providers/game_providers.dart';

class GameScreen extends ConsumerWidget {
  final GameSession session;
  final String playerId;
  final bool isHost;

  const GameScreen({
    super.key,
    required this.session,
    required this.playerId,
    required this.isHost,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Έλεγχος αν τελείωσε το παιχνίδι
    if (session.status == GameStatus.finished) {
      return _buildGameOverScreen(context);
    }

    final myPlayer = session.players.firstWhere(
      (p) => p.id == playerId,
      orElse: () => Player(id: '', name: '', score: 0),
    );
    final bool hasAnswered = session.currentAnswers.containsKey(playerId);

    // Αυτόματος έλεγχος για τον Host: Αν απάντησαν όλοι, κάνε Reveal
    if (isHost && session.status == GameStatus.active) {
      if (session.currentAnswers.length == session.players.length) {
        // Μικρή καθυστέρηση για να προλάβει να φανεί το animation
        Future.delayed(const Duration(seconds: 1), () {
          ref.read(gameServiceProvider).revealResults(session.id);
        });
      }
    }

    return Scaffold(
      appBar: AppBar(
        title: Column(
          children: [
            Text(session.category), // Δείχνουμε την κατηγορία
            Text(
              "Score: ${myPlayer.score} / 10",
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
            ),
          ],
        ),
        centerTitle: true,
      ),
      body: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          children: [
            // Πληροφορίες Γύρου
            if (session.status == GameStatus.reveal) _buildRevealView(session),

            if (session.status == GameStatus.active && hasAnswered)
              _buildThinkingView(),

            const Spacer(),

            // --- CONTROLS ---

            // 1. HOST CONTROLS (Όταν είμαστε σε REVEAL ή WAITING, ξεκινάει νέο γύρο)
            if (isHost && session.status != GameStatus.active) ...[
              const Text(
                "Ο Host διαβάζει την ερώτηση και επιλέγει τη σωστή απάντηση:",
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green,
                        foregroundColor: Colors.white,
                      ),
                      onPressed: () => ref
                          .read(gameServiceProvider)
                          .startRound(session.id, true),
                      child: const Text("Η Απάντηση είναι ΣΩΣΤΟ"),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.red,
                        foregroundColor: Colors.white,
                      ),
                      onPressed: () => ref
                          .read(gameServiceProvider)
                          .startRound(session.id, false),
                      child: const Text("Η Απάντηση είναι ΛΑΘΟΣ"),
                    ),
                  ),
                ],
              ),
            ],

            // 2. PLAYER CONTROLS (Όταν είναι ACTIVE και ΔΕΝ έχει απαντήσει)
            if (session.status == GameStatus.active && !hasAnswered) ...[
              Row(
                children: [
                  Expanded(
                    child: _AnswerButton(
                      text: "ΣΩΣΤΟ",
                      color: Colors.green,
                      onTap: () => _submit(ref, true),
                    ),
                  ),
                  const SizedBox(width: 20),
                  Expanded(
                    child: _AnswerButton(
                      text: "ΛΑΘΟΣ",
                      color: Colors.red,
                      onTap: () => _submit(ref, false),
                    ),
                  ),
                ],
              ),
            ],

            // Μήνυμα αναμονής για τον Host όσο παίζουν οι άλλοι
            if (isHost && session.status == GameStatus.active)
              Text(
                "Απάντησαν: ${session.currentAnswers.length} / ${session.players.length}",
              ),
          ],
        ),
      ),
    );
  }

  // View: Thinking Animation
  Widget _buildThinkingView() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: const [
          SizedBox(height: 50),
          CircularProgressIndicator(),
          SizedBox(height: 20),
          Text(
            "Αναμονή για τους άλλους παίκτες...",
            style: TextStyle(fontSize: 18, fontStyle: FontStyle.italic),
          ),
          Text(
            "🤔",
            style: TextStyle(fontSize: 60),
          ), // Emoji αντί για Lottie για ευκολία
        ],
      ),
    );
  }

  // View: Αποτελέσματα Γύρου
  Widget _buildRevealView(GameSession session) {
    bool correctWasTrue = session.currentRoundCorrectAnswer == true;

    return Column(
      children: [
        Text(
          "Η σωστή απάντηση ήταν: ${correctWasTrue ? 'ΣΩΣΤΟ' : 'ΛΑΘΟΣ'}",
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.bold,
            color: correctWasTrue ? Colors.green : Colors.red,
          ),
        ),
        const SizedBox(height: 20),
        const Text(
          "Αποτελέσματα:",
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        ListView.builder(
          shrinkWrap: true,
          itemCount: session.players.length,
          itemBuilder: (context, index) {
            final p = session.players[index];
            // Βρες τι απάντησε αυτός ο παίκτης
            final bool? pAnswer = session.currentAnswers[p.id];
            final bool isCorrect = pAnswer == session.currentRoundCorrectAnswer;

            return ListTile(
              title: Text(p.name),
              trailing: pAnswer == null
                  ? const Text("-") // Δεν απάντησε
                  : Icon(
                      isCorrect ? Icons.check_circle : Icons.cancel,
                      color: isCorrect ? Colors.green : Colors.red,
                    ),
              subtitle: Text("Σκορ: ${p.score}"),
            );
          },
        ),
      ],
    );
  }

  // View: Game Over
  Widget _buildGameOverScreen(BuildContext context) {
    // Βρες τον νικητή (αυτόν με >= 10)
    final winner = session.players.reduce(
      (curr, next) => curr.score > next.score ? curr : next,
    );

    return Scaffold(
      backgroundColor: Colors.amber,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.emoji_events, size: 100, color: Colors.white),
            const Text(
              "ΤΕΛΟΣ ΠΑΙΧΝΙΔΙΟΥ!",
              style: TextStyle(fontSize: 30, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 20),
            Text(
              "Νικητής: ${winner.name}",
              style: const TextStyle(fontSize: 40, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 40),
            ElevatedButton(
              onPressed: () => Navigator.pop(context), // Πίσω στο Lobby/Home
              child: const Text("Επιστροφή"),
            ),
          ],
        ),
      ),
    );
  }

  void _submit(WidgetRef ref, bool answer) {
    ref.read(gameServiceProvider).submitAnswer(session.id, playerId, answer);
  }
}

class _AnswerButton extends StatelessWidget {
  final String text;
  final Color color;
  final VoidCallback onTap;

  const _AnswerButton({
    required this.text,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 150,
      child: ElevatedButton(
        style: ElevatedButton.styleFrom(
          backgroundColor: color,
          foregroundColor: Colors.white,
        ),
        onPressed: onTap,
        child: Text(text, style: const TextStyle(fontSize: 24)),
      ),
    );
  }
}
