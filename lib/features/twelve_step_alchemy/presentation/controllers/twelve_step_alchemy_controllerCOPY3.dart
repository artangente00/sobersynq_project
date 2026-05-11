import 'dart:async';
import 'package:get/get.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart'; // ADD THIS - for debugPrint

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

  // Make this nullable-safe (no crash if user is null)
  String? get _uid => _auth.currentUser?.uid;

  @override
  void onInit() {
    super.onInit();

    // If somehow there's no logged-in user, don't start listeners
    if (_uid == null) return;

    _loadProfile();
    _listenToMeta();
    _listenToSteps();
  }

  Future<void> _loadProfile() async {
    final uid = _uid;
    if (uid == null) return;

    final doc = await _db
        .collection('users')
        .doc(uid)
        .collection('twelve_step_alchemy')
        .doc('profile')
        .get();

    addictionLabel.value = (doc.data() ?? {})['addictionLabel'] ?? 'Alcohol';
  }

  void _listenToMeta() {
    final uid = _uid;
    if (uid == null) return;

    _metaSub = _db
        .collection('users')
        .doc(uid)
        .collection('twelve_step_alchemy')
        .doc('meta')
        .snapshots()
        .listen((snap) {
          final data = snap.data() ?? {};
          sponsorMode.value = data['sponsorMode'] ?? false;

          final lastStep = data['lastStep'] ?? 4;
          final lastQ =
              data['lastQuestionLabel'] ??
              'Question 1'; // friendly label in meta
          resumeLabel.value = 'Step $lastStep — $lastQ';
        });
  }

  void _listenToSteps() {
    final uid = _uid;
    if (uid == null) return;

    _stepsSub = _db
        .collection('users')
        .doc(uid)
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
              : completed / totalSteps; // simple progress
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
    final uid = _uid;
    if (uid == null) return;

    final userDoc = _db.collection('users').doc(uid);

    // ✅ Correct Firestore path: one doc per question
    final answersRef = userDoc
        .collection('twelve_step_alchemy')
        .doc('answers')
        .collection('step_$stepNumber')
        .doc(questionId);

    await _db.runTransaction((tx) async {
      // Check if this question already had a non-empty answer
      final existing = await tx.get(answersRef);
      final hadAnswerBefore =
          (existing.data()?['text'] as String?)?.trim().isNotEmpty ?? false;

      // Save / update the answer
      tx.set(answersRef, {
        'text': text,
        'section': section,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      // ====== STEP 4 ONLY — update section completion counts ======
      if (stepNumber == 4) {
        final stepDoc = userDoc
            .collection('twelve_step_alchemy')
            .doc('steps')
            .collection('list')
            .doc('step_4');

        final stepSnap = await tx.get(stepDoc);
        final data = stepSnap.data() ?? {};

        final sectionCounts = Map<String, dynamic>.from(
          data['sectionCounts'] ?? {},
        );

        final rawSec =
            sectionCounts[section] as Map<String, dynamic>? ??
            <String, dynamic>{};
        final sec = Map<String, dynamic>.from(rawSec);

        final currentCompleted = (sec['completed'] as num?)?.toInt() ?? 0;

        final isNewNonEmptyAnswer = text.trim().isNotEmpty && !hadAnswerBefore;

        if (isNewNonEmptyAnswer) {
          sec['completed'] = currentCompleted + 1;
        }

        // we don't touch 'total' here – you can seed it elsewhere
        sectionCounts[section] = sec;

        tx.set(stepDoc, {
          'sectionCounts': sectionCounts,
        }, SetOptions(merge: true));
      }

      // ====== Update meta for "resume where you left off" ======
      tx.set(
        userDoc.collection('twelve_step_alchemy').doc('meta'),
        {'lastStep': stepNumber, 'lastQuestionId': questionId},
        SetOptions(merge: true),
      );
    });
  }

  // ----- LOAD EXISTING ANSWER FOR A QUESTION -----
  Future<String?> loadAnswer({
    required int stepNumber,
    required String questionId,
    required String section, // e.g. "childhood"
  }) async {
    final uid = _uid;
    if (uid == null) return null;

    final userDoc = _db.collection('users').doc(uid);

    // ✅ Match the same path as _saveAnswer
    final answersRef = userDoc
        .collection('twelve_step_alchemy')
        .doc('answers')
        .collection('step_$stepNumber')
        .doc(questionId);

    final snap = await answersRef.get();
    if (!snap.exists) return null;

    final data = snap.data() as Map<String, dynamic>?;
    if (data == null) return null;

    // First time you open a question there will be no doc yet,
    // so this returns null -> the TextField stays EMPTY.
    return (data['text'] as String?) ?? '';
  }

  // ----- UPDATE "RESUME" LABEL POSITION -----
  Future<void> updateResumePosition({
    required int stepNumber,
    required String questionId,
    required String questionLabel,
  }) async {
    final uid = _uid;
    if (uid == null) return;

    final userDoc = _db.collection('users').doc(uid);

    await userDoc.collection('twelve_step_alchemy').doc('meta').set({
      'lastStep': stepNumber,
      'lastQuestionId': questionId,
      'lastQuestionLabel': questionLabel,
    }, SetOptions(merge: true));
  }

  Future<void> setSponsorMode(bool value) async {
    final uid = _uid;
    if (uid == null) return;

    sponsorMode.value = value;
    await _db
        .collection('users')
        .doc(uid)
        .collection('twelve_step_alchemy')
        .doc('meta')
        .set({'sponsorMode': value}, SetOptions(merge: true));
  }

  // NEW: Mark a step as complete and update progress

  // Mark a step as complete and update ALL progress indicators
  Future<void> markStepComplete(int stepNumber) async {
    final uid = _uid;
    if (uid == null) return;

    final userDoc = _db.collection('users').doc(uid);

    try {
      await _db.runTransaction((tx) async {
        // 1. Mark the specific step as complete
        final stepDoc = userDoc
            .collection('twelve_step_alchemy')
            .doc('steps')
            .collection('list')
            .doc('step_$stepNumber');

        tx.set(stepDoc, {
          'stepNumber': stepNumber,
          'isCompleted': true,
          'isInProgress': false,
          'progress': 1.0,
          'completedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));

        // 2. Update meta to track completion
        tx.set(
          userDoc.collection('twelve_step_alchemy').doc('meta'),
          {
            'lastCompletedStep': stepNumber,
            'lastCompletedAt': FieldValue.serverTimestamp(),
          },
          SetOptions(merge: true),
        );
      });

      debugPrint('✓ Step $stepNumber marked as complete');

      // Force refresh the steps list
      _listenToSteps();
    } catch (e) {
      debugPrint('Error marking step complete: $e');
      rethrow;
    }
  }

  // Also add this method to mark a step as "in progress" when they start it
  Future<void> markStepInProgress(int stepNumber) async {
    final uid = _uid;
    if (uid == null) return;

    final userDoc = _db.collection('users').doc(uid);
    final stepDoc = userDoc
        .collection('twelve_step_alchemy')
        .doc('steps')
        .collection('list')
        .doc('step_$stepNumber');

    try {
      await stepDoc.set({
        'stepNumber': stepNumber,
        'isInProgress': true,
        'isCompleted': false,
        'startedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      debugPrint('✓ Step $stepNumber marked as in progress');
    } catch (e) {
      debugPrint('Error marking step in progress: $e');
    }
  }

  @override
  void onClose() {
    _stepsSub?.cancel();
    _metaSub?.cancel();
    _autoSaveTimer?.cancel();
    super.onClose();
  }
}
