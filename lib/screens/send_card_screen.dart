import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../services/storage_service.dart';

class SendCardScreen extends StatefulWidget {
  final String userName;

  const SendCardScreen({super.key, required this.userName});

  @override
  State<SendCardScreen> createState() => _SendCardScreenState();
}

class _SendCardScreenState extends State<SendCardScreen> {
  final _titleCtrl = TextEditingController();
  final _noteCtrl = TextEditingController();
  final _toCtrl = TextEditingController();
  final _storageSvc = StorageService();

  bool _sending = false;
  File? _imageFile;
  String? _imageUrl;

  static const Color _bg = Color(0xFF0F172A);
  static const Color _bgSoft = Color(0xFF111827);
  static const Color _surface = Color(0xFF111827);
  static const Color _input = Color(0xFF1F2937);
  static const Color _border = Color(0xFF374151);
  static const Color _primary = Color(0xFF6366F1);
  static const Color _textStrong = Color(0xFFF9FAFB);
  static const Color _textMuted = Color(0xFF9CA3AF);

  @override
  void dispose() {
    _titleCtrl.dispose();
    _noteCtrl.dispose();
    _toCtrl.dispose();
    super.dispose();
  }

  Future<void> _sendCard() async {
    if (_sending) return;
    final title = _titleCtrl.text.trim();
    final note = _noteCtrl.text.trim();
    final toEmail = _toCtrl.text.trim();

    if (title.isEmpty || note.isEmpty || toEmail.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please add a title, message, and recipient email.')),
      );
      return;
    }

