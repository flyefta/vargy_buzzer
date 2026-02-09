import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vargy_buzzer/providers/game_providers.dart';

import 'package:file_picker/file_picker.dart';
import 'dart:io';

class AddQuestionScreen extends ConsumerStatefulWidget {
  const AddQuestionScreen({super.key});

  @override
  ConsumerState<AddQuestionScreen> createState() => _AddQuestionScreenState();
}

class _AddQuestionScreenState extends ConsumerState<AddQuestionScreen> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _questionController = TextEditingController();
  final TextEditingController _authorController = TextEditingController();

  final List<String> categories = [
    'Αργυρόπουλαίοιδες',
    'Σαββατόβραδο',
    'Λεούδηδες',
    'Γενικές Γνώσεις',
  ];

  String selectedCategory = 'Γενικές Γνώσεις';
  bool selectedAnswer = true; // Default: Σωστό
  bool isLoading = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Προσθήκη Ερώτησης"),
        actions: [
          IconButton(
            icon: const Icon(Icons.upload_file),
            tooltip: 'Import JSON',
            onPressed: _importObj,
          ),
        ],
      ),

      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                "Βοήθησε να μεγαλώσουμε το παιχνίδι!",
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 20),

              // FIX: Χρήση initialValue αντί για value (λόγω νέας έκδοσης Flutter)
              DropdownButtonFormField<String>(
                initialValue: selectedCategory,
                decoration: const InputDecoration(
                  labelText: 'Κατηγορία',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.category),
                ),
                items: categories
                    .map(
                      (cat) => DropdownMenuItem(value: cat, child: Text(cat)),
                    )
                    .toList(),
                onChanged: (value) => setState(() => selectedCategory = value!),
              ),
              const SizedBox(height: 20),

              TextFormField(
                controller: _questionController,
                decoration: const InputDecoration(
                  labelText: 'Ερώτηση',
                  hintText: 'Π.χ. Ο Λευτέρης πίνει μόνο stout;',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.question_mark),
                ),
                maxLines: 3,
                validator: (value) =>
                    value == null || value.isEmpty ? 'Γράψε μια ερώτηση' : null,
              ),
              const SizedBox(height: 20),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(10.0),
                  child: Column(
                    children: [
                      const Text(
                        "Ποια είναι η σωστή απάντηση;",
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),

                      RadioGroup<bool>(
                        groupValue: selectedAnswer,
                        onChanged: (val) {
                          if (val != null) setState(() => selectedAnswer = val);
                        },
                        child: Column(
                          children: [
                            RadioListTile<bool>(
                              title: Text(
                                "ΣΩΣΤΟ",
                                style: TextStyle(
                                  color: Colors.green,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              value: true,
                            ),
                            RadioListTile<bool>(
                              title: Text(
                                "ΛΑΘΟΣ",
                                style: TextStyle(
                                  color: Colors.red,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              value: false,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),

              isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : ElevatedButton.icon(
                      onPressed: _saveQuestion,
                      icon: const Icon(Icons.save),
                      label: const Text("Αποθήκευση Ερώτησης"),
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.all(15),
                        backgroundColor: Colors.deepPurple,
                        foregroundColor: Colors.white,
                      ),
                    ),
            ],
          ),
        ),
      ),
    );
  }

  void _saveQuestion() async {
    // ... Ο κώδικας εδώ μένει ίδιος με πριν ...
    if (!_formKey.currentState!.validate()) return;
    setState(() => isLoading = true);
    try {
      await ref
          .read(gameServiceProvider)
          .addQuestion(
            category: selectedCategory,
            questionText: _questionController.text,
            answer: selectedAnswer,
            authorName: _authorController.text.isEmpty
                ? 'Ανώνυμος'
                : _authorController.text,
          );
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Η ερώτηση αποθηκεύτηκε!')));
      _questionController.clear();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Σφάλμα: $e')));
      }
    } finally {
      if (mounted) setState(() => isLoading = false);
    }
  }

  Future<void> _importObj() async {
    FilePickerResult? result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['json'],
    );

    if (result != null) {
      setState(() => isLoading = true);
      try {
        File file = File(result.files.single.path!);
        String jsonString = await file.readAsString();

        int count = await ref
            .read(gameServiceProvider)
            .importQuestionsFromJSON(jsonString);

        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Επιτυχία! Εισήχθησαν $count ερωτήσεις.')),
        );
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text('Σφάλμα: $e')));
        }
      } finally {
        if (mounted) setState(() => isLoading = false);
      }
    }
  }
}
