// lib/features/adopt/screens/animal_listing_screen.dart

import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../models/animal.dart';
import '../services/adopt_api_service.dart';
import '../theme/adopt_theme.dart';
import 'animal_detail_screen.dart';

class AnimalListingScreen extends StatefulWidget {
  const AnimalListingScreen({super.key});

  @override
  State<AnimalListingScreen> createState() => _AnimalListingScreenState();
}

class _AnimalListingScreenState extends State<AnimalListingScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  AnimalFilters _filters = const AnimalFilters();
  List<Animal> _animals = [];
  bool _loading = true;
  String? _error;
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _tabController.addListener(() {
      if (!_tabController.indexIsChanging) {
        final species = _tabController.index == 0
            ? null
            : _tabController.index == 1
            ? 'Dog'
            : 'Cat';
        setState(() => _filters = _filters.copyWith(species: species));
        _loadAnimals();
      }
    });
    _loadAnimals();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadAnimals() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final animals = await AdoptApiService().getAnimals(filters: _filters);
      setState(() {
        _animals = animals;
        _loading = false;
      });
    } catch (e) {
      setState(() {
        _error = 'Could not load animals. Check your connection.';
        _loading = false;
      });
    }
  }

  void _onSearch(String value) {
    setState(() => _filters = _filters.copyWith(name: value));
    _loadAnimals();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AdoptTheme.background,
      appBar: AppBar(
        backgroundColor: AdoptTheme.navy,
        foregroundColor: Colors.white,
        title: const Text(
          'Meet the Animals',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        elevation: 0,
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: AdoptTheme.teal,
          indicatorWeight: 3,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white60,
          tabs: const [
            Tab(text: 'All'),
            Tab(icon: Text('🐕', style: TextStyle(fontSize: 18))),
            Tab(icon: Text('🐈', style: TextStyle(fontSize: 18))),
          ],
        ),
      ),
      body: Column(
        children: [
          _SearchAndFilterBar(
            controller: _searchController,
            onSearch: _onSearch,
            filters: _filters,
            onFiltersChanged: (f) {
              setState(() => _filters = f);
              _loadAnimals();
            },
          ),
          Expanded(
            child: _loading
                ? const Center(
                    child: CircularProgressIndicator(color: AdoptTheme.teal),
                  )
                : _error != null
                ? _ErrorView(message: _error!, onRetry: _loadAnimals)
                : _animals.isEmpty
                ? const _EmptyView()
                : _AnimalGrid(animals: _animals),
          ),
        ],
      ),
    );
  }
}

class _SearchAndFilterBar extends StatelessWidget {
  final TextEditingController controller;
  final ValueChanged<String> onSearch;
  final AnimalFilters filters;
  final ValueChanged<AnimalFilters> onFiltersChanged;

