import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/work_exchange_provider.dart';
import '../models/work_exchange_model.dart';
import '../widgets/job_card_widget.dart';
import '../widgets/filter_bottom_sheet.dart';
import 'job_detail_page.dart';
import 'create_job_post_page.dart';

/// Main feed page for browsing work/service exchange posts
/// Displays filtered list with sorting and search capabilities
class JobFeedPage extends StatefulWidget {
  const JobFeedPage({Key? key}) : super(key: key);

  @override
  State<JobFeedPage> createState() => _JobFeedPageState();
}

class _JobFeedPageState extends State<JobFeedPage> {
  @override
  void initState() {
    super.initState();
    // Initialize provider on first load
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<WorkExchangeProvider>().initialize();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF1E1E2E), // Dark background
      appBar: _buildAppBar(context),
      body: Consumer<WorkExchangeProvider>(
        builder: (context, provider, child) {
          if (provider.isLoading && provider.filteredPosts.isEmpty) {
            return _buildLoadingState();
          }

          if (provider.errorMessage != null) {
            return _buildErrorState(provider.errorMessage!, provider);
          }

          if (provider.filteredPosts.isEmpty) {
            return _buildEmptyState(provider);
          }

          return _buildPostsList(provider);
        },
      ),
      floatingActionButton: _buildFAB(context),
    );
  }

  /// Build app bar with title and filter button
  PreferredSizeWidget _buildAppBar(BuildContext context) {
    return AppBar(
      backgroundColor: const Color(0xFF2D2D44),
      elevation: 0,
      title: const Text(
        'Sober Work & Service Exchange',
        style: TextStyle(
          color: Colors.white,
          fontSize: 18,
          fontWeight: FontWeight.w600,
        ),
      ),
      actions: [
        // Filter button with badge
        Consumer<WorkExchangeProvider>(
          builder: (context, provider, child) {
            return Stack(
              children: [
                IconButton(
                  icon: const Icon(Icons.filter_list, color: Colors.white),
                  onPressed: () => _showFilterSheet(context),
                ),
                if (provider.hasActiveFilters)
                  Positioned(
                    right: 8,
                    top: 8,
                    child: Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: const Color(0xFF4CAF50),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: const Color(0xFF2D2D44),
                          width: 1,
                        ),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
        // Sort button
        IconButton(
          icon: const Icon(Icons.sort, color: Colors.white),
          onPressed: () => _showSortSheet(context),
        ),
        const SizedBox(width: 8),
      ],
    );
  }

  /// Build loading state
  Widget _buildLoadingState() {
    return const Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CircularProgressIndicator(
            valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF4CAF50)),
          ),
          SizedBox(height: 16),
          Text(
            'Loading opportunities...',
            style: TextStyle(color: Colors.white70, fontSize: 14),
          ),
        ],
      ),
    );
  }

  /// Build error state
  Widget _buildErrorState(String error, WorkExchangeProvider provider) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.error_outline,
              color: Colors.redAccent,
              size: 64,
            ),
            const SizedBox(height: 16),
            Text(
              'Oops! Something went wrong',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              error,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white70,
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: () => provider.loadPosts(),
              icon: const Icon(Icons.refresh),
              label: const Text('Try Again'),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF4CAF50),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 12,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Build empty state
  Widget _buildEmptyState(WorkExchangeProvider provider) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              provider.hasActiveFilters
                  ? Icons.search_off
                  : Icons.work_outline,
              color: Colors.white30,
              size: 80,
            ),
            const SizedBox(height: 24),
            Text(
              provider.hasActiveFilters
                  ? 'No posts match your filters'
                  : 'No opportunities yet',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              provider.hasActiveFilters
                  ? 'Try adjusting your filters or search radius'
                  : 'Be the first to post an opportunity',
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white70,
                fontSize: 14,
              ),
            ),
            if (provider.hasActiveFilters) ...[
              const SizedBox(height: 24),
              OutlinedButton.icon(
                onPressed: () => provider.clearFilters(),
                icon: const Icon(Icons.clear_all),
                label: const Text('Clear Filters'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFF4CAF50),
                  side: const BorderSide(color: Color(0xFF4CAF50)),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 12,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  /// Build posts list with refresh indicator
  Widget _buildPostsList(WorkExchangeProvider provider) {
    return RefreshIndicator(
      onRefresh: provider.refreshPosts,
      color: const Color(0xFF4CAF50),
      backgroundColor: const Color(0xFF2D2D44),
      child: Column(
        children: [
          // Filter summary bar
          if (provider.hasActiveFilters) _buildFilterSummary(provider),
          
          // Posts list
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: provider.filteredPosts.length,
              itemBuilder: (context, index) {
                final post = provider.filteredPosts[index];
                final distance = provider.getDistanceToPost(post);
                
                return JobCardWidget(
                  post: post,
                  distance: distance,
                  onTap: () => _navigateToDetail(post),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  /// Build filter summary bar
  Widget _buildFilterSummary(WorkExchangeProvider provider) {
    final filters = <String>[];
    
    if (provider.selectedPostType != null) {
      filters.add(provider.selectedPostType!.displayName);
    }
    if (provider.selectedJobType != null) {
      filters.add(provider.selectedJobType!.displayName);
    }
    if (provider.selectedCategory != null) {
      filters.add(provider.selectedCategory!.displayName);
    }
    if (provider.selectedPayType != null) {
      filters.add(provider.selectedPayType!.displayName);
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      color: const Color(0xFF2D2D44),
      child: Row(
        children: [
          const Icon(
            Icons.filter_alt,
            color: Color(0xFF4CAF50),
            size: 16,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              filters.join(' • '),
              style: const TextStyle(
                color: Colors.white,
                fontSize: 12,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          TextButton.icon(
            onPressed: () => provider.clearFilters(),
            icon: const Icon(Icons.clear, size: 14),
            label: const Text('Clear'),
            style: TextButton.styleFrom(
              foregroundColor: const Color(0xFF4CAF50),
              padding: const EdgeInsets.symmetric(horizontal: 8),
            ),
          ),
        ],
      ),
    );
  }

  /// Show filter bottom sheet
  void _showFilterSheet(BuildContext context) {
    final provider = context.read<WorkExchangeProvider>();

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) => ChangeNotifierProvider.value(
        value: provider,
        child: const FilterBottomSheet(),
      ),
    );
  }

  /// Show sort bottom sheet
  void _showSortSheet(BuildContext context) {
    final provider = context.read<WorkExchangeProvider>();
    
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF2D2D44),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 12),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.white30,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 20),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 20),
              child: Text(
                'Sort By',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(height: 16),
            ...SortBy.values.map((sortBy) {
              final isSelected = provider.sortBy == sortBy;
              return ListTile(
                leading: Icon(
                  isSelected ? Icons.radio_button_checked : Icons.radio_button_unchecked,
                  color: isSelected ? const Color(0xFF4CAF50) : Colors.white54,
                ),
                title: Text(
                  sortBy.displayName,
                  style: TextStyle(
                    color: isSelected ? Colors.white : Colors.white70,
                    fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                  ),
                ),
                onTap: () {
                  provider.setSortBy(sortBy);
                  Navigator.pop(context);
                },
              );
            }).toList(),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  /// Navigate to job detail page
  void _navigateToDetail(WorkExchangePost post) {
    // Increment view count
    final provider = context.read<WorkExchangeProvider>();
    provider.incrementViewCount(post.id);

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ChangeNotifierProvider.value(
          value: provider,
          child: JobDetailPage(postId: post.id),
        ),
      ),
    );
  }

  /// Build floating action button
  Widget _buildFAB(BuildContext context) {
    return FloatingActionButton.extended(
      onPressed: () => _navigateToCreatePost(),
      backgroundColor: const Color(0xFF4CAF50),
      icon: const Icon(Icons.add, color: Colors.white),
      label: const Text(
        'Post',
        style: TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  /// Navigate to create post page
  void _navigateToCreatePost() {
    final provider = context.read<WorkExchangeProvider>();

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ChangeNotifierProvider.value(
          value: provider,
          child: const CreateJobPostPage(),
        ),
      ),
    );
  }
}
