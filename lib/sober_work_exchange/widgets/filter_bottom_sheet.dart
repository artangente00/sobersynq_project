import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/work_exchange_provider.dart';
import '../models/work_exchange_model.dart';

/// Bottom sheet for filtering job posts
/// Provides comprehensive filtering options for users
class FilterBottomSheet extends StatefulWidget {
  const FilterBottomSheet({Key? key}) : super(key: key);

  @override
  State<FilterBottomSheet> createState() => _FilterBottomSheetState();
}

class _FilterBottomSheetState extends State<FilterBottomSheet> {
  late PostType? _selectedPostType;
  late JobType? _selectedJobType;
  late JobCategory? _selectedCategory;
  late PayType? _selectedPayType;
  late double _radiusMiles;

  @override
  void initState() {
    super.initState();
    final provider = context.read<WorkExchangeProvider>();
    _selectedPostType = provider.selectedPostType;
    _selectedJobType = provider.selectedJobType;
    _selectedCategory = provider.selectedCategory;
    _selectedPayType = provider.selectedPayType;
    _radiusMiles = provider.radiusMiles;
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Color(0xFF2D2D44),
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Handle bar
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
              
              // Header
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Row(
                  children: [
                    const Text(
                      'Filter Posts',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const Spacer(),
                    TextButton(
                      onPressed: _clearFilters,
                      child: const Text(
                        'Clear All',
                        style: TextStyle(color: Color(0xFF4CAF50)),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              
              // Search radius slider
              _buildRadiusSlider(),
              const Divider(color: Colors.white12, height: 32),
              
              // Post type filter
              _buildPostTypeFilter(),
              const Divider(color: Colors.white12, height: 32),
              
              // Job type filter
              _buildJobTypeFilter(),
              const Divider(color: Colors.white12, height: 32),
              
              // Category filter
              _buildCategoryFilter(),
              const Divider(color: Colors.white12, height: 32),
              
              // Pay type filter
              _buildPayTypeFilter(),
              const SizedBox(height: 20),
              
              // Apply button
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _applyFilters,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF4CAF50),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text(
                      'Apply Filters',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  /// Build radius slider
  Widget _buildRadiusSlider() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Search Radius',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                '${_radiusMiles.round()} miles',
                style: const TextStyle(
                  color: Color(0xFF4CAF50),
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          SliderTheme(
            data: SliderThemeData(
              activeTrackColor: const Color(0xFF4CAF50),
              inactiveTrackColor: Colors.white12,
              thumbColor: const Color(0xFF4CAF50),
              overlayColor: const Color(0xFF4CAF50).withOpacity(0.2),
            ),
            child: Slider(
              value: _radiusMiles,
              min: 5,
              max: 100,
              divisions: 19,
              label: '${_radiusMiles.round()} mi',
              onChanged: (value) {
                setState(() {
                  _radiusMiles = value;
                });
              },
            ),
          ),
        ],
      ),
    );
  }

  /// Build post type filter
  Widget _buildPostTypeFilter() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'I am...',
            style: TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _buildFilterChip(
                label: 'All',
                isSelected: _selectedPostType == null,
                onTap: () => setState(() => _selectedPostType = null),
              ),
              ...PostType.values.map(
                (type) => _buildFilterChip(
                  label: type.displayName,
                  isSelected: _selectedPostType == type,
                  onTap: () => setState(() => _selectedPostType = type),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// Build job type filter
  Widget _buildJobTypeFilter() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Job Type',
            style: TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _buildFilterChip(
                label: 'All',
                isSelected: _selectedJobType == null,
                onTap: () => setState(() => _selectedJobType = null),
              ),
              ...JobType.values.map(
                (type) => _buildFilterChip(
                  label: type.displayName,
                  isSelected: _selectedJobType == type,
                  onTap: () => setState(() => _selectedJobType = type),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// Build category filter
  Widget _buildCategoryFilter() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Category',
            style: TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _buildFilterChip(
                label: 'All',
                isSelected: _selectedCategory == null,
                onTap: () => setState(() => _selectedCategory = null),
              ),
              ...JobCategory.values.map(
                (category) => _buildFilterChip(
                  label: category.displayName,
                  isSelected: _selectedCategory == category,
                  onTap: () => setState(() => _selectedCategory = category),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// Build pay type filter
  Widget _buildPayTypeFilter() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Compensation',
            style: TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _buildFilterChip(
                label: 'All',
                isSelected: _selectedPayType == null,
                onTap: () => setState(() => _selectedPayType = null),
              ),
              ...PayType.values.map(
                (type) => _buildFilterChip(
                  label: type.displayName,
                  isSelected: _selectedPayType == type,
                  onTap: () => setState(() => _selectedPayType = type),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// Build filter chip
  Widget _buildFilterChip({
    required String label,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected
              ? const Color(0xFF4CAF50)
              : Colors.white.withOpacity(0.1),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? const Color(0xFF4CAF50) : Colors.white24,
            width: 1,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isSelected ? Colors.white : Colors.white70,
            fontSize: 13,
            fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
          ),
        ),
      ),
    );
  }

  /// Clear all filters
  void _clearFilters() {
    setState(() {
      _selectedPostType = null;
      _selectedJobType = null;
      _selectedCategory = null;
      _selectedPayType = null;
      _radiusMiles = 25.0;
    });
  }

  /// Apply filters and close sheet
  void _applyFilters() {
    final provider = context.read<WorkExchangeProvider>();
    provider.setPostTypeFilter(_selectedPostType);
    provider.setJobTypeFilter(_selectedJobType);
    provider.setCategoryFilter(_selectedCategory);
    provider.setPayTypeFilter(_selectedPayType);
    provider.setRadiusMiles(_radiusMiles);
    Navigator.pop(context);
  }
}
