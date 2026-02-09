// lib/services/game_service.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart'; // Για το debugPrint
import 'package:vargy_buzzer/models/game_session.dart';
import 'dart:math';
import 'dart:convert';

class GameService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  String generatePlayerId() => DateTime.now().millisecondsSinceEpoch.toString();

  // 1. Create Session με επιλογή Κατηγορίας
  Future<Map<String, String>> createSession(
    String hostName,
    String category,
  ) async {
    String roomId = _generateRoomCode();
    String hostId = generatePlayerId();

    await _db.collection('sessions').doc(roomId).set({
      'hostId': hostId,
      'status': 'WAITING',
      'category': category, // Αποθήκευση κατηγορίας
      'players': {
        hostId: {'name': hostName, 'score': 0},
      },
      'currentAnswers': {}, // Άδειο map για αρχή
      'createdAt': FieldValue.serverTimestamp(),
    });

    return {'roomId': roomId, 'playerId': hostId};
  }

  // 2. Start Round (Ο Host ορίζει ποια είναι η σωστή απάντηση κρυφά)
  Future<void> startRound(String roomId, bool correctAnswer) async {
    await _db.collection('sessions').doc(roomId).update({
      'status': 'ACTIVE',
      'currentRoundCorrectAnswer': correctAnswer,
      'currentAnswers': {}, // Καθαρίζουμε τις προηγούμενες απαντήσεις
    });
  }

  // 3. Παίκτης Απαντάει (ΔΕΝ κλειδώνει, απλά καταγράφει)
  Future<void> submitAnswer(String roomId, String playerId, bool answer) async {
    // Απλή ενημέρωση του Map
    await _db.collection('sessions').doc(roomId).update({
      'currentAnswers.$playerId': answer,
    });

    // Εδώ θα μπορούσαμε να ελέγξουμε αν απάντησαν όλοι για να κάνουμε αυτόματα Reveal,
    // αλλά είναι πιο ασφαλές να το κάνει ο Host ή μέσω Cloud Function.
    // Θα το αφήσουμε να το πατήσει ο Host ή να το κάνει το UI του Host trigger.
  }

  // 4. Reveal & Scoring (Μοιράζει πόντους)
  Future<void> revealResults(String roomId) async {
    final sessionRef = _db.collection('sessions').doc(roomId);

    await _db.runTransaction((transaction) async {
      DocumentSnapshot snapshot = await transaction.get(sessionRef);
      if (!snapshot.exists) return;

      Map<String, dynamic> players = snapshot.get('players');
      Map<String, bool> currentAnswers = Map<String, bool>.from(
        snapshot.get('currentAnswers') ?? {},
      );
      bool correctAns = snapshot.get('currentRoundCorrectAnswer');

      // Υπολογισμός Σκορ
      String? winnerId; // Αν κάποιος φτάσει τους 10 πόντους

      currentAnswers.forEach((playerId, answer) {
        if (answer == correctAns && players.containsKey(playerId)) {
          int oldScore = players[playerId]['score'];
          int newScore = oldScore + 1; // +1 πόντος
          players[playerId]['score'] = newScore;

          if (newScore >= 10) {
            winnerId = playerId;
          }
        }
      });

      transaction.update(sessionRef, {
        'status': winnerId != null
            ? 'FINISHED'
            : 'REVEAL', // Αν έχουμε νικητή τελειώνει
        'players': players,
      });
    });
  }

  // ... joinSession και helpers παραμένουν ίδια ...

  Future<String> joinSession(String roomId, String playerName) async {
    String playerId = generatePlayerId();
    DocumentReference sessionRef = _db
        .collection('sessions')
        .doc(roomId.toUpperCase());

    await _db.runTransaction((transaction) async {
      DocumentSnapshot snapshot = await transaction.get(sessionRef);
      if (!snapshot.exists) throw Exception("Το δωμάτιο δεν βρέθηκε!");

      transaction.update(sessionRef, {
        'players.$playerId': {'name': playerName, 'score': 0},
      });
    });
    return playerId;
  }

  // 5. Προσθήκη νέας ερώτησης στη βάση
  Future<void> addQuestion({
    required String category,
    required String questionText,
    required bool answer, // True για Σωστό, False για Λάθος
    required String authorName,
  }) async {
    try {
      await _db.collection('questions').add({
        'category': category,
        'text': questionText,
        'answer': answer,
        'author': authorName,
        'createdAt': FieldValue.serverTimestamp(),
      });
      debugPrint("Question added successfully!");
    } catch (e) {
      debugPrint("Error adding question: $e");
      rethrow; // Πετάμε το λάθος για να το πιάσει το UI και να δείξει μήνυμα
    }
  }

  // 6. Bulk Upload (Seeder) για μαζική εισαγωγή ερωτήσεων
  Future<void> seedGeneralQuestions() async {
    // λίστα με τις 20 ερωτήσεις
    final List<Map<String, dynamic>> questions = [
      {'q': 'Η ντομάτα είναι φρούτο.', 'a': true},
      {
        'q':
            'Το Σινικό Τείχος είναι το μόνο ανθρώπινο κατασκεύασμα ορατό από το διάστημα.',
        'a': false,
      }, // Μύθος
      {'q': 'Τα χταπόδια έχουν τρεις καρδιές.', 'a': true},
      {'q': 'Το Έβερεστ βρίσκεται στην Ευρώπη.', 'a': false}, // Ασία
      {
        'q': 'Ο Ναπολέων ήταν εξαιρετικά κοντός για την εποχή του.',
        'a': false,
      }, // Ήταν μέτριος προς ψηλός
      {
        'q': 'Τα χρυσόψαρα έχουν μνήμη μόνο 3 δευτερολέπτων.',
        'a': false,
      }, // Μύθος
      {
        'q':
            'Οι άνθρωποι έχουν περισσότερα οστά όταν γεννιούνται παρά όταν ενηλικιώνονται.',
        'a': true,
      }, // Ενώνονται μετά
      {'q': 'Ο ήχος δεν ταξιδεύει στο κενό (διάστημα).', 'a': true},
      {
        'q': 'Οι νυχτερίδες είναι τυφλές.',
        'a': false,
      }, // Βλέπουν, απλά χρησιμοποιούν και ηχοεντοπισμό
      {
        'q': 'Η φράουλα είναι βοτανικά "μούρο" (berry).',
        'a': false,
      }, // Η μπανάνα είναι μούρο, η φράουλα όχι!
      {'q': 'Ο κεραυνός δεν χτυπάει ποτέ το ίδιο μέρος δύο φορές.', 'a': false},
      {'q': 'Οι καρχαρίες δεν έχουν οστά, αλλά χόνδρους.', 'a': true},
      {
        'q': 'Οι ταύροι θυμώνουν όταν βλέπουν το κόκκινο χρώμα.',
        'a': false,
      }, // Έχουν δαλτωνισμό, θυμώνουν με την κίνηση
      {'q': 'Το διαμάντι είναι το σκληρότερο φυσικό υλικό.', 'a': true},
      {
        'q': 'Η Κλεοπάτρα ήταν Αιγύπτια.',
        'a': false,
      }, // Ήταν Ελληνίδα (Πτολεμαίοι)
      {
        'q': 'Η Ανταρκτική είναι η μεγαλύτερη έρημος στον κόσμο.',
        'a': true,
      }, // Έρημος ορίζεται βάσει βροχόπτωσης
      {'q': 'Τα δελφίνια κοιμούνται με το ένα μάτι ανοιχτό.', 'a': true},
      {
        'q': 'Ο άνθρωπος μοιράζεται περίπου το 50% του DNA του με την μπανάνα.',
        'a': true,
      },
      {
        'q': 'Το νερό βράζει πάντα στους 100 βαθμούς Κελσίου.',
        'a': false,
      }, // Εξαρτάται από την ατμοσφαιρική πίεση (υψόμετρο)
      {
        'q': 'Ο Πύργος του Άιφελ ψηλώνει το καλοκαίρι.',
        'a': true,
      }, // Λόγω διαστολής μετάλλου
    ];

    int count = 0;
    // Batch write για ταχύτητα και ασφάλεια (όλα ή τίποτα)
    // Σημείωση: Το batch έχει όριο 500 εγγραφές, εμείς έχουμε 20 οπότε είμαστε οκ.
    WriteBatch batch = _db.batch();

    for (var item in questions) {
      DocumentReference docRef = _db
          .collection('questions')
          .doc(); // Αυτόματο ID
      batch.set(docRef, {
        'category': 'Γενικές Γνώσεις',
        'text': item['q'],
        'answer': item['a'],
        'author': 'Vargy System',
        'createdAt': FieldValue.serverTimestamp(),
      });
      count++;
    }

    await batch.commit();
    debugPrint("Επιτυχία! Ανέβηκαν $count ερωτήσεις στη βάση.");
  }

  Stream<GameSession> sessionStream(String roomId) {
    return _db.collection('sessions').doc(roomId).snapshots().map((snapshot) {
      return GameSession.fromSnapshot(snapshot);
    });
  }

  String _generateRoomCode() {
    const chars = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789';
    Random rnd = Random();
    return String.fromCharCodes(
      Iterable.generate(4, (_) => chars.codeUnitAt(rnd.nextInt(chars.length))),
    );
  }

  Future<void> startGame(String roomId) async {
    await _db.collection('sessions').doc(roomId).update({
      'status': 'REVEAL',
      'currentAnswers': {},
    });
  }

  // 7. Import Questions from JSON File
  Future<int> importQuestionsFromJSON(String jsonString) async {
    try {
      final List<dynamic> decoded = jsonDecode(jsonString);
      int count = 0;
      WriteBatch batch = _db.batch();

      for (var item in decoded) {
        if (item is Map<String, dynamic>) {
          DocumentReference docRef = _db.collection('questions').doc();
          batch.set(docRef, {
            'category': item['category'] ?? 'Γενικές Γνώσεις',
            'text': item['text'] ?? '',
            'answer': item['answer'] ?? true,
            'author': item['author'] ?? 'Imported',
            'createdAt': FieldValue.serverTimestamp(),
          });
          count++;
          if (count % 400 == 0) {
            // Commit every 400 to be safe
            await batch.commit();
            batch = _db.batch();
          }
        }
      }
      // Commit remaining
      await batch.commit();

      return count;
    } catch (e) {
      debugPrint("JSON Parse Error: $e");
      rethrow;
    }
  }
}
