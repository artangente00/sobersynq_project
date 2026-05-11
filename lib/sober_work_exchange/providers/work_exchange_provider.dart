import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import '../models/work_exchange_model.dart';
import '../services/job_post_service.dart';
import '../services/geo_filter_service.dart';

/// Provider for managing work exchange state and filtering
/// Uses ChangeNotifier pattern consistent with Flutter best practices
class WorkExchangeProvider extends ChangeNotifier {
  final JobPostService _jobPostService = JobPostService();
  final GeoFilterService _geoFilterService = GeoFilterService();

  // State variables
  List<WorkExchangePost> _allPosts = [];
  List<WorkExchangePost> _filteredPosts = [];
  bool _isLoading = false;
  String? _errorMessage;
  Position? _userLocation;
  
  // Filter state
  double _radiusMiles = 25.0;
  PostType? _selectedPostType;
  JobType? _selectedJobType;
  JobCategory? _selectedCategory;
  PayType? _selectedPayType;
  SortBy _sortBy = SortBy.newest;
  
  // Getters
  List<WorkExchangePost> get filteredPosts => _filteredPosts;
  List<WorkExchangePost> get allPosts => _allPosts;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  Position? get userLocation => _userLocation;
  double get radiusMiles => _radiusMiles;
  PostType? get selectedPostType => _selectedPostType;
  JobType? get selectedJobType => _selectedJobType;
  JobCategory? get selectedCategory => _selectedCategory;
  PayType? get selectedPayType => _selectedPayType;
  SortBy get sortBy => _sortBy;
  
  bool get hasActiveFilters =>
      _selectedPostType != null ||
      _selectedJobType != null ||
      _selectedCategory != null ||
      _selectedPayType != null;

  /// Initialize and load posts
  Future<void> initialize() async {
    await loadPosts();
    await _getUserLocation();
  }

  /// Load all active posts from Firestore
  Future<void> loadPosts() async {
    _setLoading(true);
    _errorMessage = null;
    
    try {
      _allPosts = await _jobPostService.getAllActivePosts(limit: 100);
      _applyFilters();
    } catch (e) {
      _errorMessage = 'Failed to load posts: ${e.toString()}';
      _filteredPosts = [];
    } finally {
      _setLoading(false);
    }
  }

  /// Refresh posts (pull-to-refresh)
  Future<void> refreshPosts() async {
    return await loadPosts();
  }

  /// Get user's current location
  Future<void> _getUserLocation() async {
    try {
      _userLocation = await _geoFilterService.getCurrentLocation();
      _applyFilters(); // Re-apply filters with new location
    } catch (e) {
      print('Failed to get user location: $e');
      // Continue without location - won't filter by distance
    }
  }

  /// Update search radius
  void setRadiusMiles(double radius) {
    _radiusMiles = radius;
    _applyFilters();
    notifyListeners();
  }

  /// Set post type filter
  void setPostTypeFilter(PostType? postType) {
    _selectedPostType = postType;
    _applyFilters();
    notifyListeners();
  }

  /// Set job type filter
  void setJobTypeFilter(JobType? jobType) {
    _selectedJobType = jobType;
    _applyFilters();
    notifyListeners();
  }

  /// Set category filter
  void setCategoryFilter(JobCategory? category) {
    _selectedCategory = category;
    _applyFilters();
    notifyListeners();
  }

  /// Set pay type filter
  void setPayTypeFilter(PayType? payType) {
    _selectedPayType = payType;
    _applyFilters();
    notifyListeners();
  }

  /// Set sort order
  void setSortBy(SortBy sortBy) {
    _sortBy = sortBy;
    _applyFilters();
    notifyListeners();
  }

  /// Clear all filters
  void clearFilters() {
    _selectedPostType = null;
    _selectedJobType = null;
    _selectedCategory = null;
    _selectedPayType = null;
    _radiusMiles = 25.0;
    _applyFilters();
    notifyListeners();
  }

  /// Apply all active filters to posts
  void _applyFilters() {
    var filtered = List<WorkExchangePost>.from(_allPosts);

    // Filter by post type
    if (_selectedPostType != null) {
      filtered = filtered
          .where((post) => post.postType == _selectedPostType)
          .toList();
    }

    // Filter by job type
    if (_selectedJobType != null) {
      filtered =
          filtered.where((post) => post.jobType == _selectedJobType).toList();
    }

    // Filter by category
    if (_selectedCategory != null) {
      filtered = filtered
          .where((post) => post.category == _selectedCategory)
          .toList();
    }

    // Filter by pay type
    if (_selectedPayType != null) {
      filtered =
          filtered.where((post) => post.payType == _selectedPayType).toList();
    }

    // Filter by distance (if user location available)
    if (_userLocation != null) {
      filtered = _geoFilterService.filterPostsByDistance(
        posts: filtered,
        userLat: _userLocation!.latitude,
        userLon: _userLocation!.longitude,
        radiusMiles: _radiusMiles,
      );
    }

    // Apply sorting
    filtered = _applySorting(filtered);

    _filteredPosts = filtered;
  }