    setState(() => _sending = true);
    try {
      final user = FirebaseAuth.instance.currentUser;
      String? imageUrl = _imageUrl;
      if (imageUrl == null && _imageFile != null) {
        final ownerId = user?.uid ?? 'anonymous';
        imageUrl = await _storageSvc.uploadCardImage(ownerId, _imageFile!);
      }

      final fromLabel = user?.email ?? widget.userName;
      final textBody = StringBuffer()
        ..writeln(note)
        ..writeln('')
        ..writeln('— ${fromLabel.isEmpty ? 'SOBERSYNQ' : fromLabel}');
      if (imageUrl != null) {
        textBody.writeln('');
        textBody.writeln('Card image: $imageUrl');
      }

      final htmlBody = '''
      <div style="font-family:Arial,sans-serif;line-height:1.6;">
        <h2>${_escapeHtml(title)}</h2>
        <p>${_escapeHtml(note).replaceAll('\n', '<br/>')}</p>
        <p style="margin-top:16px;">— ${_escapeHtml(fromLabel.isEmpty ? 'SOBERSYNQ' : fromLabel)}</p>
        ${imageUrl != null ? '<p><a href="$imageUrl">View card image</a></p>' : ''}
      </div>
      ''';

      await FirebaseFirestore.instance.collection('mail').add({
        'to': toEmail,
        'replyTo': user?.email,
        'message': {
          'subject': title,
          'text': textBody.toString(),
          'html': htmlBody,
        },
        'createdAt': FieldValue.serverTimestamp(),
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Card sent to email.')),
      );
      if (mounted) Navigator.pop(context);
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to send. $e')),
      );
      // Optional fallback: open email client
      final uri = Uri(
        scheme: 'mailto',
        path: _toCtrl.text.trim(),
        queryParameters: {
          'subject': _titleCtrl.text.trim(),
          'body': _noteCtrl.text.trim(),
        },
      );
      await launchUrl(uri);
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  String _escapeHtml(String input) {
    return input
        .replaceAll('&', '&amp;')
        .replaceAll('<', '&lt;')
        .replaceAll('>', '&gt;')
        .replaceAll('"', '&quot;')
        .replaceAll("'", '&#39;');
  }

  Future<void> _changeImage() async {
    final picked = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const _CardImagePickerSheet(),
    );
    if (!mounted || picked == null) return;
    if (picked == '__upload__') {
      final file = await _storageSvc.pickImage();
      if (!mounted || file == null) return;
      setState(() {
        _imageFile = file;
        _imageUrl = null;
      });
      return;
    }

    setState(() {
      _imageUrl = picked;
      _imageFile = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  _circleBtn(Icons.close, () => Navigator.pop(context)),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'From \u2022 ${widget.userName.isEmpty ? 'You' : widget.userName}',
                      style: const TextStyle(
                        color: _textMuted,
                        fontWeight: FontWeight.w600,
                        fontSize: 16,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 12),
                  FilledButton(
                    onPressed: _sending ? null : _sendCard,
                    style: FilledButton.styleFrom(
                      backgroundColor: _primary,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
                    ),
                    child: Text(
                      _sending ? 'Sending...' : 'Send',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              _cardPreview(),
              const SizedBox(height: 18),
              _sectionCard(
                title: 'Event Title',
                child: _field(
                  controller: _titleCtrl,
                  hintText: 'Add a title...',
                  icon: Icons.edit_note,
                  textStyle: const TextStyle(
                    color: _textStrong,
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(height: 14),
              _sectionCard(
                title: 'Recipient Email',
                child: _field(
                  controller: _toCtrl,
                  hintText: 'name@email.com',
                  icon: Icons.email_outlined,
                  keyboardType: TextInputType.emailAddress,
                ),
              ),
              const SizedBox(height: 14),
              _sectionCard(
                title: 'Message',
                child: _messageField(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _cardPreview() {
    final screenWidth = MediaQuery.of(context).size.width;
    final cardSize = (screenWidth * 0.78).clamp(260.0, 340.0);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Center(
          child: Transform.rotate(
            angle: -0.06,
            child: Container(
              width: cardSize,
              height: cardSize,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(24),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.45),
                  blurRadius: 26,
                  offset: const Offset(0, 16),
                ),
                BoxShadow(
                  color: _primary.withValues(alpha: 0.25),
                  blurRadius: 30,
                  offset: const Offset(0, 12),
                ),
              ],
            ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(24),
                child: _imageFile != null
                    ? Image.file(_imageFile!, fit: BoxFit.cover)
                    : _imageUrl != null
                        ? Image.network(_imageUrl!, fit: BoxFit.cover)
                        : Container(
                            decoration: const BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [Color(0xFF4F46E5), Color(0xFF6366F1), Color(0xFF818CF8)],
                              ),
                            ),
                            child: const Center(
                              child: Text(
                                'EVENTS',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 40,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 1.2,
                                ),
                              ),
                            ),
                          ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 10),
        Center(
          child: OutlinedButton.icon(
            onPressed: _changeImage,
            style: OutlinedButton.styleFrom(
              foregroundColor: _textStrong,
              side: const BorderSide(color: _border),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              backgroundColor: _surface,
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
            ),
            icon: const Icon(Icons.add_photo_alternate_outlined),
            label: const Text('Change image'),
          ),
        ),
      ],
    );
  }

  Widget _circleBtn(IconData icon, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: Container(
        width: 46,
        height: 46,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: _input,
          border: Border.all(color: _border),
        ),
        child: Icon(icon, size: 22, color: _textStrong),
      ),
    );
  }

  Widget _sectionCard({required String title, required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: _textMuted,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 10),
          child,
        ],
      ),
    );
  }

