import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';

import '../../../../../core/theme/app_theme.dart';
import '../../../../../core/utils/ui_scale.dart';
import '../../../../../core/widgets/custom_background.dart';
import '../../data/wp_post.dart';

class BlogDetailsPage extends StatefulWidget {
  const BlogDetailsPage({super.key, required this.post});

  final WpPost post;

  @override
  State<BlogDetailsPage> createState() => _BlogDetailsPageState();
}

class _BlogDetailsPageState extends State<BlogDetailsPage> {
  late final AudioPlayer _player;
  Duration _position = Duration.zero;
  Duration _duration = Duration.zero;
  PlayerState _state = PlayerState.stopped;

  @override
  void initState() {
    super.initState();
    _player = AudioPlayer();
    // Log when blog details opens
    // ignore: avoid_print
    print('BlogDetailsPage opened: id=${widget.post.id}, title=${widget.post.title}');
    _player.onPlayerStateChanged.listen((state) {
      if (!mounted) return;
      setState(() => _state = state);
    });
    _player.onDurationChanged.listen((duration) {
      if (!mounted) return;
      setState(() => _duration = duration);
    });
    _player.onPositionChanged.listen((position) {
      if (!mounted) return;
      setState(() => _position = position);
    });
    _player.onPlayerComplete.listen((_) {
      if (!mounted) return;
      setState(() {
        _state = PlayerState.completed;
        _position = _duration;
      });
    });
  }

