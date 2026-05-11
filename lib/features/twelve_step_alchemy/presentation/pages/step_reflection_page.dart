import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:share_plus/share_plus.dart';
import 'dart:io';
import 'dart:typed_data';
import 'package:path_provider/path_provider.dart';

import 'package:sober_synq/core/theme/app_theme.dart';
import 'package:sober_synq/core/widgets/custom_background.dart';
import 'package:sober_synq/core/utils/ui_scale.dart';
import 'package:sober_synq/core/services/grok_service.dart';

import '../controllers/twelve_step_alchemy_controller.dart';
import 'all_steps_questions.dart';
import 'step_question_page.dart';
import 'step4_question_page_updated.dart';
import 'package:sober_synq/features/recovery_lineage/presentation/pages/recovery_lineage_page.dart';

// ✅ Add subscription service import
import '../../services/twelve_step_subscription_service.dart';

class StepReflectionPage extends StatefulWidget {
  const StepReflectionPage({super.key});

  @override
  State<StepReflectionPage> createState() => _StepReflectionPageState();
}

class _StepReflectionPageState extends State<StepReflectionPage> {
  final _auth = FirebaseAuth.instance;
  final _db = FirebaseFirestore.instance;
  final _openAI = Get.find<GrokService>();
  final _controller = Get.find<TwelveStepAlchemyController>();

  late int stepNumber;
  bool _isGenerating = true;
  bool _isGeneratingPdf = false;
  bool _isExportingPdf = false;

  bool get _anyPdfBusy => _isGeneratingPdf || _isExportingPdf;
  String _celionReflection = '';
  List<String> _detectedThemes = [];
  Map<String, String> _answers = {};

  @override
  void initState() {
    super.initState();

    // Get step number from navigation arguments
    final args = Get.arguments as Map<String, dynamic>?;
    stepNumber = args?['stepNumber'] ?? 1;

    _loadAnswersAndGenerateReflection();
  }

  Future<void> _loadAnswersAndGenerateReflection() async {
    setState(() => _isGenerating = true);

    try {
      // Load all answers for this step
      await _loadStepAnswers();

      // Detect themes from answers
      _detectThemesFromAnswers();

      // Generate AI reflection using OpenAI
      await _generateCelionReflection();

      // Save reflection to Firestore
      await _saveReflectionToFirestore();

      setState(() => _isGenerating = false);
    } catch (e) {
      debugPrint('Error generating reflection: $e');
      setState(() {
        _isGenerating = false;
        _celionReflection =
            'Thank you for your honesty in completing Step $stepNumber. '
            'Your courage to face these questions is the foundation of your recovery. '
            'Take time to reflect on what you\'ve shared, and know that this is just the beginning of your healing journey.';
      });
    }
  }

