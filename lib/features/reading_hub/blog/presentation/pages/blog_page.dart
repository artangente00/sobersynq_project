import 'package:flutter/material.dart';

import '../../../../../core/theme/app_theme.dart';
import '../widgets/blog_feed_component.dart';

class BlogPage extends StatefulWidget {
  const BlogPage({super.key});

  @override
  State<BlogPage> createState() => _BlogPageState();
}

class _BlogPageState extends State<BlogPage> {
  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      body: BlogFeedComponent(),
    );
  }
}
