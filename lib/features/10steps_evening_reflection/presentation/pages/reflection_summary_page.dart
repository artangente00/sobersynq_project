import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../controllers/evening_reflection_controller.dart';
import 'package:sober_synq/core/models/reflection_models.dart';

class ReflectionSummaryPage extends StatelessWidget {
  const ReflectionSummaryPage({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<EveningReflectionController>();

    return Scaffold(
      backgroundColor: const Color(0xFF0F172A),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: const Color(0xFF22D3EE).withOpacity(0.3),
              ),
            ),
            child: const Icon(Icons.arrow_back, color: Colors.white),
          ),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: const Text(
          'Your Evening Reflection',
          style: TextStyle(
            color: Colors.white,
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      body: Obx(
        () => SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHeaderCard(controller),
              const SizedBox(height: 24),

              if (controller.aiSummary.value.isNotEmpty)
                _buildAISummaryCard(controller),

              const SizedBox(height: 24),

              const Text(
                'Your Responses',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 16),

              ...ReflectionData.questions.map((question) {
                final answer = controller.answers[question.id];
                if (answer == null) return const SizedBox.shrink();
                return _buildQuestionAnswerCard(question, answer);
              }).toList(),

              const SizedBox(height: 32),

              _buildStatsCard(controller),

              const SizedBox(height: 24),

              _buildActionButtons(context, controller),

              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeaderCard(EveningReflectionController controller) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            const Color(0xFF7C3AED).withOpacity(0.3),
            const Color(0xFF06B6D4).withOpacity(0.3),
          ],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFF22D3EE).withOpacity(0.3)),
      ),
      child: Column(
        children: [
          const Icon(Icons.auto_awesome, color: Color(0xFF22D3EE), size: 48),
          const SizedBox(height: 16),
          const Text(
            'Reflection Complete',
            style: TextStyle(
              color: Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            DateTime.now().toString().split(' ')[0],
            style: TextStyle(
              color: Colors.white.withOpacity(0.7),
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAISummaryCard(EveningReflectionController controller) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            const Color(0xFFEC4899).withOpacity(0.2),
            const Color(0xFF8B5CF6).withOpacity(0.2),
          ],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFEC4899).withOpacity(0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFEC4899).withOpacity(0.2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.psychology,
                  color: Color(0xFFEC4899),
                  size: 24,
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Text(
                  'AI Insight',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            controller.aiSummary.value,
            style: TextStyle(
              color: Colors.white.withOpacity(0.9),
              fontSize: 12,
              fontStyle: FontStyle.italic,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuestionAnswerCard(
    ReflectionQuestion question,
    ReflectionAnswer answer,
  ) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.05),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withOpacity(0.1)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFF22D3EE).withOpacity(0.2),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  'Q${question.id}',
                  style: const TextStyle(
                    color: Color(0xFF22D3EE),
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  question.question,
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.9),
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    height: 1.4,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          if (answer.selectedOptions.isNotEmpty)
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: answer.selectedOptions.map((option) {
                return Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        const Color(0xFF8B5CF6).withOpacity(0.3),
                        const Color(0xFF06B6D4).withOpacity(0.3),
                      ],
                    ),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: const Color(0xFF8B5CF6).withOpacity(0.5),
                    ),
                  ),
                  child: Text(
                    option,
                    style: const TextStyle(color: Colors.white, fontSize: 12),
                  ),
                );
              }).toList(),
            ),

          if (answer.textInput?.isNotEmpty == true) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.05),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.white.withOpacity(0.1)),
              ),
              child: Text(
                answer.textInput!,
                style: TextStyle(
                  color: Colors.white.withOpacity(0.8),
                  fontSize: 12,
                  fontStyle: FontStyle.italic,
                  height: 1.4,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildStatsCard(EveningReflectionController controller) {
    final stats = controller.getReflectionStats();

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.05),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF22D3EE).withOpacity(0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Reflection Stats',
            style: TextStyle(
              color: Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildStatItem(
                'Answered',
                '${stats['answered']}/${stats['total']}',
                Icons.check_circle,
                const Color(0xFF22D3EE),
              ),
              _buildStatItem(
                'Complete',
                '${(stats['completionRate'] as double).toStringAsFixed(0)}%',
                Icons.analytics,
                const Color(0xFF8B5CF6),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatItem(
    String label,
    String value,
    IconData icon,
    Color color,
  ) {
    return Column(
      children: [
        Icon(icon, color: color, size: 32),
        const SizedBox(height: 8),
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 12,
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(
          label,
          style: TextStyle(color: Colors.white.withOpacity(0.6), fontSize: 12),
        ),
      ],
    );
  }

  Widget _buildActionButtons(
    BuildContext context,
    EveningReflectionController controller,
  ) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _actionBtn(
                icon: Icons.email_outlined,
                label: 'Email',
                color: const Color(0xFF22D3EE),
                onTap: () => _shareViaEmail(controller),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _actionBtn(
                icon: Icons.share,
                label: 'Share',
                color: const Color(0xFF8B5CF6),
                onTap: () => _shareNative(controller),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: () => _exportToPdf(context, controller),
            icon: const Icon(Icons.picture_as_pdf_outlined),
            label: const Text('Export as PDF'),
            style: OutlinedButton.styleFrom(
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 16),
              side: BorderSide(color: Colors.white.withOpacity(0.3)),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _actionBtn({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withOpacity(0.4)),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 24),
            const SizedBox(height: 6),
            Text(
              label,
              style: TextStyle(
                color: color,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── Sharing helpers ──────────────────────────────────────────────────────

  String _buildReflectionText(EveningReflectionController c) {
    final buf = StringBuffer();
    buf.writeln(
      'My Evening Reflection — ${DateTime.now().toString().split(' ')[0]}',
    );
    buf.writeln();
    if (c.aiSummary.value.isNotEmpty) {
      buf.writeln('Insight from Celion:');
      buf.writeln(c.aiSummary.value);
      buf.writeln();
    }
    for (final q in ReflectionData.questions) {
      final a = c.answers[q.id];
      if (a == null) continue;
      buf.writeln(q.question);
      if (a.selectedOptions.isNotEmpty) {
        buf.writeln('→ ${a.selectedOptions.join(', ')}');
      }
      if (a.textInput?.isNotEmpty == true) buf.writeln('  ${a.textInput}');
      buf.writeln();
    }
    buf.writeln('— Completed with SoberSynq');
    return buf.toString();
  }

  Future<void> _shareViaEmail(EveningReflectionController c) async {
    final text = Uri.encodeComponent(_buildReflectionText(c));
    final subject = Uri.encodeComponent('My Evening Reflection — SoberSynq');
    final uri = Uri.parse('mailto:?subject=$subject&body=$text');
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    } else {
      Get.snackbar(
        'Error',
        'Could not open email client.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.redAccent,
        colorText: Colors.white,
      );
    }
  }

  void _shareNative(EveningReflectionController c) {
    Share.share(
      _buildReflectionText(c),
      subject: 'My Evening Reflection — SoberSynq',
    );
  }

  // ── PDF export ───────────────────────────────────────────────────────────

  Future<void> _exportToPdf(
    BuildContext context,
    EveningReflectionController c,
  ) async {
    try {
      final bytes = await _buildPdfBytes(c);
      final date = DateTime.now();
      await Printing.sharePdf(
        bytes: bytes,
        filename:
            'Evening_Reflection_${date.year}${date.month.toString().padLeft(2, '0')}${date.day.toString().padLeft(2, '0')}.pdf',
      );
    } catch (e) {
      Get.snackbar(
        'Export failed',
        'Could not create PDF. Please try again.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.redAccent,
        colorText: Colors.white,
      );
    }
  }

  Future<Uint8List> _buildPdfBytes(EveningReflectionController c) async {
    final pdf = pw.Document();
    final user =
        FirebaseAuth.instance.currentUser?.displayName ?? 'SoberSynq User';
    final date = DateTime.now();

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(40),
        build: (_) => [
          // Header
          pw.Container(
            padding: const pw.EdgeInsets.only(bottom: 16),
            decoration: const pw.BoxDecoration(
              border: pw.Border(
                bottom: pw.BorderSide(width: 2, color: PdfColors.purple),
              ),
            ),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(
                  'SoberSynq — Evening Reflection',
                  style: pw.TextStyle(
                    fontSize: 20,
                    fontWeight: pw.FontWeight.bold,
                    color: PdfColors.purple,
                  ),
                ),
                pw.SizedBox(height: 4),
                pw.Text(
                  '${date.month}/${date.day}/${date.year}  ·  $user',
                  style: const pw.TextStyle(
                    fontSize: 11,
                    color: PdfColors.grey,
                  ),
                ),
              ],
            ),
          ),
          pw.SizedBox(height: 20),

          // AI Insight
          if (c.aiSummary.value.isNotEmpty) ...[
            pw.Container(
              padding: const pw.EdgeInsets.all(14),
              decoration: pw.BoxDecoration(
                border: pw.Border.all(color: PdfColors.purple300),
                borderRadius: const pw.BorderRadius.all(
                  pw.Radius.circular(8),
                ),
              ),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    "Celion's Insight",
                    style: pw.TextStyle(
                      fontSize: 13,
                      fontWeight: pw.FontWeight.bold,
                      color: PdfColors.purple,
                    ),
                  ),
                  pw.SizedBox(height: 8),
                  pw.Text(
                    c.aiSummary.value,
                    style: const pw.TextStyle(fontSize: 11),
                  ),
                ],
              ),
            ),
            pw.SizedBox(height: 20),
          ],

          // Q&A
          pw.Text(
            'Your Responses',
            style: pw.TextStyle(
              fontSize: 14,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
          pw.SizedBox(height: 12),

          ...ReflectionData.questions
              .where((q) => c.answers[q.id] != null)
              .map((q) {
                final a = c.answers[q.id]!;
                return pw.Container(
                  margin: const pw.EdgeInsets.only(bottom: 12),
                  padding: const pw.EdgeInsets.all(12),
                  decoration: pw.BoxDecoration(
                    color: PdfColors.grey100,
                    borderRadius: const pw.BorderRadius.all(
                      pw.Radius.circular(6),
                    ),
                  ),
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(
                        q.question,
                        style: pw.TextStyle(
                          fontSize: 11,
                          fontWeight: pw.FontWeight.bold,
                        ),
                      ),
                      if (a.selectedOptions.isNotEmpty) ...[
                        pw.SizedBox(height: 4),
                        pw.Text(
                          a.selectedOptions.join(', '),
                          style: const pw.TextStyle(fontSize: 11),
                        ),
                      ],
                      if (a.textInput?.isNotEmpty == true) ...[
                        pw.SizedBox(height: 4),
                        pw.Text(
                          a.textInput!,
                          style: const pw.TextStyle(
                            fontSize: 11,
                            color: PdfColors.grey700,
                          ),
                        ),
                      ],
                    ],
                  ),
                );
              }),

          // Footer
          pw.SizedBox(height: 20),
          pw.Divider(),
          pw.Center(
            child: pw.Text(
              'Generated with SoberSynq',
              style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey),
            ),
          ),
        ],
      ),
    );

    return pdf.save();
  }
}
