// lib/screens/home_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart'; // Riverpod Import
import 'package:vargy_buzzer/providers/game_providers.dart'; // Οι providers μας
import 'lobby_screen.dart';
import 'add_question_screen.dart';

// Αλλαγή σε ConsumerStatefulWidget
class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _roomController = TextEditingController();

  // Οι κατηγορίες
  final List<String> categories = [
    'Αργυρόπουλαίοιδες',
    'Σαββατόβραδο',
    'Λεούδηδες',
    'Γενικές Γνώσεις',
  ];
  String selectedCategory = 'Αργυρόπουλαίοιδες'; // Default

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => FocusScope.of(context).unfocus(),
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Vargy Buzzer 🍺'),
          actions: [
            IconButton(
              icon: const Icon(Icons.post_add),
              tooltip: 'Πρόσθεσε Ερώτηση',
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const AddQuestionScreen()),
                );
              },
            ),
          ],
        ),
        body: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Καλωσήρθες!',
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 30),

                TextField(
                  controller: _nameController,
                  decoration: const InputDecoration(
                    labelText: 'Το όνομά σου',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.person),
                  ),
                ),
                const SizedBox(height: 40),
                // Dropdown για κατηγορία
                DropdownButtonFormField<String>(
                  initialValue: selectedCategory,
                  decoration: const InputDecoration(
                    labelText: 'Επιλογή Κατηγορίας',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.category),
                  ),
                  items: categories
                      .map(
                        (cat) => DropdownMenuItem(value: cat, child: Text(cat)),
                      )
                      .toList(),
                  onChanged: (value) {
                    setState(() {
                      selectedCategory = value!;
                    });
                  },
                ),
                const SizedBox(height: 20),
                ElevatedButton.icon(
                  onPressed: _createRoom,
                  icon: const Icon(Icons.add_circle_outline),
                  label: const Text('Δημιουργία Δωματίου (Host)'),
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 15),
                  ),
                ),

                const SizedBox(height: 20),
                const Divider(),
                const SizedBox(height: 20),

                TextField(
                  controller: _roomController,
                  decoration: const InputDecoration(
                    labelText: 'Κωδικός Δωματίου',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.meeting_room),
                  ),
                  textCapitalization: TextCapitalization.characters,
                ),
                const SizedBox(height: 10),
                FilledButton.icon(
                  onPressed: _joinRoom,
                  icon: const Icon(Icons.login),
                  label: const Text('Είσοδος στο Παιχνίδι'),
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 15),
                  ),
                ),
                const SizedBox(height: 20),
                // ΠΡΟΣΩΡΙΝΟ ΚΟΥΜΠΙ SEEDER
                // Αφού το πατήσεις και δεις το μήνυμα επιτυχίας στο debug console,
                // μπορείς να το σβήσεις ή να το σχολιάσεις.
                OutlinedButton(
                  onPressed: () async {
                    // Απλή ασφάλεια για να μην το πατάς κατά λάθος
                    bool? confirm = await showDialog(
                      context: context,
                      builder: (c) => AlertDialog(
                        title: const Text("Upload Data?"),
                        content: const Text(
                          "Θα ανέβουν 20 ερωτήσεις στη βάση.",
                        ),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(c, false),
                            child: const Text("OXI"),
                          ),
                          TextButton(
                            onPressed: () => Navigator.pop(c, true),
                            child: const Text("NAI"),
                          ),
                        ],
                      ),
                    );

                    if (confirm == true) {
                      await ref
                          .read(gameServiceProvider)
                          .seedGeneralQuestions();
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text("Οι ερωτήσεις ανέβηκαν!"),
                          ),
                        );
                      }
                    }
                  },
                  child: const Text("UPLOAD 20 QUESTIONS (DEV ONLY)"),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _createRoom() async {
    if (_nameController.text.isEmpty) return;

    try {
      final gameService = ref.read(gameServiceProvider);

      // Παίρνουμε το Map με τα IDs
      final result = await gameService.createSession(
        _nameController.text,
        selectedCategory,
      );
      if (!mounted) return;

      // Πάμε στο Lobby!
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => LobbyScreen(
            roomId: result['roomId']!,
            playerId: result['playerId']!,
            isHost: true, // Είμαστε ο Host
          ),
        ),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    }
  }

  void _joinRoom() async {
    if (_nameController.text.isEmpty || _roomController.text.isEmpty) return;

    try {
      final gameService = ref.read(gameServiceProvider);

      // Προσοχή: Ο παίκτης πρέπει να βάλει τον κωδικό με ΚΕΦΑΛΑΙΑ συνήθως
      // ή να το φροντίσουμε εμείς:
      String roomCode = _roomController.text.trim().toUpperCase();

      String playerId = await gameService.joinSession(
        roomCode,
        _nameController.text,
      );

      if (!mounted) return;

      // Πάμε στο Lobby ως παίκτες
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => LobbyScreen(
            roomId: roomCode,
            playerId: playerId,
            isHost: false, // Δεν είμαστε Host
          ),
        ),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Σφάλμα: Δεν βρέθηκε το δωμάτιο!')),
        );
      }
    }
  }
}
