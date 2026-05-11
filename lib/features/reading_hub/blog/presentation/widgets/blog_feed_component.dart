import 'package:flutter/material.dart';

import 'package:audioplayers/audioplayers.dart';

import '../../../../../core/theme/app_theme.dart';

import '../../../../../core/utils/ui_scale.dart';

import '../../../../../core/widgets/custom_background.dart';

import '../../data/blog_api_service.dart';

import '../../data/wp_post.dart';

import '../pages/blog_details_page.dart';

class BlogFeedComponent extends StatefulWidget {
  const BlogFeedComponent({super.key});

  @override
  State<BlogFeedComponent> createState() => _BlogFeedComponentState();
}

class _BlogFeedComponentState extends State<BlogFeedComponent> {
  static const int _recentPageSize = 5;
  static const int _initialRecentVisibleCount = _recentPageSize;

  static const List<_BadgePalette> _categoryPalettes = [
    _BadgePalette(
      fill: Color(0x2A24D2FF),
      border: Color(0xFF24D2FF),
      text: Color(0xFF7DE8FF),
    ),
    _BadgePalette(
      fill: Color(0x2AFF8A5B),
      border: Color(0xFFFF8A5B),
      text: Color(0xFFFFBE9D),
    ),
    _BadgePalette(
      fill: Color(0x2AA98BFF),
      border: Color(0xFFA98BFF),
      text: Color(0xFFD2C3FF),
    ),
    _BadgePalette(
      fill: Color(0x2AF5C411),
      border: Color(0xFFF5C411),
      text: Color(0xFFFFDF73),
    ),
    _BadgePalette(
      fill: Color(0x2A43E6A4),
      border: Color(0xFF43E6A4),
      text: Color(0xFF9FF4D2),
    ),
    _BadgePalette(
      fill: Color(0x2AFF5DA2),
      border: Color(0xFFFF5DA2),
      text: Color(0xFFFFB3D1),
    ),
    _BadgePalette(
      fill: Color(0x2A5B8CFF),
      border: Color(0xFF5B8CFF),
      text: Color(0xFFBCD0FF),
    ),
    _BadgePalette(
      fill: Color(0x2AFFB84D),
      border: Color(0xFFFFB84D),
      text: Color(0xFFFFD7A0),
    ),
    _BadgePalette(
      fill: Color(0x2A6FE56F),
      border: Color(0xFF6FE56F),
      text: Color(0xFFBFF5BF),
    ),
    _BadgePalette(
      fill: Color(0x2AD76BFF),
      border: Color(0xFFD76BFF),
      text: Color(0xFFF0BEFF),
    ),
  ];

  final BlogApiService _service = BlogApiService();

  final ScrollController _scrollController = ScrollController();

  final AudioPlayer _audioPlayer = AudioPlayer();

  int? _playingPostId;

  PlayerState _playerState = PlayerState.stopped;

  late Future<List<WpPost>> _postsFuture;

  int _visibleRecentCount = _initialRecentVisibleCount;
  double _currentHeroHeight = 360;
  String? _selectedCategory;

  bool _showStickyHeader = false;
  bool _isLoadingMore = false;

  @override
  void initState() {
    super.initState();

    _postsFuture = _service.fetchPosts();

    _audioPlayer.onPlayerStateChanged.listen((state) {
      if (!mounted) return;

      setState(() => _playerState = state);
    });

    _audioPlayer.onPlayerComplete.listen((_) {
      if (!mounted) return;

      setState(() {
        _playerState = PlayerState.stopped;

        _playingPostId = null;
      });
    });

    _scrollController.addListener(_handleScroll);
  }

  @override
  void dispose() {
    _scrollController.removeListener(_handleScroll);

    _scrollController.dispose();

    _audioPlayer.dispose();

    super.dispose();
  }

  void _handleScroll() {
    final shouldShow =
        _scrollController.offset >= _currentHeroHeight - kToolbarHeight;

    if (shouldShow != _showStickyHeader) {
      setState(() => _showStickyHeader = shouldShow);
    }
  }

  Future<void> _refreshPosts() async {
    final future = _service.fetchPosts();

    setState(() {
      _visibleRecentCount = _initialRecentVisibleCount;

      _postsFuture = future;
      _selectedCategory = null;
    });

    await future;
  }