  Future<void> _loadStepAnswers() async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) return;

    final answersSnapshot = await _db
        .collection('users')
        .doc(uid)
        .collection('twelve_step_alchemy')
        .doc('answers')
        .collection('step_$stepNumber')
        .get();

    for (final doc in answersSnapshot.docs) {
      final data = doc.data();
      final text = data['text'] as String?;
      if (text != null && text.trim().isNotEmpty) {
        _answers[doc.id] = text;
      }
    }

    debugPrint('✓ Loaded ${_answers.length} answers for Step $stepNumber');
  }

  void _detectThemesFromAnswers() {
    final allText = _answers.values.join(' ').toLowerCase();
    final themes = <String>[];

    // Powerlessness themes
    if (allText.contains('stop') ||
        allText.contains('quit') ||
        allText.contains('control') ||
        allText.contains('promise')) {
      themes.add('repeated attempts to control your use');
    }
    if (allText.contains('more') ||
        allText.contains('tolerance') ||
        allText.contains('needed')) {
      themes.add('increasing tolerance');
    }
    if (allText.contains("can't") ||
        allText.contains("couldn't") ||
        allText.contains('unable')) {
      themes.add('recognition that willpower alone hasn\'t been enough');
    }

    // Unmanageability themes
    if (allText.contains('money') ||
        allText.contains('financ') ||
        allText.contains('debt') ||
        allText.contains('bill')) {
      themes.add('financial consequences');
    }
    if (allText.contains('health') ||
        allText.contains('sleep') ||
        allText.contains('sick') ||
        allText.contains('body')) {
      themes.add('declining physical health');
    }
    if (allText.contains('work') ||
        allText.contains('job') ||
        allText.contains('career') ||
        allText.contains('fired')) {
      themes.add('impact on your professional life');
    }
    if (allText.contains('family') ||
        allText.contains('kids') ||
        allText.contains('partner') ||
        allText.contains('wife') ||
        allText.contains('husband')) {
      themes.add('strain on your family');
    }
    if (allText.contains('mental') ||
        allText.contains('depress') ||
        allText.contains('anxi') ||
        allText.contains('shame')) {
      themes.add('emotional and mental health struggles');
    }

    // Mirror of Truth themes
    if (allText.contains('hurt') ||
        allText.contains('pain') ||
        allText.contains('damage')) {
      themes.add('awareness of the pain your addiction has caused others');
    }
    if (allText.contains('worry') ||
        allText.contains('scared') ||
        allText.contains('afraid')) {
      themes.add('the worry you\'ve caused those who care about you');
    }
    if (allText.contains('trust') ||
        allText.contains('lie') ||
        allText.contains('honest')) {
      themes.add('broken trust in your relationships');
    }
    if (allText.contains('different') ||
        allText.contains('change') ||
        allText.contains('not the same')) {
      themes.add('recognition that addiction has changed who you are');
    }

    _detectedThemes = themes;
    debugPrint('✓ Detected ${themes.length} themes');
  }

  Future<void> _generateCelionReflection() async {
    if (!_openAI.isInitialized) {
      debugPrint('⚠ OpenAI not initialized, using fallback reflection');
      _celionReflection = _generateFallbackReflection();
      return;
    }

    try {
      // Prepare answers summary for AI
      final answersSummary = _answers.entries
          .map((e) {
            final v = e.value;
            final body = v.length > 400 ? '${v.substring(0, 400)}…' : v;
            return 'Question ${e.key}: $body';
          })
          .join('\n\n');

      final stepTitle = _getStepTitle(stepNumber);

      final reflection = await _openAI.getStepReflectionGuidance(
        stepNumber: stepNumber,
        stepTitle: stepTitle,
        userProgress: answersSummary,
        currentChallenge: _detectedThemes.join(', '),
      );

      _celionReflection = reflection;
    } catch (e) {
      debugPrint('Error calling OpenAI: $e');
      _celionReflection = _generateFallbackReflection();
    }
  }

  String _generateFallbackReflection() {
    final themesText = _detectedThemes.isNotEmpty
        ? 'In your words, I hear ${_detectedThemes.join(", ")}. '
        : '';

    return '''Thank you for your honesty. That takes real courage.

$themesText

These aren't failures — they're the truth that sets you free. Step $stepNumber is about one thing: the truth. And you just told it.

That's not weakness — that's the first act of real strength in your recovery. You don't have to have all the answers. You just showed up and told the truth. That's enough for today.''';
  }

  Future<void> _saveReflectionToFirestore() async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) return;

    try {
      await _db
          .collection('users')
          .doc(uid)
          .collection('twelve_step_alchemy')
          .doc('reflections')
          .collection('step_reflections')
          .doc('step_$stepNumber')
          .set({
            'stepNumber': stepNumber,
            'celionReflection': _celionReflection,
            'detectedThemes': _detectedThemes,
            'answersCount': _answers.length,
            'completedAt': FieldValue.serverTimestamp(),
          });

      debugPrint('✓ Reflection saved to Firestore for Step $stepNumber');
    } catch (e) {
      debugPrint('Error saving reflection: $e');
    }
  }

  String _getStepTitle(int step) {
    const titles = {
      1: 'Powerlessness & Unmanageability',
      2: 'Hope & Belief',
      3: 'Surrender & Decision',
      4: 'Moral Inventory',
      5: 'Admission',
      6: 'Willingness',
      7: 'Humility',
      8: 'Making Amends List',
      9: 'Direct Amends',
      10: 'Continued Inventory',
      11: 'Prayer & Meditation',
      12: 'Spiritual Awakening & Service',
    };
    return titles[step] ?? 'Step $step';
  }

  bool get _hasNextStep => stepNumber < 12;

  // ✅ UPDATED: Check subscription before continuing to next step
  Future<void> _continueToNextStep() async {
    if (!_hasNextStep) {
      Get.back();
      return;
    }

    final nextStepNumber = stepNumber + 1;

    // ✅ Get the subscription service
    final twelveStepService = Get.find<TwelveStepSubscriptionService>();

    // ✅ Check if user can access the next step
    final canAccess = await twelveStepService.canAccessStep(nextStepNumber);

    if (!canAccess) {
      // ✅ Show paywall if they don't have access
      if (!mounted) return;
      await twelveStepService.showStepLockedPaywall(context, nextStepNumber);
      return;
    }

    // Navigate by replacing this screen to prevent stacked overlays.
    if (nextStepNumber == 4) {
      Get.off(() => const Step4QuestionPage());
    } else {
      Get.off(() => StepQuestionPage(stepNumber: nextStepNumber));
    }
  }

  void _returnToSteps() {
    if (Navigator.canPop(context)) {
      Navigator.pop(context);
    }
  }

  Future<Uint8List> _buildReflectionPdfBytes({
    String? sponsorNameForHeader,
  }) async {
    final pdf = pw.Document();
    final userName = _auth.currentUser?.displayName ?? 'Recovery Journey';
    final date = DateTime.now();
    final formattedDate = '${date.month}/${date.day}/${date.year}';
    final stepTitle = _getStepTitle(stepNumber);
    final questions = getQuestionsForStep(stepNumber);

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(40),
        build: (context) {
          return [
            pw.Container(
              padding: const pw.EdgeInsets.only(bottom: 20),
              decoration: const pw.BoxDecoration(
                border: pw.Border(
                  bottom: pw.BorderSide(width: 2, color: PdfColors.purple),
                ),
              ),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    '12 Step Alchemy',
                    style: pw.TextStyle(
                      fontSize: 24,
                      fontWeight: pw.FontWeight.bold,
                      color: PdfColors.purple,
                    ),
                  ),
                  pw.SizedBox(height: 8),
                  pw.Text(
                    'Step $stepNumber Reflection',
                    style: pw.TextStyle(
                      fontSize: 20,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                  pw.SizedBox(height: 4),
                  pw.Text(
                    stepTitle,
                    style: const pw.TextStyle(
                      fontSize: 14,
                      color: PdfColors.grey700,
                    ),
                  ),
                  if (sponsorNameForHeader != null &&
                      sponsorNameForHeader.isNotEmpty) ...[
                    pw.SizedBox(height: 8),
                    pw.Text(
                      'Shared with Sponsor: $sponsorNameForHeader',
                      style: pw.TextStyle(
                        fontSize: 12,
                        color: PdfColors.purple,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            pw.SizedBox(height: 20),
            pw.Container(
              padding: const pw.EdgeInsets.all(12),
              decoration: pw.BoxDecoration(
                color: PdfColors.grey100,
                borderRadius: pw.BorderRadius.circular(8),
              ),
              child: pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text(
                    'From: $userName',
                    style: pw.TextStyle(
                      fontSize: 12,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                  pw.Text(
                    'Date: $formattedDate',
                    style: const pw.TextStyle(
                      fontSize: 12,
                      color: PdfColors.grey700,
                    ),
                  ),
                ],
              ),
            ),
            pw.SizedBox(height: 30),
            pw.Container(
              padding: const pw.EdgeInsets.all(16),
              decoration: pw.BoxDecoration(
                border: pw.Border.all(color: PdfColors.purple200, width: 2),
                borderRadius: pw.BorderRadius.circular(8),
              ),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Row(
                    children: [
                      pw.Container(
                        width: 30,
                        height: 30,
                        decoration: pw.BoxDecoration(
                          color: PdfColors.purple100,
                          shape: pw.BoxShape.circle,
                        ),
                        child: pw.Center(
                          child: pw.Text(
                            '✦',
                            style: pw.TextStyle(
                              fontSize: 18,
                              color: PdfColors.purple,
                            ),
                          ),
                        ),
                      ),
                      pw.SizedBox(width: 10),
                      pw.Text(
                        'Celion\'s Reflection',
                        style: pw.TextStyle(
                          fontSize: 16,
                          fontWeight: pw.FontWeight.bold,
                          color: PdfColors.purple,
                        ),
                      ),
                    ],
                  ),
                  pw.SizedBox(height: 12),
                  pw.Text(
                    _celionReflection,
                    style: const pw.TextStyle(fontSize: 11, height: 1.5),
                  ),
                ],
              ),
            ),
            pw.SizedBox(height: 30),
            if (_detectedThemes.isNotEmpty) ...[
              pw.Text(
                'Themes Identified',
                style: pw.TextStyle(
                  fontSize: 16,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
              pw.SizedBox(height: 12),
              pw.Container(
                padding: const pw.EdgeInsets.all(12),
                decoration: pw.BoxDecoration(
                  color: PdfColors.grey50,
                  borderRadius: pw.BorderRadius.circular(8),
                ),
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: _detectedThemes.map((theme) {
                    return pw.Padding(
                      padding: const pw.EdgeInsets.only(bottom: 6),
                      child: pw.Row(
                        crossAxisAlignment: pw.CrossAxisAlignment.start,
                        children: [
                          pw.Text(
                            '• ',
                            style: const pw.TextStyle(fontSize: 11),
                          ),
                          pw.Expanded(
                            child: pw.Text(
                              theme,
                              style: const pw.TextStyle(fontSize: 11),
                            ),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                ),
              ),
              pw.SizedBox(height: 30),
            ],
            if (_answers.isNotEmpty) ...[
              pw.Text(
                'Your Answers',
                style: pw.TextStyle(
                  fontSize: 16,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
              pw.SizedBox(height: 12),
              ...questions.where((q) => _answers.containsKey(q.id)).map((q) {
                final answer = _answers[q.id]!;
                return pw.Container(
                  margin: const pw.EdgeInsets.only(bottom: 16),
                  padding: const pw.EdgeInsets.all(12),
                  decoration: pw.BoxDecoration(
                    border: pw.Border.all(color: PdfColors.grey300),
                    borderRadius: pw.BorderRadius.circular(8),
                  ),
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(
                        q.label,
                        style: pw.TextStyle(
                          fontSize: 10,
                          fontWeight: pw.FontWeight.bold,
                          color: PdfColors.grey700,
                        ),
                      ),
                      pw.SizedBox(height: 4),
                      pw.Text(
                        q.prompt,
                        style: pw.TextStyle(
                          fontSize: 11,
                          fontWeight: pw.FontWeight.bold,
                        ),
                      ),
                      pw.SizedBox(height: 8),
                      pw.Text(
                        answer,
                        style: const pw.TextStyle(fontSize: 10, height: 1.4),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ],
            pw.SizedBox(height: 30),
            pw.Divider(),
            pw.SizedBox(height: 10),
            pw.Center(
              child: pw.Column(
                children: [
                  pw.Text(
                    'Generated with Sober Synq - 12 Step Alchemy',
                    style: const pw.TextStyle(
                      fontSize: 9,
                      color: PdfColors.grey600,
                    ),
                  ),
                  pw.SizedBox(height: 4),
                  pw.Text(
                    'Completed ${_answers.length} questions for Step $stepNumber',
                    style: const pw.TextStyle(
                      fontSize: 9,
                      color: PdfColors.grey600,
                    ),
                  ),
                ],
              ),
            ),
          ];
        },
      ),
    );

    return pdf.save();
  }

  Future<void> _exportToPdf() async {
    if (_isGenerating) return;
    if (_anyPdfBusy) return;
    setState(() => _isExportingPdf = true);
    try {
      final date = DateTime.now();
      final bytes = await _buildReflectionPdfBytes();
      final filename =
          'Step_${stepNumber}_12Step_Alchemy_${date.year}${date.month}${date.day}.pdf';
      await Printing.sharePdf(bytes: bytes, filename: filename);
      if (mounted) {
        Get.snackbar(
          'PDF ready',
          'Use Save to Files or another app to store your reflection.',
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: const Color(0xFF7B5BFF),
          colorText: Colors.white,
          duration: const Duration(seconds: 3),
        );
      }
    } catch (e, st) {
      debugPrint('_exportToPdf error: $e');
      debugPrint('$st');
      if (mounted) {
        Get.snackbar(
          'Export failed',
          'Could not create the PDF. Please try again.',
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: const Color(0xFFFF5722),
          colorText: Colors.white,
        );
      }
    } finally {
      if (mounted) setState(() => _isExportingPdf = false);
    }
  }

  Future<void> _shareWithSponsor() async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) {
      Get.snackbar(
        'Not Logged In',
        'Please log in to share with your sponsor',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: const Color(0xFFFF5722),
        colorText: Colors.white,
        duration: const Duration(seconds: 2),
      );
      return;
    }

    setState(() => _isGeneratingPdf = true);

    try {
      debugPrint('✓ Checking sponsor connection via lineage...');

      String? sponsorUid;
      String? sponsorName;

      // Query the lineage_members collection (where the actual connections are stored)
      try {
        final lineageSnapshot = await _db
            .collection('lineage_members')
            .where('userId', isEqualTo: uid)
            .limit(1)
            .get();

        if (lineageSnapshot.docs.isNotEmpty) {
          final memberDoc = lineageSnapshot.docs.first;
          final data = memberDoc.data();
          sponsorUid = data['sponsorId'] as String?;

          debugPrint('  Found member doc with ID: ${memberDoc.id}');
          debugPrint(
            '  Sponsor ID from lineage_members: ${sponsorUid ?? "null"}',
          );
          debugPrint('  Full member data: $data');
        } else {
          debugPrint('  No document found in lineage_members for userId: $uid');
        }
      } catch (e) {
        debugPrint('  Error querying lineage_members: $e');
      }

      // Fallback: Check user's document directly for sponsorId field
      if (sponsorUid == null || sponsorUid.trim().isEmpty) {
        try {
          final userDoc = await _db.collection('users').doc(uid).get();
          if (userDoc.exists) {
            final userData = userDoc.data();
            sponsorUid = userData?['sponsorId'] as String?;
            debugPrint('  Sponsor ID from users doc: ${sponsorUid ?? "null"}');
          }
        } catch (e) {
          debugPrint('  Error checking users doc: $e');
        }
      }

      debugPrint('  Final Sponsor UID: ${sponsorUid ?? "null"}');

      // If we have a sponsor ID, get their details
      if (sponsorUid != null && sponsorUid.trim().isNotEmpty) {
        try {
          // First try to get sponsor info from lineage_members
          final sponsorLineageQuery = await _db
              .collection('lineage_members')
              .where('userId', isEqualTo: sponsorUid)
              .limit(1)
              .get();

          if (sponsorLineageQuery.docs.isNotEmpty) {
            final sponsorData = sponsorLineageQuery.docs.first.data();
            sponsorName = sponsorData['displayName'] as String?;
            debugPrint('  Sponsor name from lineage_members: $sponsorName');
          }

          // Fallback: get from users collection
          if (sponsorName == null || sponsorName.trim().isEmpty) {
            final sponsorUserDoc = await _db
                .collection('users')
                .doc(sponsorUid)
                .get();
            if (sponsorUserDoc.exists) {
              final sponsorUserData = sponsorUserDoc.data();
              sponsorName =
                  sponsorUserData?['displayName'] as String? ??
                  sponsorUserData?['name'] as String? ??
                  'Your Sponsor';
              debugPrint('  Sponsor name from users: $sponsorName');
            }
          }
        } catch (e) {
          debugPrint('  Could not fetch sponsor details: $e');
          sponsorName = 'Your Sponsor';
        }
      }

      // Check if sponsor is connected
      if (sponsorUid == null || sponsorUid.trim().isEmpty) {
        setState(() => _isGeneratingPdf = false);

        debugPrint(
          '⚠ No sponsor connected after all methods, showing dialog...',
        );

        final shouldNavigate = await showDialog<bool>(
          context: context,
          barrierDismissible: false,
          builder: (BuildContext context) {
            return AlertDialog(
              backgroundColor: const Color(0xFF1A2942),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              title: Text(
                'No Sponsor Connected',
                style: AppTheme.headingMedium.copyWith(
                  color: Colors.white,
                  fontSize: UiScale.s(18),
                ),
              ),
              content: Text(
                'You need to connect with a sponsor first. Would you like to set up your sponsor connection now?',
                style: AppTheme.bodyMedium.copyWith(
                  color: Colors.white.withOpacity(0.8),
                  fontSize: UiScale.s(14),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(false),
                  child: Text(
                    'Cancel',
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.6),
                      fontSize: UiScale.s(14),
                    ),
                  ),
                ),
                ElevatedButton(
                  onPressed: () => Navigator.of(context).pop(true),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF7B5BFF),
                  ),
                  child: Text(
                    'Set Up Sponsor',
                    style: TextStyle(
                      fontSize: UiScale.s(14),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            );
          },
        );

        debugPrint('✓ Dialog dismissed with result: $shouldNavigate');

        if (shouldNavigate == true) {
          await Navigator.of(context).push(
            MaterialPageRoute(
              builder: (context) => const RecoveryLineagePage(),
            ),
          );
        }
        return;
      }

      debugPrint('✅ SPONSOR FOUND! Proceeding with PDF generation...');
      debugPrint('   Sponsor UID: $sponsorUid');
      debugPrint('   Sponsor Name: $sponsorName');

      // Generate PDF
      final date = DateTime.now();
      final userName = _auth.currentUser?.displayName ?? 'Recovery Journey';
      final pdfBytes = await _buildReflectionPdfBytes(
        sponsorNameForHeader: sponsorName,
      );

      debugPrint('✓ PDF generated successfully');

      final output = await getTemporaryDirectory();
      final file = File(
        '${output.path}/Step_${stepNumber}_Reflection_${date.year}${date.month}${date.day}.pdf',
      );
      await file.writeAsBytes(pdfBytes);

      debugPrint('✓ PDF saved to: ${file.path}');

      final stepTitle = _getStepTitle(stepNumber);

      await _db
          .collection('users')
          .doc(sponsorUid)
          .collection('sponsor_shares')
          .add({
            'fromUid': uid,
            'fromName': userName,
            'stepNumber': stepNumber,
            'stepTitle': stepTitle,
            'sharedAt': FieldValue.serverTimestamp(),
            'reflection': _celionReflection,
            'answersCount': _answers.length,
            'themes': _detectedThemes,
          });

      debugPrint('✓ Sharing record saved to Firestore');

      await Share.shareXFiles(
        [XFile(file.path)],
        subject: 'Step $stepNumber Reflection from $userName',
        text:
            'Hi ${sponsorName ?? 'Sponsor'}, I\'ve completed Step $stepNumber and wanted to share my reflection with you.',
      );

      debugPrint('✅ PDF SHARED SUCCESSFULLY!');

      setState(() => _isGeneratingPdf = false);

      if (mounted) {
        Get.snackbar(
          'Shared with Sponsor',
          'Your Step $stepNumber reflection has been shared with ${sponsorName ?? 'your sponsor'}',
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: const Color(0xFF4ADE80),
          colorText: Colors.white,
          duration: const Duration(seconds: 3),
        );
      }
    } catch (e, stackTrace) {
      setState(() => _isGeneratingPdf = false);
      debugPrint('❌ Error in _shareWithSponsor: $e');
      debugPrint('Stack trace: $stackTrace');

      if (mounted) {
        Get.snackbar(
          'Sharing Failed',
          'Unable to share with sponsor. Please try again.',
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: const Color(0xFFFF5722),
          colorText: Colors.white,
          duration: const Duration(seconds: 3),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewPaddingOf(context).bottom;
    return Scaffold(
      backgroundColor: const Color(0xFF0A1628),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.close_rounded),
          color: Colors.white,
          onPressed: _returnToSteps,
        ),
        title: Text(
          'Step $stepNumber Complete',
          style: AppTheme.headingMedium.copyWith(color: Colors.white),
        ),
        centerTitle: true,
      ),
      bottomNavigationBar: _buildBottomActionBar(),
      body: CustomBackground(
        child: SafeArea(
          bottom: false,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: EdgeInsets.fromLTRB(
              UiScale.s(20),
              UiScale.s(8),
              UiScale.s(20),
              UiScale.s(20) + bottomInset,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  _getStepTitle(stepNumber),
                  style: AppTheme.bodyMedium.copyWith(
                    fontSize: UiScale.s(13),
                    color: Colors.white.withOpacity(0.65),
                  ),
                  textAlign: TextAlign.center,
                ),
                SizedBox(height: UiScale.s(12)),
                Container(
                  padding: EdgeInsets.all(UiScale.s(16)),
                  decoration: BoxDecoration(
                    color: const Color(0xFF071229).withOpacity(0.82),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: const Color(0xFF4456C8).withOpacity(0.45),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF000000).withOpacity(0.26),
                        blurRadius: 16,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Your Reflection',
                        style: AppTheme.headingMedium.copyWith(
                          color: Colors.white,
                          fontSize: UiScale.s(18),
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      SizedBox(height: UiScale.s(14)),
                      if (_isGenerating)
                        Padding(
                          padding: EdgeInsets.symmetric(vertical: UiScale.s(28)),
                          child: Center(
                            child: Column(
                              children: [
                                const CircularProgressIndicator(
                                  valueColor: AlwaysStoppedAnimation<Color>(
                                    Color(0xFF7B5BFF),
                                  ),
                                ),
                                SizedBox(height: UiScale.s(12)),
                                Text(
                                  'Generating your reflection...',
                                  style: AppTheme.bodyMedium.copyWith(
                                    fontSize: UiScale.s(13),
                                    color: Colors.white.withOpacity(0.72),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        )
                      else
                        Text(
                          _celionReflection,
                          style: AppTheme.bodyMedium.copyWith(
                            fontSize: UiScale.s(16),
                            color: Colors.white.withOpacity(0.92),
                            height: 1.55,
                          ),
                        ),
                    ],
                  ),
                ),
                SizedBox(height: UiScale.s(14)),
                Row(
                  children: [
                    Expanded(
                      child: _buildPrimaryActionButton(
                        onPressed: _isGenerating || _anyPdfBusy
                            ? null
                            : _shareWithSponsor,
                        label: _isGeneratingPdf ? 'Generating...' : 'Share with Sponsor',
                        backgroundColor: const Color(0xFF11DFFF),
                        foregroundColor: const Color(0xFF001428),
                        icon: Icons.share_rounded,
                        isLoading: _isGeneratingPdf,
                        loadingColor: const Color(0xFF001428),
                      ),
                    ),
                    SizedBox(width: UiScale.s(12)),
                    Expanded(
                      child: _buildPrimaryActionButton(
                        onPressed: _isGenerating || _anyPdfBusy ? null : _exportToPdf,
                        label: _isExportingPdf ? 'Exporting...' : 'Export to PDF',
                        backgroundColor: const Color(0xFF6D4BFF),
                        foregroundColor: Colors.white,
                        icon: Icons.picture_as_pdf_rounded,
                        isLoading: _isExportingPdf,
                        loadingColor: Colors.white,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBottomActionBar() {
    return SafeArea(
      top: false,
      child: Container(
        color: Colors.transparent,
        padding: EdgeInsets.fromLTRB(
          UiScale.s(20),
          UiScale.s(10),
          UiScale.s(20),
          UiScale.s(16),
        ),
        child: Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: _returnToSteps,
                style: OutlinedButton.styleFrom(
                  backgroundColor: const Color(0xFF0A1628).withOpacity(0.75),
                  side: BorderSide(color: Colors.white.withOpacity(0.22)),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  padding: EdgeInsets.symmetric(vertical: UiScale.s(16)),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.arrow_back_rounded,
                      size: UiScale.s(18),
                      color: Colors.white,
                    ),
                    SizedBox(width: UiScale.s(8)),
                    Text(
                      'Return',
                      style: TextStyle(
                        fontSize: UiScale.s(16),
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (_hasNextStep) ...[
              SizedBox(width: UiScale.s(12)),
              Expanded(
                child: ElevatedButton(
                  onPressed: _continueToNextStep,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF7B5BFF),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    padding: EdgeInsets.symmetric(vertical: UiScale.s(16)),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        'Continue',
                        style: TextStyle(
                          fontSize: UiScale.s(16),
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      SizedBox(width: UiScale.s(8)),
                      Icon(Icons.arrow_forward_rounded, size: UiScale.s(18)),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildPrimaryActionButton({
    required VoidCallback? onPressed,
    required String label,
    required Color backgroundColor,
    required Color foregroundColor,
    required IconData icon,
    required bool isLoading,
    required Color loadingColor,
  }) {
    return ElevatedButton(
      onPressed: onPressed,
      style: ElevatedButton.styleFrom(
        backgroundColor: backgroundColor,
        foregroundColor: foregroundColor,
        disabledBackgroundColor: backgroundColor.withOpacity(0.45),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        padding: EdgeInsets.symmetric(
          horizontal: UiScale.s(10),
          vertical: UiScale.s(14),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (isLoading)
            SizedBox(
              width: UiScale.s(18),
              height: UiScale.s(18),
              child: CircularProgressIndicator(
                strokeWidth: 2,
                valueColor: AlwaysStoppedAnimation<Color>(loadingColor),
              ),
            )
          else
            Icon(icon, size: UiScale.s(18)),
          SizedBox(width: UiScale.s(8)),
          Flexible(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                label,
                style: TextStyle(
                  fontSize: UiScale.s(14),
                  fontWeight: FontWeight.w700,
                ),
                maxLines: 1,
              ),
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _buildAnswerCards() {
    final questions = getQuestionsForStep(stepNumber);
    final cards = <Widget>[];

    for (var i = 0; i < questions.length; i++) {
      final q = questions[i];
      final answer = _answers[q.id];

      if (answer != null && answer.trim().isNotEmpty) {
        cards.add(
          Container(
            margin: EdgeInsets.only(bottom: UiScale.s(16)),
            padding: EdgeInsets.all(UiScale.s(16)),
            decoration: BoxDecoration(
              color: const Color(0xFF0A1628).withOpacity(0.78),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.white.withOpacity(0.1)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  q.label,
                  style: AppTheme.bodyMedium.copyWith(
                    fontSize: UiScale.s(12),
                    color: const Color(0xFFC9A96E),
                    fontWeight: FontWeight.w600,
                  ),
                ),
                SizedBox(height: UiScale.s(8)),
                Text(
                  q.prompt,
                  style: AppTheme.bodyMedium.copyWith(
                    fontSize: UiScale.s(13),
                    color: Colors.white.withOpacity(0.8),
                    fontWeight: FontWeight.w600,
                  ),
                ),
                SizedBox(height: UiScale.s(12)),
                Text(
                  answer.length > 200
                      ? '${answer.substring(0, 200)}...'
                      : answer,
                  style: AppTheme.bodyMedium.copyWith(
                    fontSize: UiScale.s(12),
                    color: Colors.white.withOpacity(0.7),
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
        );
      }
    }

    return cards;
  }
}