  /// Apply sorting to posts
  List<WorkExchangePost> _applySorting(List<WorkExchangePost> posts) {
    switch (_sortBy) {
      case SortBy.newest:
        posts.sort((a, b) => b.createdAt.compareTo(a.createdAt));
        break;
      case SortBy.oldest:
        posts.sort((a, b) => a.createdAt.compareTo(b.createdAt));
        break;
      case SortBy.closest:
        if (_userLocation != null) {
          posts = _geoFilterService.sortPostsByDistance(
            posts: posts,
            userLat: _userLocation!.latitude,
            userLon: _userLocation!.longitude,
          );
        }
        break;
      case SortBy.soonest:
        posts.sort((a, b) => a.startDate.compareTo(b.startDate));
        break;
      case SortBy.highestPay:
        posts.sort((a, b) {
          final aPay = a.payAmount ?? 0;
          final bPay = b.payAmount ?? 0;
          return bPay.compareTo(aPay);
        });
        break;
    }
    return posts;
  }

  /// Get distance to a specific post
  String? getDistanceToPost(WorkExchangePost post) {
    if (_userLocation == null) return null;
    
    final distance = _geoFilterService.getDistanceToPost(
      post: post,
      userLat: _userLocation!.latitude,
      userLon: _userLocation!.longitude,
    );
    
    return _geoFilterService.formatDistance(distance);
  }

  /// Create a new post
  Future<String?> createPost(WorkExchangePost post) async {
    try {
      final postId = await _jobPostService.createPost(post);
      await loadPosts(); // Refresh list
      return postId;
    } catch (e) {
      _errorMessage = 'Failed to create post: ${e.toString()}';
      notifyListeners();
      return null;
    }
  }

  /// Update an existing post
  Future<bool> updatePost(WorkExchangePost post) async {
    try {
      await _jobPostService.updatePost(post);
      await loadPosts(); // Refresh list
      return true;
    } catch (e) {
      _errorMessage = 'Failed to update post: ${e.toString()}';
      notifyListeners();
      return false;
    }
  }

  /// Delete a post
  Future<bool> deletePost(String postId) async {
    try {
      await _jobPostService.deletePost(postId);
      await loadPosts(); // Refresh list
      return true;
    } catch (e) {
      _errorMessage = 'Failed to delete post: ${e.toString()}';
      notifyListeners();
      return false;
    }
  }

  /// Express interest in a post
  Future<bool> expressInterest(String postId, String userId) async {
    try {
      await _jobPostService.expressInterest(postId, userId);
      await loadPosts(); // Refresh to show updated interest
      return true;
    } catch (e) {
      _errorMessage = 'Failed to express interest: ${e.toString()}';
      notifyListeners();
      return false;
    }
  }

  /// Remove interest from a post
  Future<bool> removeInterest(String postId, String userId) async {
    try {
      await _jobPostService.removeInterest(postId, userId);
      await loadPosts(); // Refresh to show updated interest
      return true;
    } catch (e) {
      _errorMessage = 'Failed to remove interest: ${e.toString()}';
      notifyListeners();
      return false;
    }
  }

  /// Increment view count for a post
  Future<void> incrementViewCount(String postId) async {
    await _jobPostService.incrementViewCount(postId);
  }

  /// Set loading state
  void _setLoading(bool loading) {
    _isLoading = loading;
    notifyListeners();
  }

  /// Clear error message
  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  /// Check location permissions
  Future<bool> hasLocationPermission() async {
    return await _geoFilterService.hasLocationPermission();
  }

  /// Request location permissions
  Future<bool> requestLocationPermission() async {
    final granted = await _geoFilterService.requestLocationPermission();
    if (granted) {
      await _getUserLocation();
    }
    return granted;
  }
}

/// Sorting options for job posts
enum SortBy {
  newest,
  oldest,
  closest,
  soonest,
  highestPay;

  String get displayName {
    switch (this) {
      case SortBy.newest:
        return 'Newest First';
      case SortBy.oldest:
        return 'Oldest First';
      case SortBy.closest:
        return 'Closest First';
      case SortBy.soonest:
        return 'Soonest Start Date';
      case SortBy.highestPay:
        return 'Highest Pay';
    }
  }
}
