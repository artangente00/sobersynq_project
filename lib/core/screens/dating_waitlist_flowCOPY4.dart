// lib/screens/dating_waitlist_flow.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../theme/app_theme.dart';
import '../services/waitlist_service.dart';
import '../models/waitlist_data.dart';
import '../data/us_locations.dart';

class DatingWaitlistFlow extends StatefulWidget {
  const DatingWaitlistFlow({super.key});

  @override
  State<DatingWaitlistFlow> createState() => _DatingWaitlistFlowState();
}

class _DatingWaitlistFlowState extends State<DatingWaitlistFlow> {
  final PageController _pageController = PageController();
  int _currentPage = 0;

  String? _selectedState;
  String? _selectedCity;
  int _citySignupCount = 0;
  DatingInterest? _selectedInterest;
  String _referralCode = '';

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _nextPage() {
    if (_currentPage < 5) {
      setState(() {
        _currentPage++;
      });
      _pageController.animateToPage(
        _currentPage,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    }
  }

  void _previousPage() {
    if (_currentPage > 0) {
      setState(() {
        _currentPage--;
      });
      _pageController.animateToPage(
        _currentPage,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    }
  }

  void _generateReferralCode() {
    final cityCode = (_selectedCity ?? 'XX').substring(0, 2).toUpperCase();
    final random = DateTime.now().millisecondsSinceEpoch
        .toRadixString(36)
        .substring(0, 4)
        .toUpperCase();
    _referralCode = 'SB-$cityCode-$random';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF1a1a2e),
      body: SafeArea(
        child: Column(
          children: [
            // Header with gradient
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(24),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [Color(0xFF6366f1), Color(0xFFec4899)],
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                ),
              ),
              child: Row(
                children: [
                  GestureDetector(
                    onTap: _currentPage > 0
                        ? _previousPage
                        : () => Navigator.pop(context),
                    child: Icon(
                      _currentPage > 0 ? Icons.arrow_back : Icons.close,
                      color: Colors.white,
                      size: 24,
                    ),
                  ),
                  const Expanded(
                    child: Text(
                      '🌟 SOBERSYNQ DATING',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                  const SizedBox(width: 24), // Balance the back button
                ],
              ),
            ),

            // Progress indicator
            _buildProgressIndicator(),

            // Page content
            Expanded(
              child: PageView(
                controller: _pageController,
                physics: const NeverScrollableScrollPhysics(),
                onPageChanged: (index) {
                  setState(() {
                    _currentPage = index;
                  });
                },
                children: [
                  // Page 0: State Selection (Dropdown)
                  _StateSelectionPage(
                    selectedState: _selectedState,
                    onStateSelected: (state) {
                      setState(() {
                        _selectedState = state;
                        _selectedCity = null;
                      });
                    },
                    onContinue: _selectedState != null ? _nextPage : null,
                  ),
                  // Page 1: City Selection with Progress Bars
                  _CitySelectionPage(
                    state: _selectedState ?? '',
                    selectedCity: _selectedCity,
                    onCitySelected: (city, count) {
                      setState(() {
                        _selectedCity = city;
                        _citySignupCount = count;
                      });
                    },
                    onContinue: _selectedCity != null ? _nextPage : null,
                  ),
                  // Page 2: Interest Selection
                  _InterestSelectionPage(
                    selectedInterest: _selectedInterest,
                    onInterestSelected: (interest) {
                      setState(() {
                        _selectedInterest = interest;
                      });
                    },
                    onContinue: _selectedInterest != null
                        ? () async {
                            _generateReferralCode();
                            await _submitWaitlist();
                          }
                        : null,
                  ),
                  // Page 3: Confirmation
                  _ConfirmationPage(
                    city: _selectedCity ?? '',
                    state: _selectedState ?? '',
                    interest: _selectedInterest,
                    currentCount: _citySignupCount + 1, // +1 for this signup
                    onContinue: _nextPage,
                  ),
                  // Page 4: Referral
                  _ReferralPage(
                    city: _selectedCity ?? '',
                    state: _selectedState ?? '',
                    referralCode: _referralCode,
                    onSimulateUnlock: () => _showFireworks(context),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProgressIndicator() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      child: Row(
        children: List.generate(5, (index) {
          return Expanded(
            child: Container(
              margin: EdgeInsets.only(right: index < 4 ? 8 : 0),
              height: 4,
              decoration: BoxDecoration(
                gradient: index <= _currentPage
                    ? const LinearGradient(
                        colors: [Color(0xFF6366f1), Color(0xFFec4899)],
                      )
                    : null,
                color: index <= _currentPage ? null : const Color(0xFF2a2a3e),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          );
        }),
      ),
    );
  }

  // ✅ UPDATED: Transaction-based waitlist signup + stats counting
  // - Saves a single waitlist doc per user (docId = uid) to prevent duplicates
  // - Increments dating_waitlist_stats/{state_city} counters:
  //     soberMatchCount and/or rawRecoveryCount depending on selected interest
  Future<void> _submitWaitlist() async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) throw Exception('User not authenticated');

      final userId = user.uid;
      final state = _selectedState;
      final city = _selectedCity;

      if (state == null || city == null || _selectedInterest == null) {
        throw Exception('Missing required fields');
      }

      // Decide increments based on selected interest
      final bool addSoberMatch =
          _selectedInterest == DatingInterest.dating ||
          _selectedInterest == DatingInterest.both;

      final bool addRawRecovery =
          _selectedInterest == DatingInterest.recovery ||
          _selectedInterest == DatingInterest.both;

      // Use a stable stats doc ID per city/state
      final statsDocId = '${state}_$city';

      // IMPORTANT: Use doc(userId) instead of add() to prevent duplicates
      final waitlistRef = FirebaseFirestore.instance
          .collection('dating_waitlist')
          .doc(userId);

      final statsRef = FirebaseFirestore.instance
          .collection('dating_waitlist_stats')
          .doc(statsDocId);

      await FirebaseFirestore.instance.runTransaction((txn) async {
        // 1) Prevent double counting
        final existing = await txn.get(waitlistRef);
        if (existing.exists) {
          // Already signed up; do not increment again
          return;
        }

        // 2) Create waitlist record
        txn.set(waitlistRef, {
          'userId': userId,
          'state': state,
          'city': city,
          'interest': _selectedInterest.toString().split('.').last,
          'timestamp': FieldValue.serverTimestamp(),
          'referralCode': _referralCode,
        });

        // 3) Ensure stats doc exists + increment counters
        final statsSnap = await txn.get(statsRef);
        if (!statsSnap.exists) {
          txn.set(statsRef, {
            'state': state,
            'city': city,
            'soberMatchCount': 0,
            'rawRecoveryCount': 0,
            'updatedAt': FieldValue.serverTimestamp(),
          });
        }

        final updates = <String, dynamic>{
          'updatedAt': FieldValue.serverTimestamp(),
        };

        if (addSoberMatch) {
          updates['soberMatchCount'] = FieldValue.increment(1);
        }
        if (addRawRecovery) {
          updates['rawRecoveryCount'] = FieldValue.increment(1);
        }

        txn.set(statsRef, updates, SetOptions(merge: true));

        // 4) Update user's document with location + interest
        final userRef = FirebaseFirestore.instance
            .collection('users')
            .doc(userId);
        txn.set(userRef, {
          'city': city,
          'state': state,
          'datingInterest': _selectedInterest.toString().split('.').last,
          'lastUpdated': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      });

      _nextPage();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error joining waitlist: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  void _showFireworks(BuildContext context) {
    showDialog(
      context: context,
      barrierDismissible: false,
      barrierColor: Colors.black,
      builder: (context) => _FireworksScreen(
        city: _selectedCity ?? '',
        onEnterDating: () {
          Navigator.of(context).pop();
          // Navigate to dating portal or show message
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('🎉 Dating Portal would open here!'),
              backgroundColor: Color(0xFF10b981),
            ),
          );
        },
      ),
    );
  }
}

// ============================================================================
// STATE SELECTION PAGE (Dropdown Style)
// ============================================================================
class _StateSelectionPage extends StatelessWidget {
  final String? selectedState;
  final Function(String) onStateSelected;
  final VoidCallback? onContinue;

  const _StateSelectionPage({
    required this.selectedState,
    required this.onStateSelected,
    required this.onContinue,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: _buildCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Where do you live?',
              style: TextStyle(
                color: Color(0xFF6366f1),
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Select your state',
              style: TextStyle(color: Color(0xFFa0a0a0), fontSize: 14),
            ),
            const SizedBox(height: 16),

            // Dropdown
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                color: const Color(0xFF0f0f23),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: const Color(0xFF2a2a3e)),
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  value: selectedState,
                  hint: const Text(
                    'Choose a state...',
                    style: TextStyle(color: Color(0xFFa0a0a0)),
                  ),
                  dropdownColor: const Color(0xFF1a1a2e),
                  isExpanded: true,
                  icon: const Icon(
                    Icons.keyboard_arrow_down,
                    color: Color(0xFFa0a0a0),
                  ),
                  style: const TextStyle(color: Colors.white, fontSize: 16),
                  items: UsStates.all.map((state) {
                    return DropdownMenuItem(value: state, child: Text(state));
                  }).toList(),
                  onChanged: (value) {
                    if (value != null) {
                      onStateSelected(value);
                    }
                  },
                ),
              ),
            ),
            const SizedBox(height: 24),

            // Continue Button
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: onContinue,
                style: ElevatedButton.styleFrom(
                  backgroundColor: onContinue != null
                      ? const Color(0xFF6366f1)
                      : const Color(0xFF555555),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  elevation: 0,
                ),
                child: const Text(
                  'Continue',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================================
// CITY SELECTION PAGE (With Progress Bars)
// ============================================================================
class _CitySelectionPage extends StatelessWidget {
  final String state;
  final String? selectedCity;
  final Function(String, int) onCitySelected;
  final VoidCallback? onContinue;

  const _CitySelectionPage({
    required this.state,
    required this.selectedCity,
    required this.onCitySelected,
    required this.onContinue,
  });

  @override
  Widget build(BuildContext context) {
    final cities = UsCities.getCitiesForState(state);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: _buildCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Choose Your City',
              style: TextStyle(
                color: Color(0xFF6366f1),
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'See how close each city is to unlocking!',
              style: TextStyle(color: Color(0xFFa0a0a0), fontSize: 14),
            ),
            const SizedBox(height: 24),

            // City List - Use FutureBuilder to get REAL counts from Firestore
            FutureBuilder<Map<String, int>>(
              future: _getRealCityCounts(cities),
              builder: (context, snapshot) {
                final cityCounts = snapshot.data ?? {};

                return Column(
                  children: cities.map((city) {
                    final count = cityCounts[city] ?? 0;
                    final isSelected = selectedCity == city;
                    final isAlmostUnlocked = count >= 450;

                    return GestureDetector(
                      onTap: () => onCitySelected(city, count),
                      child: Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: const Color(0xFF0f0f23),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: isSelected
                                ? const Color(0xFF6366f1)
                                : const Color(0xFF2a2a3e),
                            width: isSelected ? 2 : 1,
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              city,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 12),

                            // Progress Bar
                            Container(
                              height: 12,
                              decoration: BoxDecoration(
                                color: const Color(0xFF2a2a3e),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(6),
                                child: FractionallySizedBox(
                                  alignment: Alignment.centerLeft,
                                  widthFactor: (count / 500).clamp(0.0, 1.0),
                                  child: Container(
                                    decoration: const BoxDecoration(
                                      gradient: LinearGradient(
                                        colors: [
                                          Color(0xFF6366f1),
                                          Color(0xFFec4899),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 8),

                            // Progress Text
                            Row(
                              children: [
                                Text(
                                  '$count / 500',
                                  style: TextStyle(
                                    color: isAlmostUnlocked
                                        ? const Color(0xFF10b981)
                                        : Colors.white,
                                    fontSize: 14,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Flexible(
                                  child: Text(
                                    isAlmostUnlocked
                                        ? 'signups - Only ${500 - count} more needed! 🔥'
                                        : 'signups - ${500 - count} more needed',
                                    style: TextStyle(
                                      color: isAlmostUnlocked
                                          ? const Color(0xFF10b981)
                                          : Colors.white.withValues(alpha: 0.7),
                                      fontSize: 14,
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                    maxLines: 1,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  }).toList(),
                );
              },
            ),

            const SizedBox(height: 16),

            // Continue Button
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: onContinue,
                style: ElevatedButton.styleFrom(
                  backgroundColor: onContinue != null
                      ? const Color(0xFF6366f1)
                      : const Color(0xFF555555),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  elevation: 0,
                ),
                child: const Text(
                  'Continue',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // NOTE:
  // This still counts ALL signups in dating_waitlist for (state, city).
  // If you want separate progress for SoberMatch vs RawRecovery,
  // we should read dating_waitlist_stats docs instead.
  Future<Map<String, int>> _getRealCityCounts(List<String> cities) async {
    final Map<String, int> counts = {};

    try {
      for (final city in cities) {
        final snapshot = await FirebaseFirestore.instance
            .collection('dating_waitlist')
            .where('city', isEqualTo: city)
            .where('state', isEqualTo: state)
            .get();

        counts[city] = snapshot.docs.length;
      }
    } catch (e) {
      debugPrint('Error fetching city counts: $e');
    }

    return counts;
  }
}

// ============================================================================
// INTEREST SELECTION PAGE
// ============================================================================
class _InterestSelectionPage extends StatelessWidget {
  final DatingInterest? selectedInterest;
  final Function(DatingInterest) onInterestSelected;
  final VoidCallback? onContinue;

  const _InterestSelectionPage({
    required this.selectedInterest,
    required this.onInterestSelected,
    required this.onContinue,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: _buildCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'What are you here for?',
              style: TextStyle(
                color: Color(0xFF6366f1),
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 24),

            _InterestOption(
              icon: '💕',
              title: 'Sober Dating',
              description:
                  'Find meaningful relationships with people in recovery',
              isSelected: selectedInterest == DatingInterest.dating,
              onTap: () => onInterestSelected(DatingInterest.dating),
            ),
            const SizedBox(height: 12),

            _InterestOption(
              icon: '🔥',
              title: 'Raw Recovery',
              description: 'Authentic hookups & connections, no substances',
              isSelected: selectedInterest == DatingInterest.recovery,
              onTap: () => onInterestSelected(DatingInterest.recovery),
            ),
            const SizedBox(height: 12),

            _InterestOption(
              icon: '✨',
              title: 'Both',
              description: 'Access all features',
              isSelected: selectedInterest == DatingInterest.both,
              onTap: () => onInterestSelected(DatingInterest.both),
            ),
            const SizedBox(height: 24),

            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: onContinue,
                style: ElevatedButton.styleFrom(
                  backgroundColor: onContinue != null
                      ? const Color(0xFF6366f1)
                      : const Color(0xFF555555),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  elevation: 0,
                ),
                child: const Text(
                  'Complete Signup',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _InterestOption extends StatelessWidget {
  final String icon;
  final String title;
  final String description;
  final bool isSelected;
  final VoidCallback onTap;

  const _InterestOption({
    required this.icon,
    required this.title,
    required this.description,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xFF0f0f23),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: isSelected
                ? const Color(0xFF6366f1)
                : const Color(0xFF2a2a3e),
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Row(
          children: [
            Text(icon, style: const TextStyle(fontSize: 24)),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    description,
                    style: const TextStyle(
                      color: Color(0xFFa0a0a0),
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            ),
            if (isSelected)
              const Icon(
                Icons.check_circle,
                color: Color(0xFF6366f1),
                size: 24,
              ),
          ],
        ),
      ),
    );
  }
}

// ============================================================================
// CONFIRMATION PAGE
// ============================================================================
class _ConfirmationPage extends StatelessWidget {
  final String city;
  final String state;
  final DatingInterest? interest;
  final int currentCount;
  final VoidCallback onContinue;

  const _ConfirmationPage({
    required this.city,
    required this.state,
    required this.interest,
    required this.currentCount,
    required this.onContinue,
  });

  String _getInterestText() {
    switch (interest) {
      case DatingInterest.dating:
        return '💕 Sober Dating';
      case DatingInterest.recovery:
        return '🔥 Raw Recovery';
      case DatingInterest.both:
        return '✨ Both Dating & Recovery';
      default:
        return '';
    }
  }

  @override
  Widget build(BuildContext context) {
    final remaining = 500 - currentCount;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: _buildCard(
        child: Column(
          children: [
            const Text('✅', style: TextStyle(fontSize: 64)),
            const SizedBox(height: 16),
            const Text(
              "You're In!",
              style: TextStyle(
                color: Color(0xFF6366f1),
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 24),

            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFF10b981).withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: const Color(0xFF10b981)),
              ),
              child: Column(
                children: [
                  const Text(
                    'Signed up for:',
                    style: TextStyle(
                      color: Color(0xFF10b981),
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '📍 $city, $state',
                    style: const TextStyle(
                      color: Color(0xFF10b981),
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _getInterestText(),
                    style: const TextStyle(
                      color: Color(0xFF10b981),
                      fontSize: 16,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: const Color(0xFF0f0f23),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Column(
                children: [
                  Text(
                    'Current Progress in $city',
                    style: const TextStyle(
                      color: Color(0xFF6366f1),
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 16),

                  Container(
                    height: 12,
                    decoration: BoxDecoration(
                      color: const Color(0xFF2a2a3e),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: FractionallySizedBox(
                        alignment: Alignment.centerLeft,
                        widthFactor: (currentCount / 500).clamp(0.0, 1.0),
                        child: Container(
                          decoration: const BoxDecoration(
                            gradient: LinearGradient(
                              colors: [Color(0xFF6366f1), Color(0xFFec4899)],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),

                  Text(
                    '$currentCount / 500',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '$remaining more signups to unlock dating!',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.7),
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: onContinue,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF6366f1),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  elevation: 0,
                ),
                child: const Text(
                  'Get My Referral Code',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================================
// REFERRAL PAGE
// ============================================================================
class _ReferralPage extends StatelessWidget {
  final String city;
  final String state;
  final String referralCode;
  final VoidCallback onSimulateUnlock;

  const _ReferralPage({
    required this.city,
    required this.state,
    required this.referralCode,
    required this.onSimulateUnlock,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: _buildCard(
        child: Column(
          children: [
            const Text(
              'Invite Your Tribe',
              style: TextStyle(
                color: Color(0xFF6366f1),
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              'Share your code to help unlock dating in $city faster!',
              style: const TextStyle(color: Color(0xFFa0a0a0), fontSize: 14),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),

            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: const Color(0xFF0f0f23),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: const Color(0xFF6366f1), width: 2),
              ),
              child: Text(
                referralCode,
                style: const TextStyle(
                  color: Color(0xFF6366f1),
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 4,
                ),
                textAlign: TextAlign.center,
              ),
            ),
            const SizedBox(height: 16),

            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () => _shareInvite(context),
                icon: const Text('📱', style: TextStyle(fontSize: 18)),
                label: const Text(
                  'Share Link',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF6366f1),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  elevation: 0,
                ),
              ),
            ),
            const SizedBox(height: 12),

            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () => _copyCode(context),
                icon: const Text('📋', style: TextStyle(fontSize: 18)),
                label: const Text(
                  'Copy Code',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF555555),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  elevation: 0,
                ),
              ),
            ),
            const SizedBox(height: 24),

            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFF10b981).withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Text(
                'Bonus: For every 5 friends who join,\nget 1 week of Premium FREE! 🎁',
                style: TextStyle(color: Color(0xFF10b981), fontSize: 14),
                textAlign: TextAlign.center,
              ),
            ),
            const SizedBox(height: 24),

            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: onSimulateUnlock,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFec4899),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  elevation: 0,
                ),
                child: const Text(
                  '🎆 DEMO: Simulate City Unlock (500 Reached)',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                ),
              ),
            ),
            const SizedBox(height: 24),

            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text(
                'Maybe Later',
                style: TextStyle(
                  color: Colors.white54,
                  decoration: TextDecoration.underline,
                  fontSize: 16,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _shareInvite(BuildContext context) {
    final message =
        'Hey! I just joined SOBERSYNQ Dating in $city. '
        "It's a sober-only dating & hookup app for people in recovery.\n\n"
        'Help us unlock it - we need 500 signups!\n\n'
        'Join with my code: $referralCode\n\n'
        'Download: https://sobersynq.org/download';

    Share.share(message, subject: 'Join SOBERSYNQ Dating');
  }

  void _copyCode(BuildContext context) {
    Clipboard.setData(ClipboardData(text: referralCode));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('✅ Code copied: $referralCode'),
        duration: const Duration(seconds: 2),
      ),
    );
  }
}

// ============================================================================
// FIREWORKS CELEBRATION SCREEN
// ============================================================================
class _FireworksScreen extends StatefulWidget {
  final String city;
  final VoidCallback onEnterDating;

  const _FireworksScreen({required this.city, required this.onEnterDating});

  @override
  State<_FireworksScreen> createState() => _FireworksScreenState();
}

class _FireworksScreenState extends State<_FireworksScreen>
    with TickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;
  late Animation<double> _rotationAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    );

    _scaleAnimation = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 0, end: 1.3), weight: 50),
      TweenSequenceItem(tween: Tween(begin: 1.3, end: 1.0), weight: 50),
    ]).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOut));

    _rotationAnimation = Tween<double>(
      begin: 0,
      end: 2 * 3.14159,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOut));

    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.black,
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedBuilder(
              animation: _controller,
              builder: (context, child) {
                return Transform.scale(
                  scale: _scaleAnimation.value,
                  child: Transform.rotate(
                    angle: _rotationAnimation.value,
                    child: const Text('🎆', style: TextStyle(fontSize: 64)),
                  ),
                );
              },
            ),
            const SizedBox(height: 8),
            const Text('🎇', style: TextStyle(fontSize: 56)),
            const SizedBox(height: 8),
            const Text('🎆', style: TextStyle(fontSize: 64)),
            const SizedBox(height: 32),
            const Text(
              'DATING UNLOCKED!',
              style: TextStyle(
                color: Colors.white,
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'in ${widget.city}',
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.8),
                fontSize: 24,
              ),
            ),
            const SizedBox(height: 32),
            Container(
              padding: const EdgeInsets.all(24),
              margin: const EdgeInsets.symmetric(horizontal: 32),
              decoration: BoxDecoration(
                color: const Color(0xFF6366f1).withValues(alpha: 0.3),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Column(
                children: [
                  Text(
                    '🏆 You\'re one of the first 500!',
                    style: TextStyle(color: Colors.white, fontSize: 18),
                  ),
                  SizedBox(height: 4),
                  Text(
                    'Start matching now',
                    style: TextStyle(color: Colors.white, fontSize: 16),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 32),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 32),
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: widget.onEnterDating,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF6366f1),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    elevation: 0,
                  ),
                  child: const Text(
                    'Start Matching 🔥',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================================
// HELPER WIDGET
// ============================================================================
Widget _buildCard({required Widget child}) {
  return Container(
    width: double.infinity,
    padding: const EdgeInsets.all(24),
    decoration: BoxDecoration(
      color: const Color(0xFF0f0f23),
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: const Color(0xFF2a2a3e)),
    ),
    child: child,
  );
}
