import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/ui_scale.dart';
import '../../../../core/widgets/custom_background.dart';
import '../../data/angel_number_state.dart';
import 'angel_number_result_page.dart';

class AngelNumberPage extends StatefulWidget {
  const AngelNumberPage({super.key});

  @override
  State<AngelNumberPage> createState() => _AngelNumberPageState();
}

class _AngelNumberPageState extends State<AngelNumberPage>
    with SingleTickerProviderStateMixin {
  final TextEditingController _controller = TextEditingController();
  late final AnimationController _floatController;
  final List<int> _popularNumbers = [
    111,
    222,
    333,
    444,
    555,
    777,
    888,
    1111,
    1212,
    1234,
  ];

  @override
  void initState() {
    super.initState();
    _floatController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    _floatController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      body: CustomBackground(
        child: SafeArea(
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(
              UiScale.s(20),
              UiScale.s(18),
              UiScale.s(20),
              UiScale.s(28),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildHeader(),
                SizedBox(height: UiScale.s(30)),
                Center(child: _floatingCrystal()),
                SizedBox(height: UiScale.s(18)),
                _heroLines(),
                SizedBox(height: UiScale.s(16)),
                _searchRow(),
                SizedBox(height: UiScale.s(22)),
                _popularSection(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          children: [
            Container(
              padding: EdgeInsets.all(UiScale.s(10)),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withOpacity(0.08),
              ),
              child: Icon(
                Icons.star,
                color: const Color(0xFFC9A84C),
                size: UiScale.s(20),
              ),
            ),
            SizedBox(width: UiScale.s(10)),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'SoberSynq (SINQ)',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    fontSize: UiScale.s(12),
                  ),
                ),
                Text(
                  'ANGEL NUMBER DECODER',
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.7),
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.8,
                    fontSize: UiScale.s(10),
                  ),
                ),
              ],
            ),
          ],
        ),
        Row(
          children: [
            IconButton(
              onPressed: _showRecentSheet,
              icon: const Icon(Icons.schedule, color: Colors.white),
              tooltip: 'Recent searches',
            ),
            IconButton(
              onPressed: _showFavoritesSheet,
              icon: const Icon(Icons.favorite_border, color: Color(0xFFC9A84C)),
              tooltip: 'Favorites',
            ),
          ],
        ),
      ],
    );
  }

  Widget _floatingCrystal() {
    return AnimatedBuilder(
      animation: _floatController,
      builder: (context, child) {
        final offset = sin(_floatController.value * 2 * pi) * UiScale.s(6);
        return Transform.translate(offset: Offset(0, offset), child: child);
      },
      child: Container(
        padding: EdgeInsets.all(UiScale.s(18)),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: const LinearGradient(
            colors: [Color(0xFFB8A9FF), Color(0xFFC9A84C)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.25),
              blurRadius: UiScale.s(14),
              offset: Offset(0, UiScale.s(6)),
            ),
          ],
        ),
        child: Icon(
          Icons.bubble_chart,
          color: Colors.black,
          size: UiScale.s(36),
        ),
      ),
    );
  }

  Widget _heroLines() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Center(
          child: Text(
            'What is the Universe',
            style: TextStyle(
              color: Colors.white,
              fontSize: UiScale.s(20),
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        SizedBox(height: UiScale.s(4)),
        Center(
          child: Text(
            'Trying to tell you?',
            style: TextStyle(
              color: Colors.white,
              fontSize: UiScale.s(18),
              fontStyle: FontStyle.italic,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        SizedBox(height: UiScale.s(10)),
        Center(
          child: Text(
            'Enter any angel number to receive its sacred message for your recovery journey.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.white.withOpacity(0.75),
              fontSize: UiScale.s(10),
              height: 1.4,
            ),
          ),
        ),
      ],
    );
  }

  Widget _searchRow() {
    return Row(
      children: [
        Expanded(
          child: TextField(
            controller: _controller,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            style: const TextStyle(color: Colors.white),
            onSubmitted: (_) => _onSearch(),
            decoration: InputDecoration(
              filled: true,
              fillColor: Colors.white.withOpacity(0.05),
              hintText: 'Enter angel number',
              hintStyle: TextStyle(color: Colors.white.withOpacity(0.6)),
              contentPadding: EdgeInsets.symmetric(
                horizontal: UiScale.s(14),
                vertical: UiScale.s(12),
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(UiScale.s(12)),
                borderSide: BorderSide(color: Colors.white.withOpacity(0.15)),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(UiScale.s(12)),
                borderSide: BorderSide(color: Colors.white.withOpacity(0.15)),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(UiScale.s(12)),
                borderSide: const BorderSide(color: Color(0xFFC9A84C)),
              ),
            ),
          ),
        ),
        SizedBox(width: UiScale.s(10)),
        Material(
          color: Colors.transparent,
          elevation: 6,
          borderRadius: BorderRadius.circular(UiScale.s(12)),
          child: InkWell(
            onTap: _onSearch,
            borderRadius: BorderRadius.circular(UiScale.s(12)),
            child: Ink(
              width: UiScale.s(48),
              height: UiScale.s(48),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(UiScale.s(12)),
                gradient: const LinearGradient(
                  colors: [Color(0xFFB8A9FF), Color(0xFFC9A84C)],
                ),
              ),
              child: const Icon(Icons.search, color: Colors.black),
            ),
          ),
        ),
      ],
    );
  }

  Widget _popularSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'POPULAR NUMBERS',
          style: TextStyle(
            color: Colors.white.withOpacity(0.6),
            fontSize: UiScale.s(10),
            letterSpacing: 1,
            fontWeight: FontWeight.w800,
          ),
        ),
        SizedBox(height: UiScale.s(8)),
        Wrap(
          spacing: UiScale.s(8),
          runSpacing: UiScale.s(8),
          children: _popularNumbers
              .map(
                (n) => GestureDetector(
                  onTap: () => _onSearch(n),
                  child: Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: UiScale.s(12),
                      vertical: UiScale.s(8),
                    ),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: Colors.white.withOpacity(0.18)),
                      color: Colors.white.withOpacity(0.06),
                    ),
                    child: Text(
                      n.toString(),
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: UiScale.s(12),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              )
              .toList(),
        ),
      ],
    );
  }

  void _onSearch([int? preset]) {
    final value = preset ?? int.tryParse(_controller.text);
    if (value == null) {
      _showSnack('Please enter a number first.');
      return;
    }

    AngelNumberState.addRecent(value);
    Navigator.of(context)
        .push(
          MaterialPageRoute(
            builder: (_) => AngelNumberResultPage(number: value),
          ),
        )
        .then((_) => setState(() {}));
  }

  void _showRecentSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.backgroundColor.withOpacity(0.96),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(UiScale.s(16)),
        ),
      ),
      builder: (_) {
        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.45,
          minChildSize: 0.3,
          maxChildSize: 0.9,
          builder: (context, scrollController) {
            return StatefulBuilder(
              builder: (context, setModalState) {
                final recents = AngelNumberState.recent;
                if (recents.isEmpty) {
                  return _emptySheet('No recent searches yet.');
                }
                return _listSheet(
                  'Recently searched',
                  recents,
                  Icons.schedule,
                  (value) {
                    setModalState(() {
                      AngelNumberState.removeRecent(value);
                    });
                    setState(() {});
                  },
                  scrollController,
                );
              },
            );
          },
        );
      },
    );
  }

  void _showFavoritesSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.backgroundColor.withOpacity(0.96),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(UiScale.s(16)),
        ),
      ),
      builder: (_) {
        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.45,
          minChildSize: 0.3,
          maxChildSize: 0.9,
          builder: (context, scrollController) {
            return StatefulBuilder(
              builder: (context, setModalState) {
                final favs = AngelNumberState.favorites.toList();
                if (favs.isEmpty) {
                  return _emptySheet('No favorites yet.');
                }
                return _listSheet('Favorites', favs, Icons.favorite, (value) {
                  setModalState(() {
                    AngelNumberState.removeFavorite(value);
                  });
                  setState(() {});
                }, scrollController);
              },
            );
          },
        );
      },
    );
  }

  Widget _emptySheet(String message) {
    return Padding(
      padding: EdgeInsets.all(UiScale.s(20)),
      child: Center(
        child: Text(
          message,
          style: TextStyle(
            color: Colors.white.withOpacity(0.7),
            fontSize: UiScale.s(13),
          ),
        ),
      ),
    );
  }

  Widget _listSheet(
    String title,
    List<int> items,
    IconData icon,
    void Function(int value) onDelete,
    ScrollController scrollController,
  ) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(
            UiScale.s(20),
            UiScale.s(14),
            UiScale.s(20),
            UiScale.s(8),
          ),
          child: Text(
            title,
            style: TextStyle(
              color: Colors.white,
              fontSize: UiScale.s(14),
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        Flexible(
          child: SingleChildScrollView(
            controller: scrollController,
            padding: EdgeInsets.fromLTRB(
              UiScale.s(20),
              UiScale.s(6),
              UiScale.s(20),
              UiScale.s(24),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: items
                  .map(
                    (n) => Padding(
                      padding: EdgeInsets.symmetric(vertical: UiScale.s(6)),
                      child: Row(
                        children: [
                          Container(
                            padding: EdgeInsets.all(UiScale.s(10)),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: Colors.white.withOpacity(0.08),
                            ),
                            child: Icon(
                              icon,
                              color: const Color(0xFFC9A84C),
                              size: UiScale.s(18),
                            ),
                          ),
                          SizedBox(width: UiScale.s(12)),
                          Expanded(
                            child: Text(
                              n.toString(),
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: UiScale.s(14),
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          IconButton(
                            icon: const Icon(
                              Icons.delete_outline,
                              color: Colors.white70,
                            ),
                            onPressed: () => onDelete(n),
                          ),
                          IconButton(
                            icon: const Icon(
                              Icons.chevron_right,
                              color: Colors.white54,
                            ),
                            onPressed: () {
                              Navigator.of(context).pop();
                              _onSearch(n);
                            },
                          ),
                        ],
                      ),
                    ),
                  )
                  .toList(),
            ),
          ),
        ),
      ],
    );
  }

  void _showSnack(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
      );
  }
}