  @override
  void dispose() {
    _player.stop();
    _player.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final paragraphs = _paragraphs();

    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      body: CustomBackground(
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: UiScale.s(12),
                  vertical: UiScale.s(8),
                ),
                child: Row(
                  children: [
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.arrow_back_ios_new_rounded),
                      color: Colors.white,
                    ),
                    Expanded(
                      child: Text(
                        'Blog Recovery',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: UiScale.s(18),
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: EdgeInsets.fromLTRB(
                    UiScale.s(20),
                    UiScale.s(6),
                    UiScale.s(20),
                    UiScale.s(28),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          _pill(widget.post.category.toUpperCase()),
                          SizedBox(width: UiScale.s(8)),
                          _pill('5 MINUTES', muted: true),
                          const Spacer(),
                          Text(
                            widget.post.date,
                            style: TextStyle(
                              color: Colors.white.withOpacity(0.6),
                              fontSize: UiScale.s(11),
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: UiScale.s(14)),
                      Text(
                        widget.post.title,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: UiScale.s(24),
                          fontWeight: FontWeight.w800,
                          height: 1.25,
                        ),
                      ),
                      SizedBox(height: UiScale.s(10)),
                      Row(
                        children: [
                          CircleAvatar(
                            radius: UiScale.s(16),
                            backgroundColor: const Color(0xFF2B1E4A),
                            child: Text(
                              widget.post.author.isNotEmpty
                                  ? widget.post.author[0].toUpperCase()
                                  : 'S',
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
                                fontSize: UiScale.s(13),
                              ),
                            ),
                          ),
                          SizedBox(width: UiScale.s(10)),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  widget.post.author,
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: UiScale.s(14),
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                Text(
                                  'Bleu Byron ? Founder',
                                  style: TextStyle(
                                    color: const Color(0xFFC9A84C),
                                    fontSize: UiScale.s(12),
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: UiScale.s(16)),
                      if (widget.post.audioUrl.isNotEmpty) _audioBar(),
                      if (widget.post.audioUrl.isNotEmpty)
                        SizedBox(height: UiScale.s(16)),
                      Container(
                        height: 1,
                        color: Colors.white.withOpacity(0.12),
                      ),
                      SizedBox(height: UiScale.s(16)),
                      ...paragraphs.map(
                        (text) => Padding(
                          padding: EdgeInsets.only(bottom: UiScale.s(12)),
                          child: Text(
                            text,
                            style: TextStyle(
                              color: Colors.white.withOpacity(0.86),
                              fontSize: UiScale.s(14),
                              height: 1.55,
                            ),
                          ),
                        ),
                      ),
                      if (paragraphs.isEmpty)
                        Text(
                          widget.post.plainDisplayStatement,
                          style: TextStyle(
                            color: Colors.white.withOpacity(0.86),
                            fontSize: UiScale.s(14),
                            height: 1.55,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _audioBar() {
    final progress = _duration.inMilliseconds == 0
        ? 0.0
        : _position.inMilliseconds / _duration.inMilliseconds;
    final isPlaying = _state == PlayerState.playing;

    return Container(
      padding: EdgeInsets.all(UiScale.s(12)),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.05),
        borderRadius: BorderRadius.circular(UiScale.s(14)),
        border: Border.all(color: Colors.white.withOpacity(0.08)),
      ),
      child: Row(
        children: [
          InkWell(
            onTap: _togglePlayback,
            borderRadius: BorderRadius.circular(UiScale.s(12)),
            child: Container(
              width: UiScale.s(46),
              height: UiScale.s(46),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(UiScale.s(12)),
                gradient: const LinearGradient(
                  colors: [Color(0xFFB8A9FF), Color(0xFFC9A84C)],
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.25),
                    blurRadius: UiScale.s(10),
                    offset: Offset(0, UiScale.s(4)),
                  ),
                ],
              ),
              child: Icon(
                isPlaying ? Icons.stop : Icons.play_arrow,
                color: Colors.black,
                size: UiScale.s(24),
              ),
            ),
          ),
          SizedBox(width: UiScale.s(12)),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Listen to this post',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    fontSize: UiScale.s(13),
                  ),
                ),
                SizedBox(height: UiScale.s(6)),
                ClipRRect(
                  borderRadius: BorderRadius.circular(UiScale.s(6)),
                  child: LinearProgressIndicator(
                    value: progress.clamp(0.0, 1.0),
                    backgroundColor: Colors.white.withOpacity(0.1),
                    valueColor: AlwaysStoppedAnimation<Color>(
                      isPlaying ? const Color(0xFFC9A84C) : Colors.white70,
                    ),
                    minHeight: UiScale.s(6),
                  ),
                ),
                SizedBox(height: UiScale.s(6)),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      _formatDuration(_position),
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.7),
                        fontSize: UiScale.s(10),
                      ),
                    ),
                    Text(
                      _formatDuration(_duration),
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.7),
                        fontSize: UiScale.s(10),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          SizedBox(width: UiScale.s(12)),
          AnimatedOpacity(
            duration: const Duration(milliseconds: 320),
            opacity: isPlaying ? 1 : 0.4,
            child: AnimatedRotation(
              duration: const Duration(milliseconds: 520),
              turns: isPlaying ? (_position.inMilliseconds % 8000) / 8000 : 0,
              child: const Icon(
                Icons.graphic_eq,
                color: Color(0xFFC9A84C),
                size: 28,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _togglePlayback() async {
    if (widget.post.audioUrl.isEmpty) return;
    if (_state == PlayerState.playing) {
      await _player.stop();
      setState(() => _position = Duration.zero);
      return;
    }

    try {
      await _player.stop();
      await _player.play(UrlSource(widget.post.audioUrl));
    } catch (_) {
      _showSnack('Unable to play audio right now.');
    }
  }

  List<String> _paragraphs() {
    final fromStatement = _extractParagraphs(widget.post.displayStatement);
    if (fromStatement.isNotEmpty) return fromStatement;

    final fromDescription = _extractParagraphs(widget.post.description);
    if (fromDescription.isNotEmpty) return fromDescription;

    return <String>[];
  }

  List<String> _extractParagraphs(String html) {
    if (html.isEmpty) return const <String>[];

    final pTags =
        RegExp(r'<p[^>]*>(.*?)</p>', dotAll: true, caseSensitive: false)
            .allMatches(html)
            .map((m) => _stripHtml(m.group(1) ?? ''))
            .where((text) => text.isNotEmpty)
            .toList();
    if (pTags.isNotEmpty) return pTags;

    return html
        .split(RegExp(r'<p[^>]*>|</p>', caseSensitive: false))
        .map((p) => _stripHtml(p))
        .where((p) => p.isNotEmpty)
        .toList();
  }

  String _stripHtml(String value) => value
      .replaceAll(RegExp(r'<[^>]*>'), ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();

  String _formatDuration(Duration duration) {
    final totalSeconds = duration.inSeconds;
    final minutes = (totalSeconds ~/ 60).toString().padLeft(2, '0');
    final seconds = (totalSeconds % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  void _showSnack(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
      );
  }

  Widget _pill(String text, {bool muted = false}) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: UiScale.s(10),
        vertical: UiScale.s(5),
      ),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: muted
              ? Colors.white.withOpacity(0.22)
              : const Color(0xFFC9A84C),
        ),
        color: muted
            ? Colors.white.withOpacity(0.06)
            : const Color(0xFFC9A84C).withOpacity(0.08),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: muted
              ? Colors.white.withOpacity(0.82)
              : const Color(0xFFC9A84C),
          fontSize: UiScale.s(10),
          fontWeight: FontWeight.w800,
          letterSpacing: 0.7,
        ),
      ),
    );
  }
}