  void _openPost(WpPost post) {
    Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (_) => BlogDetailsPage(post: post)));
  }

  Future<void> _loadMoreRecentPosts(int totalCount) async {
    if (_visibleRecentCount >= totalCount) return;
    if (_isLoadingMore) return;

    setState(() => _isLoadingMore = true);

    await Future<void>.delayed(const Duration(milliseconds: 350));

    final next = _visibleRecentCount + _recentPageSize;

    setState(() {
      _visibleRecentCount = next > totalCount ? totalCount : next;
      _isLoadingMore = false;
    });
  }

  Future<void> _toggleAudio(WpPost post) async {
    if (post.audioUrl.isEmpty) {
      _showSnackBar('No audio available for this post.');

      return;
    }

    try {
      if (_isPlaying(post)) {
        await _audioPlayer.stop();

        setState(() {
          _playingPostId = null;

          _playerState = PlayerState.stopped;
        });

        _showSnackBar('Playback stopped');
      } else {
        await _audioPlayer.stop();

        setState(() => _playingPostId = post.id);

        await _audioPlayer.play(UrlSource(post.audioUrl));

        _showSnackBar('Playing audio...');
      }
    } catch (_) {
      _showSnackBar('Unable to play audio right now.');
    }
  }

  bool _isPlaying(WpPost post) =>
      _playingPostId == post.id && _playerState == PlayerState.playing;

  void _showSnackBar(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
      );
  }

  @override
  Widget build(BuildContext context) {
    return CustomBackground(
      child: SafeArea(
        child: FutureBuilder<List<WpPost>>(
          future: _postsFuture,

          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) {
              return const Center(child: CircularProgressIndicator());
            }

            if (snapshot.hasError) {
              return _buildErrorState();
            }

            final posts = snapshot.data ?? const <WpPost>[];

            if (posts.isEmpty) {
              return _buildEmptyState();
            }

            return _buildContent(posts);
          },
        ),
      ),
    );
  }

  Widget _buildContent(List<WpPost> posts) {
    _currentHeroHeight = _calculateHeroHeight(context);

    final featured = posts.first;

    final recentPosts = posts.skip(1).toList();
    final recentCategories = _extractCategories(recentPosts);
    final filteredRecentPosts = _selectedCategory == null
        ? recentPosts
        : recentPosts
              .where(
                (post) =>
                    post.category.trim().toLowerCase() ==
                    _selectedCategory!.trim().toLowerCase(),
              )
              .toList();

    final visibleRecent = filteredRecentPosts.take(_visibleRecentCount).toList();

    final hasMore = _visibleRecentCount < filteredRecentPosts.length;

    return RefreshIndicator(
      onRefresh: _refreshPosts,

      child: CustomScrollView(
        controller: _scrollController,

        physics: const AlwaysScrollableScrollPhysics(),

        slivers: [
          SliverAppBar(
            pinned: true,

            expandedHeight: _currentHeroHeight,

            backgroundColor: AppTheme.backgroundColor.withOpacity(0.95),

            automaticallyImplyLeading: false,

            leadingWidth: UiScale.s(64),

            leading: Padding(
              padding: EdgeInsets.only(left: UiScale.s(12)),
              child: Align(
                alignment: Alignment.centerLeft,
                child: AnimatedOpacity(
                  duration: const Duration(milliseconds: 200),
                  opacity: _showStickyHeader ? 1 : 0,
                  child: IgnorePointer(
                    ignoring: !_showStickyHeader,
                    child: _buildBackButton(),
                  ),
                ),
              ),
            ),

            elevation: 0,

            titleSpacing: UiScale.s(4),

            title: AnimatedOpacity(
              duration: const Duration(milliseconds: 200),

              opacity: _showStickyHeader ? 1 : 0,

              child: Row(
                children: [
                  Image.asset(
                    'assets/images/soberlogo.jpg',

                    height: UiScale.s(28),

                    fit: BoxFit.contain,
                  ),

                  SizedBox(width: UiScale.s(10)),

                  Text(
                    'Blog Recovery',

                    style: TextStyle(
                      color: Colors.white,

                      fontWeight: FontWeight.w700,

                      fontSize: UiScale.s(14),

                      letterSpacing: 0.5,
                    ),
                  ),
                ],
              ),
            ),

            flexibleSpace: FlexibleSpaceBar(
              background: Stack(
                children: [
                  Padding(
                    padding: EdgeInsets.fromLTRB(
                      UiScale.s(20),

                      0,

                      UiScale.s(20),

                      UiScale.s(28),
                    ),

                    child: Align(
                      alignment: Alignment.topCenter,

                      child: _buildHeroSection(),
                    ),
                  ),
                  Positioned(
                    top: 0,
                    left: UiScale.s(16),
                    child: AnimatedOpacity(
                      duration: const Duration(milliseconds: 200),
                      opacity: _showStickyHeader ? 0 : 1,
                      child: IgnorePointer(
                        ignoring: _showStickyHeader,
                        child: _buildBackButton(),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          if (recentCategories.isNotEmpty)
            SliverPersistentHeader(
              pinned: true,
              delegate: _StickyCategoryHeaderDelegate(
                height: _showStickyHeader ? UiScale.s(52) : 0,
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 180),
                  child: _showStickyHeader
                      ? Container(
                          key: const ValueKey('sticky-categories'),
                          color: AppTheme.backgroundColor.withOpacity(0.96),
                          padding: EdgeInsets.fromLTRB(
                            UiScale.s(20),
                            UiScale.s(8),
                            UiScale.s(20),
                            UiScale.s(10),
                          ),
                          child: _buildCategoryScroller(recentCategories),
                        )
                      : const SizedBox.shrink(key: ValueKey('sticky-empty')),
                ),
              ),
            ),

          SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: UiScale.s(20)),

              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,

                children: [
                  SizedBox(height: UiScale.s(16)),

                  _sectionLabel('FEATURED'),

                  SizedBox(height: UiScale.s(12)),

                  _buildFeaturedCard(featured),

                  SizedBox(height: UiScale.s(28)),

                  _sectionLabel('RECENT POSTS'),

                  SizedBox(height: UiScale.s(12)),
                ],
              ),
            ),
          ),

          if (visibleRecent.isEmpty)
            SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.only(
                  left: UiScale.s(20),

                  right: UiScale.s(20),

                  bottom: UiScale.s(24),
                ),

                child: Text(
                  'More posts coming soon.',

                  style: TextStyle(
                    color: Colors.white.withOpacity(0.72),

                    fontSize: UiScale.s(13),
                  ),
                ),
              ),
            ),

          SliverList(
            delegate: SliverChildBuilderDelegate((context, index) {
              final post = visibleRecent[index];

              return Padding(
                padding: EdgeInsets.fromLTRB(
                  UiScale.s(20),

                  0,

                  UiScale.s(20),

                  UiScale.s(14),
                ),

                child: _buildRecentCard(post),
              );
            }, childCount: visibleRecent.length),
          ),

          SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                UiScale.s(20),

                UiScale.s(6),

                UiScale.s(20),

                UiScale.s(90),
              ),

              child: hasMore
                  ? Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          OutlinedButton(
                            onPressed: _isLoadingMore
                                ? null
                                : () => _loadMoreRecentPosts(
                                    filteredRecentPosts.length,
                                  ),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: const Color(0xFFC9A84C),
                              side: const BorderSide(color: Color(0xFFC9A84C)),
                              padding: EdgeInsets.symmetric(
                                horizontal: UiScale.s(18),
                                vertical: UiScale.s(10),
                              ),
                            ),
                            child: _isLoadingMore
                                ? Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      SizedBox(
                                        width: UiScale.s(16),
                                        height: UiScale.s(16),
                                        child: CircularProgressIndicator(
                                          strokeWidth: UiScale.s(2),
                                          valueColor:
                                              const AlwaysStoppedAnimation<
                                                Color
                                              >(Color(0xFFC9A84C)),
                                        ),
                                      ),
                                      SizedBox(width: UiScale.s(10)),
                                      const Text('LOAD MORE'),
                                    ],
                                  )
                                : const Text('LOAD MORE'),
                          ),
                          SizedBox(height: UiScale.s(12)),
                        ],
                      ),
                    )
                  : const SizedBox.shrink(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionLabel(String label) {
    return Text(
      label.toUpperCase(),

      style: TextStyle(
        color: Colors.white,

        fontSize: UiScale.s(10),

        fontWeight: FontWeight.w800,

        letterSpacing: 1.1,
      ),
    );
  }

  Widget _buildBackButton() {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => Navigator.of(context).maybePop(),
        borderRadius: BorderRadius.circular(UiScale.s(14)),
        child: Container(
          width: UiScale.s(42),
          height: UiScale.s(42),
          decoration: BoxDecoration(
            color: Colors.black.withOpacity(0.28),
            borderRadius: BorderRadius.circular(UiScale.s(14)),
            border: Border.all(color: Colors.white.withOpacity(0.12)),
          ),
          child: Icon(
            Icons.arrow_back_ios_new_rounded,
            color: Colors.white,
            size: UiScale.s(18),
          ),
        ),
      ),
    );
  }

  Widget _buildExclusiveBadge() {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: UiScale.s(14),
        vertical: UiScale.s(6),
      ),
      decoration: BoxDecoration(
        color: const Color.fromRGBO(124, 107, 255, 0.12),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: const Color(0xFF4C1D95)),
      ),
      child: Text(
        'EXCLUSIVELY FROM SOBERSYNQ',
        style: TextStyle(
          color: const Color(0xFFB8A9FF),
          fontSize: UiScale.s(10),
          fontWeight: FontWeight.w700,
          letterSpacing: 0.8,
        ),
      ),
    );
  }

  List<String> _extractCategories(List<WpPost> posts) {
    final categories = <String>[];

    for (final post in posts) {
      final category = post.category.trim();
      if (category.isEmpty || categories.contains(category)) continue;
      categories.add(category);
    }

    return categories;
  }

  Widget _buildCategoryScroller(List<String> categories) {
    final displayCategories = ['All', ...categories];

    return SizedBox(
      height: UiScale.s(40),
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: displayCategories.length,
        separatorBuilder: (_, __) => SizedBox(width: UiScale.s(8)),
        itemBuilder: (context, index) {
          final category = displayCategories[index];
          final isAll = category == 'All';
          final isSelected = isAll
              ? _selectedCategory == null
              : _selectedCategory?.trim().toLowerCase() ==
                    category.trim().toLowerCase();
          final palette = isAll
              ? const _BadgePalette(
                  fill: Color(0x1FFFFFFF),
                  border: Color(0xFFC9A84C),
                  text: Color(0xFFFFDF73),
                )
              : _categoryPalettes[(index - 1) % _categoryPalettes.length];
          return Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: () => _handleCategoryPressed(isAll ? null : category),
              borderRadius: BorderRadius.circular(999),
              splashColor: palette.border.withOpacity(0.18),
              highlightColor: palette.border.withOpacity(0.10),
              child: Ink(
                padding: EdgeInsets.symmetric(
                  horizontal: UiScale.s(12),
                  vertical: UiScale.s(8),
                ),
                decoration: BoxDecoration(
                  color: Colors.transparent,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: isSelected
                        ? palette.border
                        : palette.border.withOpacity(0.55),
                  ),
                  boxShadow: isSelected
                      ? [
                          BoxShadow(
                            color: palette.border.withOpacity(0.18),
                            blurRadius: UiScale.s(10),
                            offset: Offset(0, UiScale.s(4)),
                          ),
                        ]
                      : null,
                ),
                child: Center(
                  child: Text(
                    category.toUpperCase(),
                    style: TextStyle(
                      color: isSelected
                          ? palette.text
                          : palette.text.withOpacity(0.82),
                      fontSize: UiScale.s(10),
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.6,
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  void _handleCategoryPressed(String? category) {
    setState(() {
      if (category == null) {
        _selectedCategory = null;
      } else if (_selectedCategory?.trim().toLowerCase() ==
          category.trim().toLowerCase()) {
        _selectedCategory = null;
      } else {
        _selectedCategory = category;
      }
      _visibleRecentCount = _initialRecentVisibleCount;
    });
  }

  _BadgePalette _paletteForCategory(String category) {
    final normalized = category.trim().toLowerCase();
    if (normalized.isEmpty) {
      return _categoryPalettes.last;
    }

    final index = normalized.codeUnits.fold<int>(
      0,
      (total, unit) => total + unit,
    );
    return _categoryPalettes[index % _categoryPalettes.length];
  }

  Widget _buildHeroSection() {
    return LayoutBuilder(
      builder: (context, constraints) {
        return SingleChildScrollView(
          physics: const ClampingScrollPhysics(),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              SizedBox(height: UiScale.s(50)),
              _buildExclusiveBadge(),
              SizedBox(height: UiScale.s(10)),
              SizedBox(
                width: double.infinity,
                child: Padding(
                  padding: EdgeInsets.symmetric(vertical: UiScale.s(4)),
                  child: _gradientTitle('The Synq'),
                ),
              ),
              SizedBox(height: UiScale.s(10)),
              Text(
                'Unfiltered writings on recovery, healing, trauma, identity, and what it actually means to come back to yourself.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white.withOpacity(0.9),
                  fontSize: UiScale.s(13),
                  height: 1.45,
                  fontWeight: FontWeight.w500,
                ),
              ),
              SizedBox(height: UiScale.s(8)),
              Text(
                'Words by Bleu Byron ? Founder',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: const Color(0xFFC9A84C),
                  fontSize: UiScale.s(12),
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.2,
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _gradientTitle(String text) {
    return ShaderMask(
      shaderCallback: (rect) => const LinearGradient(
        begin: Alignment.topLeft,

        end: Alignment.bottomRight,

        colors: [Color(0xFFB8A9FF), Color(0xFFC9A84C)],
      ).createShader(rect),

      child: Text(
        text,

        textAlign: TextAlign.center,

        style: TextStyle(
          color: Colors.white,

          fontSize: UiScale.s(44),

          fontWeight: FontWeight.w800,

          letterSpacing: -0.3,
        ),
      ),
    );
  }

  Widget _buildFeaturedCard(WpPost post) {
    return Container(
      width: double.infinity,

      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(UiScale.s(18)),

        border: Border.all(color: const Color(0xFF4C1D95).withOpacity(0.4)),

        gradient: const LinearGradient(
          begin: Alignment.topLeft,

          end: Alignment.bottomRight,

          colors: [Color(0xFF14162B), Color(0xFF0B0D1D)],
        ),

        boxShadow: [
          BoxShadow(
            color: const Color(0xFF4C1D95).withOpacity(0.18),

            blurRadius: UiScale.s(18),

            offset: Offset(0, UiScale.s(10)),
          ),
        ],
      ),

      child: Padding(
        padding: EdgeInsets.all(UiScale.s(18)),

        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,

          children: [
            Row(
              children: [
                _pill(
                  '${post.category.toUpperCase()} · 5 MINUTES',

                  textColor: const Color(0xFFC9A84C),

                  borderColor: const Color(0xFFC9A84C),
                ),

                const Spacer(),

                Icon(
                  Icons.auto_stories_outlined,

                  color: Colors.white.withOpacity(0.7),
                ),
              ],
            ),

            SizedBox(height: UiScale.s(12)),

            Text(
              post.title,

              style: TextStyle(
                color: Colors.white,

                fontSize: UiScale.s(20),

                fontWeight: FontWeight.w800,

                height: 1.25,
              ),
            ),

            SizedBox(height: UiScale.s(8)),

            Text(
              post.plainDisplayStatement,

              maxLines: 3,

              overflow: TextOverflow.ellipsis,

              style: TextStyle(
                color: Colors.white.withOpacity(0.82),

                fontSize: UiScale.s(13),

                height: 1.5,
              ),
            ),

            SizedBox(height: UiScale.s(14)),

            Row(
              children: [
                CircleAvatar(
                  radius: UiScale.s(16),

                  backgroundColor: const Color(0xFF2B1E4A),

                  child: Text(
                    post.author.isNotEmpty ? post.author[0].toUpperCase() : 'S',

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
                        post.author,

                        style: TextStyle(
                          color: Colors.white,

                          fontSize: UiScale.s(13),

                          fontWeight: FontWeight.w700,
                        ),
                      ),

                      Text(
                        'Bleu Byron — Founder',

                        style: TextStyle(
                          color: Colors.white.withOpacity(0.6),

                          fontSize: UiScale.s(11),
                        ),
                      ),
                    ],
                  ),
                ),

                _listenButton(post),

                SizedBox(width: UiScale.s(10)),

                _primaryButton(label: 'Open', onTap: () => _openPost(post)),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRecentCard(WpPost post) {
    return Container(
      padding: EdgeInsets.all(UiScale.s(14)),

      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(UiScale.s(14)),

        border: Border.all(color: Colors.white.withOpacity(0.08)),

        color: const Color(0xFF101227).withOpacity(0.72),
      ),

      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,

        children: [
          Row(
            children: [
              _pill(
                post.category.toUpperCase(),

                textColor: const Color(0xFFC9A84C),

                borderColor: const Color(0xFFC9A84C).withOpacity(0.7),
              ),

              SizedBox(width: UiScale.s(8)),

              _pill(
                '5 MINUTES',

                textColor: Colors.white.withOpacity(0.85),

                borderColor: Colors.white.withOpacity(0.25),
              ),
            ],
          ),

          SizedBox(height: UiScale.s(10)),

          Text(
            post.title,

            style: TextStyle(
              color: Colors.white,

              fontSize: UiScale.s(16),

              fontWeight: FontWeight.w700,

              height: 1.3,
            ),
          ),

          SizedBox(height: UiScale.s(6)),

          Text(
            post.plainDisplayStatement,

            maxLines: 3,

            overflow: TextOverflow.ellipsis,

            style: TextStyle(
              color: Colors.white.withOpacity(0.72),

              fontSize: UiScale.s(12),

              height: 1.45,
            ),
          ),

          SizedBox(height: UiScale.s(10)),

          Row(
            children: [
              Expanded(
                child: Row(
                  children: [
                    Icon(
                      Icons.person_outline,

                      size: UiScale.s(14),

                      color: Colors.white.withOpacity(0.7),
                    ),

                    SizedBox(width: UiScale.s(6)),

                    Expanded(
                      child: Text(
                        post.author,

                        style: TextStyle(
                          color: Colors.white.withOpacity(0.86),

                          fontSize: UiScale.s(12),

                          fontWeight: FontWeight.w600,
                        ),

                        maxLines: 1,

                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),

              _listenButton(post),

              SizedBox(width: UiScale.s(8)),

              _primaryButton(label: 'Open', onTap: () => _openPost(post)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _pill(
    String text, {

    required Color textColor,

    required Color borderColor,

    Color? backgroundColor,
  }) {
    final normalizedText = text.trim().toUpperCase();
    final isTimeBadge = normalizedText == '5 MINUTES';
    final categoryKey = text
        .split('Â·')
        .first
        .split('·')
        .first
        .trim();
    final palette = _paletteForCategory(categoryKey);
    final resolvedTextColor = isTimeBadge ? textColor : palette.text;
    final resolvedBorderColor = isTimeBadge ? borderColor : palette.border;
    final resolvedBackgroundColor = isTimeBadge
        ? (backgroundColor ?? borderColor.withOpacity(0.08))
        : (backgroundColor ?? palette.fill);

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: UiScale.s(10),

        vertical: UiScale.s(5),
      ),

      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(999),

        border: Border.all(color: resolvedBorderColor),

        color: resolvedBackgroundColor,
      ),

      child: Text(
        text,

        style: TextStyle(
          color: resolvedTextColor,

          fontSize: UiScale.s(10),

          fontWeight: FontWeight.w800,

          letterSpacing: 0.6,
        ),
      ),
    );
  }

  Widget _primaryButton({required String label, required VoidCallback onTap}) {
    return InkWell(
      onTap: onTap,

      borderRadius: BorderRadius.circular(999),

      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: UiScale.s(16),

          vertical: UiScale.s(10),
        ),

        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(999),

          gradient: const LinearGradient(
            colors: [Color(0xFFB8A9FF), Color(0xFFC9A84C)],

            begin: Alignment.centerLeft,

            end: Alignment.centerRight,
          ),

          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.2),

              blurRadius: UiScale.s(12),

              offset: Offset(0, UiScale.s(6)),
            ),
          ],
        ),

        child: Text(
          label,

          style: TextStyle(
            color: Colors.black,

            fontWeight: FontWeight.w800,

            fontSize: UiScale.s(11),

            letterSpacing: 0.2,
          ),
        ),
      ),
    );
  }

  Widget _listenButton(WpPost post) {
    final hasAudio = post.audioUrl.isNotEmpty;
    final isPlaying = _isPlaying(post);
    final foregroundColor = hasAudio
        ? const Color(0xFFC9A84C)
        : Colors.white.withOpacity(0.4);

    return TextButton.icon(
      onPressed: hasAudio ? () => _toggleAudio(post) : null,
      icon: Icon(
        isPlaying ? Icons.stop_circle_outlined : Icons.headphones,
        size: UiScale.s(14),
      ),
      label: Text(
        isPlaying ? 'STOP' : 'LISTEN',
        style: TextStyle(
          color: foregroundColor,
          fontSize: UiScale.s(10),
          fontWeight: FontWeight.w800,
          letterSpacing: 0.8,
        ),
      ),
      style: TextButton.styleFrom(
        foregroundColor: foregroundColor,
        backgroundColor: hasAudio
            ? const Color(0xFFC9A84C).withOpacity(0.14)
            : Colors.white.withOpacity(0.06),
        padding: EdgeInsets.symmetric(
          horizontal: UiScale.s(10),
          vertical: UiScale.s(8),
        ),
        minimumSize: Size.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(999),
          side: BorderSide(
            color: hasAudio
                ? const Color(0xFFC9A84C).withOpacity(0.35)
                : Colors.white.withOpacity(0.08),
          ),
        ),
      ),
    );
  }

  double _calculateHeroHeight(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width - UiScale.s(40);
    final titleHeight = _measureTextHeight(
      'The Synq',
      TextStyle(
        fontSize: UiScale.s(44),
        fontWeight: FontWeight.w800,
        letterSpacing: -0.3,
      ),
      width,
    );
    final bodyHeight = _measureTextHeight(
      'Unfiltered writings on recovery, healing, trauma, identity, and what it actually means to come back to yourself.',
      TextStyle(
        fontSize: UiScale.s(13),
        height: 1.45,
        fontWeight: FontWeight.w500,
      ),
      width,
    );
    final authorHeight = _measureTextHeight(
      'Words by Bleu Byron ? Founder',
      TextStyle(
        fontSize: UiScale.s(12),
        fontWeight: FontWeight.w700,
        letterSpacing: 0.2,
      ),
      width,
    );

    return UiScale.s(50) +
        UiScale.s(30) +
        UiScale.s(10) +
        UiScale.s(8) +
        titleHeight +
        UiScale.s(8) +
        UiScale.s(10) +
        bodyHeight +
        UiScale.s(8) +
        authorHeight +
        UiScale.s(28);
  }

  double _measureTextHeight(String text, TextStyle style, double maxWidth) {
    final painter = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: TextDirection.ltr,
      maxLines: null,
    )..layout(maxWidth: maxWidth);
    return painter.size.height;
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: EdgeInsets.all(UiScale.s(20)),

        child: Text(
          'No blog posts available.',

          style: TextStyle(
            color: Colors.white.withOpacity(0.8),

            fontSize: UiScale.s(14),
          ),
        ),
      ),
    );
  }

  Widget _buildErrorState() {
    return Center(
      child: Padding(
        padding: EdgeInsets.all(UiScale.s(20)),

        child: Text(
          'Unable to load blog posts right now.',

          style: TextStyle(
            color: Colors.white.withOpacity(0.8),

            fontSize: UiScale.s(14),
          ),
        ),
      ),
    );
  }
}

class _BadgePalette {
  const _BadgePalette({
    required this.fill,
    required this.border,
    required this.text,
  });

  final Color fill;
  final Color border;
  final Color text;
}

class _StickyCategoryHeaderDelegate extends SliverPersistentHeaderDelegate {
  const _StickyCategoryHeaderDelegate({
    required this.height,
    required this.child,
  });

  final double height;
  final Widget child;

  @override
  double get minExtent => height;

  @override
  double get maxExtent => height;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    return SizedBox.expand(child: child);
  }

  @override
  bool shouldRebuild(covariant _StickyCategoryHeaderDelegate oldDelegate) {
    return oldDelegate.height != height || oldDelegate.child != child;
  }
}
