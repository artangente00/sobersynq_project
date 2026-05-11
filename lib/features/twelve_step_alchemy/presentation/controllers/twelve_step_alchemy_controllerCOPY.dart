import 'dart:async';
import 'package:get/get.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../pages/twelve_step_alchemy_page.dart'; // for StepItem / StepStatus / Step4Section

class TwelveStepAlchemyController extends GetxController {
  final _auth = FirebaseAuth.instance;
  final _db = FirebaseFirestore.instance;

  // ----- observable state used by the page -----
  final steps = <StepItem>[].obs;
  final step4Sections = <Step4Section>[].obs;

  final overallProgress = 0.0.obs;
  final completedSteps = 0.obs;
  final resumeLabel = ''.obs;
  final addictionLabel = ''.obs;
  final sponsorMode = false.obs;

  StreamSubscription? _stepsSub;
  StreamSubscription? _metaSub;

  @override
  void onInit() {
    super.onInit();
    _loadProfile();
    _listenToMeta();
    _listenToSteps();
  }

  String get _uid => _auth.currentUser!.uid;

  Future<void> _loadProfile() async {
    final doc = await _db
        .collection('users')
        .doc(_uid)
        .collection('twelve_step_alchemy')
        .doc('profile')
        .get();

    addictionLabel.value = (doc.data() ?? {})['addictionLabel'] ?? 'Alcohol';
  }

  void _listenToMeta() {
    _metaSub = _db
        .collection('users')
        .doc(_uid)
        .collection('twelve_step_alchemy')
        .doc('meta')
        .snapshots()
        .listen((snap) {
          final data = snap.data() ?? {};
          sponsorMode.value = data['sponsorMode'] ?? false;
          final lastStep = data['lastStep'] ?? 4;
          final lastQ =
              data['lastQuestionLabel'] ??
              'Question 1'; // store a friendly label in meta
          resumeLabel.value = 'Step $lastStep — $lastQ';
        });
  }

  void _listenToSteps() {
    _stepsSub = _db
        .collection('users')
        .doc(_uid)
        .collection('twelve_step_alchemy')
        .doc('steps')
        .collection('list')
        .snapshots()
        .listen((snap) {
          final docs = snap.docs;

          // build StepItem list
          final newSteps = <StepItem>[];
          int completed = 0;
          int totalSteps = 12;

          for (final d in docs) {
            final data = d.data();
            final n = data['stepNumber'] as int;
            final title = data['title'] as String? ?? '';
            final subtitle = data['subtitle'] as String? ?? '';
            final isCompleted = data['isCompleted'] as bool? ?? false;
            final isInProgress = data['isInProgress'] as bool? ?? false;
            final progress = (data['progress'] as num?)?.toDouble() ?? 0.0;

            StepStatus status;
            if (isCompleted) {
              status = StepStatus.completed;
              completed++;
            } else if (isInProgress) {
              status = StepStatus.inProgress;
            } else {
              status = StepStatus.notStarted;
            }

            newSteps.add(
              StepItem(
                number: n,
                title: title,
                subtitle: subtitle,
                status: status,
                progress: progress,
                isStep4: n == 4,
              ),
            );

            if (n == 4) {
              _updateStep4SectionsFromDoc(data);
            }
          }

          newSteps.sort((a, b) => a.number.compareTo(b.number));
          steps.assignAll(newSteps);

          completedSteps.value = completed;
          overallProgress.value = totalSteps == 0
              ? 0
              : completed /
                    totalSteps; // simple; you can weight by per-step progress instead
        });
  }

  void _updateStep4SectionsFromDoc(Map<String, dynamic> data) {
    final sections = data['sectionCounts'] as Map<String, dynamic>?;

    if (sections == null) return;

    Step4Section buildSection(String key, String label) {
      final s = sections[key] as Map<String, dynamic>? ?? {};
      return Step4Section(
        label: label,
        completed: (s['completed'] as num?)?.toInt() ?? 0,
        total: (s['total'] as num?)?.toInt() ?? 0,
      );
    }

    step4Sections.assignAll([
      buildSection('childhood', 'Childhood'),
      buildSection('adolescence', 'Adolescence'),
      buildSection('adulthood', 'Adulthood'),
    ]);
  }

  // ----- auto-save for answers  (used on question screens) -----
  Timer? _autoSaveTimer;

  void queueAutoSave({
    required int stepNumber,
    required String questionId,
    required String section, // "childhood" | "adolescence" | "adulthood"
    required String text,
  }) {
    _autoSaveTimer?.cancel();
    _autoSaveTimer = Timer(const Duration(milliseconds: 800), () {
      _saveAnswer(
        stepNumber: stepNumber,
        questionId: questionId,
        section: section,
        text: text,
      );
    });
  }

  Future<void> _saveAnswer({
    required int stepNumber,
    required String questionId,
    required String section,
    required String text,
  }) async {
    final userDoc = _db.collection('users').doc(_uid);
    final answersRef = userDoc
        .collection('twelve_step_alchemy')
        .doc('answers')
        .collection('step_$stepNumber')
        .doc('questions')
        .collection('list')
        .doc(questionId);

    await _db.runTransaction((tx) async {
      tx.set(answersRef, {
        'text': text,
        'section': section,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      // update counts in steps/step_4 etc. (you can refine this)
      final stepDoc = userDoc
          .collection('twelve_step_alchemy')
          .doc('steps')
          .collection('list')
          .doc('step_$stepNumber');

      final stepSnap = await tx.get(stepDoc);
      final data = stepSnap.data() ?? {};

      if (stepNumber == 4) {
        final sectionCounts = Map<String, dynamic>.from(
          data['sectionCounts'] ?? {},
        );
        final sec = Map<String, dynamic>.from(
          sectionCounts[section] ?? {'completed': 0, 'total': 0},
        );
        // naive: increment if first time; you can check text is non-empty / existed etc.
        sec['completed'] = (sec['completed'] ?? 0) + 1;
        sectionCounts[section] = sec;
        tx.set(stepDoc, {
          'sectionCounts': sectionCounts,
        }, SetOptions(merge: true));
      }

      tx.set(
        userDoc.collection('twelve_step_alchemy').doc('meta'),
        {'lastStep': stepNumber, 'lastQuestionId': questionId},
        SetOptions(merge: true),
      );
    });
  }

  Future<void> setSponsorMode(bool value) async {
    sponsorMode.value = value;
    await _db
        .collection('users')
        .doc(_uid)
        .collection('twelve_step_alchemy')
        .doc('meta')
        .set({'sponsorMode': value}, SetOptions(merge: true));
  }

  @override
  void onClose() {
    _stepsSub?.cancel();
    _metaSub?.cancel();
    _autoSaveTimer?.cancel();
    super.onClose();
  }
}
