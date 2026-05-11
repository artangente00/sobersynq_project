import 'package:flutter/material.dart';

import '../../../../../core/theme/app_theme.dart';
import '../widgets/blog_feed_component.dart';

class RecoveryBlogPage extends StatelessWidget {
  const RecoveryBlogPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      body: BlogFeedComponent(),
    );
  }
}