  Widget _field({
    required TextEditingController controller,
    required String hintText,
    required IconData icon,
    TextInputType? keyboardType,
    int? maxLines,
    TextStyle? textStyle,
  }) {
    final isMultiline = (maxLines ?? 1) > 1;
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      maxLines: maxLines ?? 1,
      style: textStyle ?? const TextStyle(color: _textStrong, fontSize: 16),
      textAlignVertical: isMultiline ? TextAlignVertical.top : TextAlignVertical.center,
      cursorColor: _primary,
      decoration: InputDecoration(
        filled: true,
        fillColor: _input,
        hintText: hintText,
        hintStyle: const TextStyle(color: _textMuted),
        alignLabelWithHint: isMultiline,
        isDense: isMultiline,
        prefixIcon: Icon(icon, color: _textMuted),
        prefixIconConstraints: const BoxConstraints(minWidth: 48, minHeight: 48),
        contentPadding: EdgeInsets.symmetric(
          horizontal: 14,
          vertical: isMultiline ? 10 : 14,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: _border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: _primary, width: 1.4),
        ),
      ),
    );
  }

  Widget _messageField() {
    return Container(
      decoration: BoxDecoration(
        color: _input,
        borderRadius: BorderRadius.circular(12),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Icon(Icons.chat_bubble_outline, color: _textMuted),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: TextField(
              controller: _noteCtrl,
              maxLines: 6,
              style: const TextStyle(color: _textStrong, fontSize: 16),
              cursorColor: _primary,
              decoration: const InputDecoration(
                isDense: true,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                fillColor: Colors.transparent,
                filled: true,
                hintText: 'Write the body of your card',
                hintStyle: TextStyle(color: _textMuted),
                contentPadding: EdgeInsets.only(top: 2),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Theme/font/effect controls removed per request.
}

class _CardImagePickerSheet extends StatefulWidget {
  const _CardImagePickerSheet();

  @override
  State<_CardImagePickerSheet> createState() => _CardImagePickerSheetState();
}

class _CardImagePickerSheetState extends State<_CardImagePickerSheet> {
  final _searchCtrl = TextEditingController();
  List<String> _urls = const [];
  static const _quickTags = ['Happy Birthday', 'Thinking of You', 'Thank You', 'Funny'];

  @override
  void initState() {
    super.initState();
    _generate();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _generate({String query = ''}) {
    final stamp = DateTime.now().millisecondsSinceEpoch;
    final seedBase = query.trim().isEmpty
        ? 'card-picker'
        : 'card_${query.trim().replaceAll(RegExp(r'\\s+'), '_')}';
    final next = List<String>.generate(40, (i) {
      final seed = Uri.encodeComponent('${seedBase}_${stamp}_$i');
      return 'https://picsum.photos/seed/$seed/700/900';
    });
    setState(() => _urls = next);
  }

  @override
  Widget build(BuildContext context) {
    return FractionallySizedBox(
      heightFactor: 0.88,
      child: Container(
        decoration: const BoxDecoration(
          color: Color(0xFFF1F4FF),
          borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
        ),
        child: Column(
          children: [
            const SizedBox(height: 10),
            Container(
              width: 64,
              height: 6,
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(999),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 14, 14, 8),
              child: TextField(
                controller: _searchCtrl,
                onSubmitted: (v) => _generate(query: v),
                decoration: InputDecoration(
                  hintText: 'Find an image...',
                  hintStyle: TextStyle(color: Colors.black.withValues(alpha: 0.42)),
                  prefixIcon: const Icon(Icons.search),
                  filled: true,
                  fillColor: Colors.white.withValues(alpha: 0.92),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: Colors.black.withValues(alpha: 0.15)),
                  ),
                ),
              ),
            ),
            SizedBox(
              height: 46,
              child: ListView.separated(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                scrollDirection: Axis.horizontal,
                itemCount: _quickTags.length,
                separatorBuilder: (_, __) => const SizedBox(width: 10),
                itemBuilder: (_, i) {
                  final tag = _quickTags[i];
                  return InkWell(
                    onTap: () {
                      _searchCtrl.text = tag;
                      _generate(query: tag);
                    },
                    borderRadius: BorderRadius.circular(999),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 18),
                      decoration: BoxDecoration(
                        color: const Color(0xFFD9E3F7),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Center(
                        child: Text(
                          tag,
                          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 18),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 10),
            Expanded(
              child: Stack(
                children: [
                  GridView.builder(
                    padding: const EdgeInsets.fromLTRB(8, 0, 8, 80),
                    itemCount: _urls.length,
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      crossAxisSpacing: 2,
                      mainAxisSpacing: 2,
                    ),
                    itemBuilder: (_, i) {
                      final url = _urls[i];
                      return InkWell(
                        onTap: () => Navigator.pop(context, url),
                        child: Image.network(url, fit: BoxFit.cover),
                      );
                    },
                  ),
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 14,
                    child: Center(
                      child: FilledButton.icon(
                        onPressed: () => Navigator.pop(context, '__upload__'),
                        style: FilledButton.styleFrom(
                          backgroundColor: Colors.black,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 12),
                        ),
                        icon: const Icon(Icons.upload),
                        label: const Text('Upload image', style: TextStyle(fontWeight: FontWeight.w700)),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
