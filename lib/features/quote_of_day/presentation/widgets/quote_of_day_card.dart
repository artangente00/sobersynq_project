import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/ui_scale.dart';
import '../controllers/quote_of_day_controller.dart';

class QuoteOfDayCard extends StatelessWidget {
  const QuoteOfDayCard({super.key, this.height = 250});

  /// Minimum height for the card; it can expand to fit the full quote.
  final double height;
  static const Color _cyan = Color(0xFF22D3EE);
  static const String _defaultBackgroundAsset = 'assets/images/background.jpeg';

  @override
  Widget build(BuildContext context) {
    final controller = Get.put(QuoteOfDayController(), permanent: true);
    final radius = UiScale.s(22);

    return ConstrainedBox(
      constraints: BoxConstraints(minHeight: UiScale.s(height)),
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(radius),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              const Color(0xFF0B1733).withOpacity(0.90),
              const Color(0xFF071023).withOpacity(0.90),
            ],
          ),
          border: Border.all(
            color: const Color(0xFF22D3EE).withOpacity(0.35),
            width: 1.1,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.35),
              blurRadius: UiScale.s(20),
              offset: Offset(0, UiScale.s(10)),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(radius),
          child: Obx(() {
            final quote = controller.quote.value;
            final isLoading = controller.isLoading.value;
            final overrideUrl = controller.dailyImageUrl.value;
            final background = _resolveBackgroundImage(
              overrideUrl.isNotEmpty ? overrideUrl : quote?.imageUrl,
            );

            return Stack(
              children: [
                Positioned.fill(
                  child: Image(
                    image: background,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) {
                      return Image.asset(
                        _defaultBackgroundAsset,
                        fit: BoxFit.cover,
                      );
                    },
                  ),
                ),
                Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.black.withOpacity(0.30),
                          const Color(0xFF071023).withOpacity(0.60),
                        ],
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: EdgeInsets.all(UiScale.s(18)),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Container(
                            width: UiScale.s(46),
                            height: UiScale.s(46),
                            decoration: BoxDecoration(
                              color: _cyan.withOpacity(0.12),
                              borderRadius: BorderRadius.circular(
                                UiScale.s(14),
                              ),
                              border: Border.all(
                                color: _cyan.withOpacity(0.25),
                              ),
                            ),
                            child: Icon(
                              Icons.format_quote_rounded,
                              color: _cyan.withOpacity(0.92),
                              size: UiScale.s(26),
                            ),
                          ),
                          SizedBox(width: UiScale.s(14)),
                          Expanded(
                            child: Text(
                              'Quote of the Day',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTheme.headingMedium.copyWith(
                                fontSize: UiScale.s(22),
                                fontWeight: FontWeight.w900,
                                height: 1.05,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: UiScale.s(12)),
                      if (isLoading && quote == null)
                        Padding(
                          padding: EdgeInsets.symmetric(
                            vertical: UiScale.s(20),
                          ),
                          child: Center(
                            child: SizedBox(
                              width: UiScale.s(24),
                              height: UiScale.s(24),
                              child: CircularProgressIndicator(
                                strokeWidth: UiScale.s(2.6),
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  _cyan.withOpacity(0.9),
                                ),
                              ),
                            ),
                          ),
                        )
                      else
                        _QuoteBody(
                          quote: quote?.text ?? 'Loading your daily quote...',
                          author: quote?.author,
                        ),
                      SizedBox(height: UiScale.s(10)),
                      Text(
                        'Refreshes daily',
                        style: AppTheme.bodyMedium.copyWith(
                          fontSize: UiScale.s(12),
                          color: Colors.white.withOpacity(0.65),
                        ),
                      ),
                      SizedBox(height: UiScale.s(10)),
                      SizedBox(
                        width: double.infinity,
                        child: _ShareButton(
                          enabled: quote != null && !isLoading,
                          onTap: controller.shareQuote,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            );
          }),
        ),
      ),
    );
  }

  ImageProvider _resolveBackgroundImage(String? imageUrl) {
    final url = (imageUrl ?? '').trim();
    if (url.isEmpty || url.toLowerCase() == 'null') {
      return const AssetImage(_defaultBackgroundAsset);
    }
    if (url.startsWith('http://') || url.startsWith('https://')) {
      return NetworkImage(url);
    }
    return AssetImage(url);
  }
}

class _QuoteBody extends StatelessWidget {
  const _QuoteBody({required this.quote, required this.author});

  final String quote;
  final String? author;

  @override
  Widget build(BuildContext context) {
    final a = (author ?? '').trim();
    final attribution = a.isEmpty ? 'Anonymous' : a;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          '“${quote.trim()}”',
          softWrap: true,
          style: AppTheme.bodyMedium.copyWith(
            fontSize: UiScale.s(16),
            height: 1.55,
            color: Colors.white.withOpacity(0.92),
            fontWeight: FontWeight.w500,
          ),
        ),
        SizedBox(height: UiScale.s(8)),
        Text(
          '— $attribution',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppTheme.bodyMedium.copyWith(
            fontSize: UiScale.s(13),
            fontStyle: FontStyle.italic,
            color: Colors.white.withOpacity(0.70),
          ),
        ),
      ],
    );
  }
}

class _ShareButton extends StatelessWidget {
  const _ShareButton({required this.enabled, required this.onTap});

  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: enabled ? onTap : null,
      borderRadius: BorderRadius.circular(UiScale.s(16)),
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: UiScale.s(14),
          vertical: UiScale.s(12),
        ),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(UiScale.s(16)),
          gradient: LinearGradient(
            colors: [
              AppTheme.accentPurple.withOpacity(enabled ? 0.92 : 0.35),
              QuoteOfDayCard._cyan.withOpacity(enabled ? 0.92 : 0.35),
            ],
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.share_rounded,
              size: UiScale.s(18),
              color: Colors.white.withOpacity(enabled ? 0.98 : 0.55),
            ),
            SizedBox(width: UiScale.s(8)),
            Text(
              'Share',
              style: TextStyle(
                color: Colors.white.withOpacity(enabled ? 0.98 : 0.55),
                fontSize: UiScale.s(13),
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