  const _SearchAndFilterBar({
    required this.controller,
    required this.onSearch,
    required this.filters,
    required this.onFiltersChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      child: Column(
        children: [
          TextField(
            controller: controller,
            onChanged: onSearch,
            decoration: InputDecoration(
              hintText: 'Search by name...',
              prefixIcon: const Icon(Icons.search, color: AdoptTheme.teal),
              filled: true,
              fillColor: AdoptTheme.background,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 12,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
            ),
          ),
          const SizedBox(height: 10),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _FilterChipWidget(
                  label: 'Sex',
                  options: const ['Male', 'Female'],
                  selected: filters.sex,
                  onSelected: (v) => onFiltersChanged(filters.copyWith(sex: v)),
                ),
                const SizedBox(width: 8),
                _FilterChipWidget(
                  label: 'Age',
                  options: const ['Baby', 'Young', 'Adult', 'Senior'],
                  selected: filters.age,
                  onSelected: (v) => onFiltersChanged(filters.copyWith(age: v)),
                ),
                const SizedBox(width: 8),
                _FilterChipWidget(
                  label: 'Size',
                  options: const ['Small', 'Medium', 'Large', 'Extra Large'],
                  selected: filters.size,
                  onSelected: (v) =>
                      onFiltersChanged(filters.copyWith(size: v)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _FilterChipWidget extends StatelessWidget {
  final String label;
  final List<String> options;
  final String? selected;
  final ValueChanged<String?> onSelected;

  const _FilterChipWidget({
    required this.label,
    required this.options,
    required this.selected,
    required this.onSelected,
  });

  void _showPicker(BuildContext context) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                'Filter by $label',
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 17,
                  color: AdoptTheme.navy,
                ),
              ),
            ),
            ListTile(
              title: Text('All $label'),
              leading: Radio<String?>(
                value: null,
                groupValue: selected,
                activeColor: AdoptTheme.teal,
                onChanged: (v) {
                  onSelected(null);
                  Navigator.pop(ctx);
                },
              ),
            ),
            ...options.map(
              (opt) => ListTile(
                title: Text(opt),
                leading: Radio<String?>(
                  value: opt,
                  groupValue: selected,
                  activeColor: AdoptTheme.teal,
                  onChanged: (v) {
                    onSelected(opt);
                    Navigator.pop(ctx);
                  },
                ),
              ),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isActive = selected != null;
    return GestureDetector(
      onTap: () => _showPicker(context),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: isActive ? AdoptTheme.navy : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isActive ? AdoptTheme.navy : Colors.grey.shade300,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              isActive ? '$label: $selected' : label,
              style: TextStyle(
                color: isActive ? Colors.white : AdoptTheme.textSecondary,
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(width: 4),
            Icon(
              Icons.keyboard_arrow_down,
              size: 16,
              color: isActive ? Colors.white : AdoptTheme.textSecondary,
            ),
          ],
        ),
      ),
    );
  }
}

class _AnimalGrid extends StatelessWidget {
  final List<Animal> animals;

  const _AnimalGrid({required this.animals});

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      padding: const EdgeInsets.all(16),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        childAspectRatio: 0.78,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
      ),
      itemCount: animals.length,
      itemBuilder: (context, index) => AnimalCard(animal: animals[index]),
    );
  }
}

class AnimalCard extends StatelessWidget {
  final Animal animal;

  const AnimalCard({super.key, required this.animal});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => AnimalDetailScreen(animal: animal)),
      ),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.07),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Photo
            ClipRRect(
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(16),
              ),
              child: SizedBox(
                height: 130,
                width: double.infinity,
                child: CachedNetworkImage(
                  imageUrl: animal.primaryPhoto,
                  fit: BoxFit.cover,
                  placeholder: (_, __) => Container(
                    color: AdoptTheme.teal.withOpacity(0.1),
                    child: const Center(
                      child: Text('🐾', style: TextStyle(fontSize: 32)),
                    ),
                  ),
                  errorWidget: (_, __, ___) => Container(
                    color: AdoptTheme.teal.withOpacity(0.1),
                    child: const Center(
                      child: Text('🐾', style: TextStyle(fontSize: 32)),
                    ),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    animal.name,
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 15,
                      color: AdoptTheme.navy,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    animal.breed,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AdoptTheme.textSecondary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      _Tag(
                        text: animal.sex == 'Male' ? '♂' : '♀',
                        color: AdoptTheme.teal,
                      ),
                      const SizedBox(width: 4),
                      _Tag(text: animal.displayAge, color: AdoptTheme.navy),
                    ],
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

class _Tag extends StatelessWidget {
  final String text;
  final Color color;

  const _Tag({required this.text, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 11,
          color: color,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _ErrorView extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _ErrorView({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text('😿', style: TextStyle(fontSize: 48)),
          const SizedBox(height: 12),
          Text(
            message,
            style: const TextStyle(color: AdoptTheme.textSecondary),
          ),
          const SizedBox(height: 16),
          TextButton(
            onPressed: onRetry,
            child: const Text(
              'Try Again',
              style: TextStyle(color: AdoptTheme.teal),
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyView extends StatelessWidget {
  const _EmptyView();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('🔍', style: TextStyle(fontSize: 48)),
          SizedBox(height: 12),
          Text(
            'No animals match your filters.',
            style: TextStyle(color: AdoptTheme.textSecondary),
          ),
        ],
      ),
    );
  }
}
