// lib/screens/dating_waitlist_flow.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/waitlist_data.dart';
import '../data/us_locations.dart';

class DatingWaitlistFlow extends StatefulWidget {
  final bool startAtConfirmation;

  const DatingWaitlistFlow({super.key, this.startAtConfirmation = false});

  @override
  State<DatingWaitlistFlow> createState() => _DatingWaitlistFlowState();
}

class _DatingWaitlistFlowState extends State<DatingWaitlistFlow> {
  final PageController _pageController = PageController();
  static const int _totalPages = 5;
  int _currentPage = 0;
  bool _isSubmitting = false;
  bool _hasSubmitted = false;
  bool _loadedSubmission = false;

  String? _selectedState;
  String? _selectedCity;
  int _citySignupCount = 0;
  DatingInterest? _selectedInterest;
  String _referralCode = '';

  @override
  void initState() {
    super.initState();
    _loadExistingSubmission();
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _nextPage() {
    if (_currentPage < _totalPages - 1) {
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

  Future<void> _loadExistingSubmission() async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        return;
      }

      final waitlistSnap = await FirebaseFirestore.instance
          .collection('dating_waitlist')
          .doc(user.uid)
          .get();

      if (waitlistSnap.exists) {
        final data = waitlistSnap.data();

        setState(() {
          _hasSubmitted = true;
          _selectedState = data?['state'] as String? ?? _selectedState;
          _selectedCity = data?['city'] as String? ?? _selectedCity;
          _selectedInterest =
              _parseInterest(data?['interest'] as String?) ?? _selectedInterest;
          _referralCode = data?['referralCode'] as String? ?? _referralCode;
        });

        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          _pageController.jumpToPage(3);
          setState(() {
            _currentPage = 3;
          });
        });
      } else if (widget.startAtConfirmation && mounted) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          Navigator.pop(context);
        });
      }
    } catch (_) {
      // Keep the flow usable even if the lookup fails.
    } finally {
      if (mounted) {
        setState(() {
          _loadedSubmission = true;
        });
      }
    }
  }

  DatingInterest? _parseInterest(String? raw) {
    switch (raw) {
      case 'dating':
        return DatingInterest.dating;
      case 'recovery':
        return DatingInterest.recovery;
      case 'both':
        return DatingInterest.both;
      default:
        return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_loadedSubmission) {
      return const Scaffold(
        backgroundColor: Color(0xFF0B0B16),
        body: Center(
          child: CircularProgressIndicator(color: Color(0xFF6366F1)),
        ),
      );
    }

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(
            'assets/icons/dating/soberdating_background.png',
            fit: BoxFit.cover,
            errorBuilder: (context, error, stackTrace) {
              return const ColoredBox(color: Color(0xFF0B0B16));
            },
          ),
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  const Color(0xFF0B0B16).withOpacity(0.35),
                  const Color(0xFF0B0B16).withOpacity(0.7),
                ],
              ),
            ),
          ),
          SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
                  child: Row(
                    children: [
                      Material(
                        color: const Color(0xFF1E1B2D),
                        shape: const CircleBorder(),
                        child: InkWell(
                          onTap: _hasSubmitted
                              ? () => Navigator.pop(context)
                              : _currentPage > 0
                              ? _previousPage
                              : () => Navigator.pop(context),
                          customBorder: const CircleBorder(),
                          child: const SizedBox(
                            height: 42,
                            width: 42,
                            child: Icon(
                              Icons.arrow_back_rounded,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                      const Spacer(),
                      Image.asset(
                        'assets/icons/dating/sobersynq_dating_logo.png',
                        height: 34,
                        fit: BoxFit.contain,
                        errorBuilder: (context, error, stackTrace) {
                          return const SizedBox(height: 34);
                        },
                      ),
                      const Spacer(),
                      const SizedBox(width: 42),
                    ],
                  ),
                ),
                _buildProgressIndicator(),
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
                      _StateSelectionPage(
                        selectedState: _selectedState,
                        onStateSelected: (state) {
                          setState(() {
                            _selectedState = state;
                            _selectedCity = null;
                          });
                        },
                        onContinue: !_hasSubmitted && _selectedState != null
                            ? _nextPage
                            : null,
                      ),
                      _CitySelectionPage(
                        state: _selectedState ?? '',
                        selectedCity: _selectedCity,
                        onCitySelected: (city, count) {
                          setState(() {
                            _selectedCity = city;
                            _citySignupCount = count;
                          });
                        },
                        onChangeState: _previousPage,
                        onContinue: !_hasSubmitted && _selectedCity != null
                            ? _nextPage
                            : null,
                      ),
                      _InterestSelectionPage(
                        selectedInterest: _selectedInterest,
                        onInterestSelected: (interest) {
                          setState(() {
                            _selectedInterest = interest;
                          });
                        },
                        onContinue:
                            _selectedInterest != null &&
                                !_hasSubmitted &&
                                !_isSubmitting
                            ? () async {
                                if (_hasSubmitted || _isSubmitting) {
                                  return;
                                }
                                _generateReferralCode();
                                await _submitWaitlist();
                              }
                            : null,
                      ),
                      _ConfirmationPage(
                        city: _selectedCity ?? '',
                        state: _selectedState ?? '',
                        interest: _selectedInterest,
                        currentCount: _citySignupCount + 1,
                        onContinue: _nextPage,
                      ),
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
        ],
      ),
    );
  }

  Widget _buildProgressIndicator() {
    final labels = ['Location', 'About You', 'Preferences', 'Finish'];
    final stageIndex = _currentPage <= 1
        ? 0
        : _currentPage == 2
        ? 1
        : _currentPage == 3
        ? 2
        : 3;
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 6, 24, 4),
      child: Column(
        children: [
          Row(
            children: List.generate(labels.length * 2 - 1, (index) {
              final stepIndex = index ~/ 2;
              final isDot = index.isEven;
              if (isDot) {
                final isActive = stepIndex <= stageIndex;
                return Container(
                  height: 10,
                  width: 10,
                  decoration: BoxDecoration(
                    color: isActive
                        ? const Color(0xFF8B5CF6)
                        : const Color(0xFF2C2A3D),
                    shape: BoxShape.circle,
                    boxShadow: isActive
                        ? [
                            BoxShadow(
                              color: const Color(0xFF8B5CF6).withOpacity(0.5),
                              blurRadius: 8,
                              offset: const Offset(0, 2),
                            ),
                          ]
                        : null,
                  ),
                );
              }
              final isActive = stepIndex < stageIndex;
              return Expanded(
                child: Container(
                  height: 2,
                  margin: const EdgeInsets.symmetric(horizontal: 6),
                  color: isActive
                      ? const Color(0xFF8B5CF6)
                      : const Color(0xFF2C2A3D),
                ),
              );
            }),
          ),
          const SizedBox(height: 8),
          Row(
            children: List.generate(labels.length, (index) {
              final isActive = index == stageIndex;
              return Expanded(
                child: Text(
                  labels[index],
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: isActive
                        ? const Color(0xFFB794F4)
                        : const Color(0xFF6B7280),
                    fontSize: 12,
                    fontWeight: isActive ? FontWeight.w600 : FontWeight.normal,
                  ),
                ),
              );
            }),
          ),
        ],
      ),
    );
  }

  // ✅ FIXED: reads-first transaction + per-interest counting
  Future<void> _submitWaitlist() async {
    try {
      setState(() {
        _isSubmitting = true;
      });

      final user = FirebaseAuth.instance.currentUser;
      if (user == null) throw Exception('User not authenticated');

      final userId = user.uid;
      final state = _selectedState;
      final city = _selectedCity;

      if (state == null || city == null || _selectedInterest == null) {
        throw Exception('Missing required fields');
      }

      final bool addSoberMatch =
          _selectedInterest == DatingInterest.dating ||
          _selectedInterest == DatingInterest.both;

      final bool addRawRecovery =
          _selectedInterest == DatingInterest.recovery ||
          _selectedInterest == DatingInterest.both;

      // Safer doc id (no spaces / commas / special chars)
      String safe(String v) => v
          .trim()
          .toLowerCase()
          .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
          .replaceAll(RegExp(r'_+'), '_');

      final statsDocId = '${safe(state)}_${safe(city)}';

      // One doc per user to prevent duplicates
      final waitlistRef = FirebaseFirestore.instance
          .collection('dating_waitlist')
          .doc(userId);

      final statsRef = FirebaseFirestore.instance
          .collection('dating_waitlist_stats')
          .doc(statsDocId);

      final userRef = FirebaseFirestore.instance
          .collection('users')
          .doc(userId);

      String? existingReferralCode;

      await FirebaseFirestore.instance.runTransaction((txn) async {
        // ✅ ALL READS FIRST
        final existingWaitlistSnap = await txn.get(waitlistRef);
        final statsSnap = await txn.get(statsRef);

        if (existingWaitlistSnap.exists) {
          existingReferralCode =
              existingWaitlistSnap.data()?['referralCode'] as String?;
          return; // already signed up
        }

        // ✅ WRITES ONLY AFTER READS
        txn.set(waitlistRef, {
          'userId': userId,
          'state': state,
          'city': city,
          'interest': _selectedInterest.toString().split('.').last,
          'timestamp': FieldValue.serverTimestamp(),
          'referralCode': _referralCode,
        });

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

        txn.set(userRef, {
          'city': city,
          'state': state,
          'datingInterest': _selectedInterest.toString().split('.').last,
          'lastUpdated': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      });

      if (mounted) {
        setState(() {
          _hasSubmitted = true;
          if (existingReferralCode != null &&
              existingReferralCode!.isNotEmpty) {
            _referralCode = existingReferralCode!;
          }
        });
      }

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
    } finally {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
        });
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
      child: Container(
        padding: const EdgeInsets.fromLTRB(20, 22, 20, 24),
        decoration: BoxDecoration(
          color: const Color(0xFF131125),
          borderRadius: BorderRadius.circular(26),
          border: Border.all(color: const Color(0xFF2E2A4A), width: 1.2),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF8B5CF6).withOpacity(0.15),
              blurRadius: 24,
              offset: const Offset(0, 12),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Center(
              child: Container(
                height: 58,
                width: 58,
                decoration: BoxDecoration(
                  color: const Color(0xFF201C33),
                  shape: BoxShape.circle,
                  border: Border.all(color: const Color(0xFF2E2A4A)),
                ),
                alignment: Alignment.center,
                child: Image.asset(
                  'assets/icons/dating/location_icon.png',
                  height: 50,
                  width: 50,
                  fit: BoxFit.contain,
                ),
              ),
            ),
            const SizedBox(height: 14),
            RichText(
              textAlign: TextAlign.center,
              text: const TextSpan(
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 26,
                  fontWeight: FontWeight.w700,
                ),
                children: [
                  TextSpan(text: 'Where do '),
                  TextSpan(
                    text: 'you live?',
                    style: TextStyle(color: Color(0xFFB66EE8)),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            RichText(
              textAlign: TextAlign.center,
              text: const TextSpan(
                style: TextStyle(
                  fontSize: 13,
                  color: Color(0xFFA1A1AA),
                  height: 1.5,
                ),
                children: [
                  TextSpan(text: 'Your state helps us connect you with\n'),
                  TextSpan(
                    text: 'nearby sober singles ',
                    style: TextStyle(color: Color(0xFFB66EE8)),
                  ),
                  TextSpan(text: 'who are also\nlooking to date.'),
                ],
              ),
            ),
            const SizedBox(height: 22),
            const Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'SELECT YOUR STATE',
                style: TextStyle(
                  color: Color(0xFF9CA3AF),
                  fontWeight: FontWeight.w700,
                  fontSize: 12,
                  letterSpacing: 1.2,
                ),
              ),
            ),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(
                color: const Color(0xFF17182A),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFF7C6BFF)),
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  value: selectedState,
                  isExpanded: true,
                  dropdownColor: const Color(0xFF1B1B2B),
                  icon: const Icon(
                    Icons.keyboard_arrow_down,
                    color: Colors.white70,
                  ),
                  hint: Row(
                    children: [
                      Image.asset(
                        'assets/icons/dating/location_icon.png',
                        height: 24,
                        width: 24,
                      ),
                      const SizedBox(width: 10),
                      const Text(
                        'Select your state',
                        style: TextStyle(
                          color: Color(0xFF9CA3AF),
                          fontSize: 15,
                        ),
                      ),
                    ],
                  ),
                  style: const TextStyle(color: Colors.white, fontSize: 15),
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
            const SizedBox(height: 18),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFF16162A),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFF2D2D46)),
              ),
              child: Row(
                children: [
                  Container(
                    height: 44,
                    width: 44,
                    decoration: BoxDecoration(
                      color: const Color(0xFF201C33),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    alignment: Alignment.center,
                    child: const Icon(
                      Icons.verified_user,
                      color: Color(0xFFA78BFA),
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'We\'ll never post your location.',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        SizedBox(height: 4),
                        Text(
                          'It\'s only used to show you people\nin your area.',
                          style: TextStyle(
                            color: Color(0xFF9CA3AF),
                            fontSize: 12,
                            height: 1.3,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 22),
            _buildGradientButton(label: 'Continue', onPressed: onContinue),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: const [
                Icon(Icons.lock, size: 14, color: Color(0xFF6B7280)),
                SizedBox(width: 6),
                Text(
                  'Your privacy comes first.',
                  style: TextStyle(color: Color(0xFF6B7280), fontSize: 12),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================================
// CITY SELECTION PAGE
// ============================================================================
class _CitySelectionPage extends StatefulWidget {
  final String state;
  final String? selectedCity;
  final Function(String, int) onCitySelected;
  final VoidCallback? onChangeState;
  final VoidCallback? onContinue;

  const _CitySelectionPage({
    required this.state,
    required this.selectedCity,
    required this.onCitySelected,
    required this.onChangeState,
    required this.onContinue,
  });

  @override
  State<_CitySelectionPage> createState() => _CitySelectionPageState();
}

class _CitySelectionPageState extends State<_CitySelectionPage> {
  bool _isOpen = false;

  void _toggleOpen() {
    setState(() {
      _isOpen = !_isOpen;
    });
  }

  @override
  Widget build(BuildContext context) {
    final cities = UsCities.getCitiesForState(widget.state);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: _buildCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Center(
              child: Container(
                height: 58,
                width: 58,
                decoration: BoxDecoration(
                  color: const Color(0xFF2C2341),
                  shape: BoxShape.circle,
                  border: Border.all(color: const Color(0xFF2E2A4A)),
                ),
                child: Image.asset(
                  'assets/icons/dating/location_icon.png',
                  height: 50,
                  width: 50,
                  fit: BoxFit.contain,
                ),
              ),
            ),
            const SizedBox(height: 16),
            RichText(
              textAlign: TextAlign.center,
              text: const TextSpan(
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
                children: [
                  TextSpan(text: 'Choose Your '),
                  TextSpan(
                    text: 'City',
                    style: TextStyle(color: Color(0xFFB66EE8)),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Text(
              "We'll show you sober singles near you.\nPick your city to get started.",
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white.withOpacity(0.7),
                fontSize: 14,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: const Color(0xFF131125),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFF2B2742)),
              ),
              child: Row(
                children: [
                  Image.asset(
                    'assets/icons/dating/location_icon.png',
                    height: 22,
                    width: 22,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'State selected:\n${widget.state.isNotEmpty ? widget.state : 'Not set'}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                        height: 1.3,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: widget.onChangeState,
                    style: TextButton.styleFrom(
                      foregroundColor: const Color(0xFFB66EE8),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 8,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                        side: const BorderSide(color: Color(0xFF3A2F5C)),
                      ),
                    ),
                    child: const Text('Change'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            const Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'SELECT YOUR CITY',
                style: TextStyle(
                  color: Color(0xFFB2A9C9),
                  fontSize: 12,
                  letterSpacing: 1.2,
                ),
              ),
            ),
            const SizedBox(height: 10),
            GestureDetector(
              onTap: _toggleOpen,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFF131125),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFF6B4BB6)),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        widget.selectedCity ?? 'Choose your city',
                        style: TextStyle(
                          color: widget.selectedCity == null
                              ? Colors.white.withOpacity(0.6)
                              : Colors.white,
                          fontSize: 16,
                        ),
                      ),
                    ),
                    Icon(
                      _isOpen
                          ? Icons.keyboard_arrow_up
                          : Icons.keyboard_arrow_down,
                      color: Colors.white.withOpacity(0.7),
                    ),
                  ],
                ),
              ),
            ),
            if (_isOpen) ...[
              const SizedBox(height: 10),
              Container(
                decoration: BoxDecoration(
                  color: const Color(0xFF131125),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFF2B2742)),
                ),
                child: Column(
                  children: cities.map((city) {
                    final isSelected = widget.selectedCity == city;
                    return InkWell(
                      onTap: () {
                        widget.onCitySelected(city, 0);
                        setState(() {
                          _isOpen = false;
                        });
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? const Color(0xFF2A2050)
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.location_on,
                              color: isSelected
                                  ? const Color(0xFFB66EE8)
                                  : Colors.white.withOpacity(0.6),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                city,
                                style: TextStyle(
                                  color: Colors.white.withOpacity(
                                    isSelected ? 1 : 0.85,
                                  ),
                                  fontSize: 15,
                                ),
                              ),
                            ),
                            if (isSelected)
                              const Icon(Icons.check, color: Color(0xFFB66EE8)),
                          ],
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
            ],
            const SizedBox(height: 20),
            _buildGradientButton(
              label: 'Continue',
              onPressed: widget.onContinue,
            ),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: const [
                Icon(Icons.lock, size: 14, color: Color(0xFF6B7280)),
                SizedBox(width: 6),
                Text(
                  'Your privacy comes first.',
                  style: TextStyle(color: Color(0xFF6B7280), fontSize: 12),
                ),
              ],
            ),
          ],
        ),
      ),
    );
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
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Center(
              child: Container(
                height: 60,
                width: 60,
                decoration: BoxDecoration(
                  color: const Color(0xFF2C2341),
                  shape: BoxShape.circle,
                  border: Border.all(color: const Color(0xFF3A2F5C)),
                ),
                child: const Icon(
                  Icons.help_outline,
                  color: Color(0xFFB794F4),
                  size: 38,
                ),
              ),
            ),
            const SizedBox(height: 16),
            RichText(
              textAlign: TextAlign.center,
              text: const TextSpan(
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 26,
                  fontWeight: FontWeight.w700,
                ),
                children: [
                  TextSpan(text: 'What are you '),
                  TextSpan(
                    text: 'here for?',
                    style: TextStyle(color: Color(0xFFB66EE8)),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Text(
              "Tell us what you're looking for so we can\nconnect you with the right people.",
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white.withOpacity(0.7),
                fontSize: 13,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 20),
            _InterestOption(
              iconAsset: 'assets/icons/dating/dating_icon.png',
              title: 'Sober Dating',
              description:
                  'Find meaningful relationships with people in recovery',
              isSelected: selectedInterest == DatingInterest.dating,
              onTap: () => onInterestSelected(DatingInterest.dating),
            ),
            const SizedBox(height: 12),
            _InterestOption(
              iconAsset: 'assets/icons/dating/raw_icon.png',
              title: 'Raw Recovery',
              description: 'Authentic hookups & connections, no substances',
              isSelected: selectedInterest == DatingInterest.recovery,
              onTap: () => onInterestSelected(DatingInterest.recovery),
            ),
            const SizedBox(height: 12),
            _InterestOption(
              iconAsset: 'assets/icons/dating/flamehear.png',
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
  final String iconAsset;
  final String title;
  final String description;
  final bool isSelected;
  final VoidCallback onTap;

  const _InterestOption({
    required this.iconAsset,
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
            Container(
              height: 64,
              width: 64,
              decoration: BoxDecoration(
                color: const Color(0xFF1B1B2B),
                shape: BoxShape.circle,
                border: Border.all(color: const Color(0xFF2E2A4A)),
              ),
              child: Center(
                child: Image.asset(
                  iconAsset,
                  height: 52,
                  width: 52,
                  fit: BoxFit.cover,
                ),
              ),
            ),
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
      child: Column(
        children: [
          const SizedBox(height: 8),
          const Text(
            "You're In!",
            style: TextStyle(
              color: Colors.white,
              fontSize: 30,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'You have been added to the waitlist.',
            style: TextStyle(
              color: Colors.white.withOpacity(0.7),
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Welcome to something real.',
            style: TextStyle(
              color: Colors.white.withOpacity(0.62),
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 20),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFF141326),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: const Color(0xFF9D7BFF), width: 1.4),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFFB794F4).withOpacity(0.55),
                  blurRadius: 40,
                  spreadRadius: 1,
                  offset: const Offset(0, 12),
                ),
                BoxShadow(
                  color: const Color(0xFFEC4899).withOpacity(0.28),
                  blurRadius: 28,
                  spreadRadius: 1,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.location_on_outlined,
                      color: Color(0xFFB794F4),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        '$city, $state',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Image.asset(
                      'assets/icons/dating/flamehear.png',
                      height: 28,
                      width: 28,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      _getInterestText()
                          .replaceAll('💜 ', '')
                          .replaceAll('🔥 ', '')
                          .replaceAll('✨ ', ''),
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.75),
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFF1B1833),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: const Color(0xFF2E2A4A)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '$currentCount / 500 members',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Container(
                        height: 8,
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
                      const SizedBox(height: 6),
                      Text(
                        "You're the first in your city.",
                        style: TextStyle(
                          color: Colors.white.withOpacity(0.7),
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  '$remaining more people to unlock full access.',
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.6),
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          Text(
            'Help bring your city to life.',
            style: TextStyle(
              color: Colors.white.withOpacity(0.6),
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 12),
          _buildGradientButton(
            label: 'Get my referral code',
            onPressed: onContinue,
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              onPressed: () => Navigator.pop(context),
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.white.withOpacity(0.8),
                side: const BorderSide(color: Color(0xFF3A2F5C)),
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(28),
                ),
              ),
              child: const Text(
                'Back to Home',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
              ),
            ),
          ),
        ],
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
      child: Column(
        children: [
          const SizedBox(height: 8),
          const Text(
            "You're Already In.",
            style: TextStyle(
              color: Colors.white,
              fontSize: 30,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            "You're all set up.",
            style: TextStyle(
              color: Colors.white.withOpacity(0.7),
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 20),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFF141326),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: const Color(0xFF9D7BFF), width: 1.4),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFFB794F4).withOpacity(0.55),
                  blurRadius: 40,
                  spreadRadius: 1,
                  offset: const Offset(0, 12),
                ),
                BoxShadow(
                  color: const Color(0xFFEC4899).withOpacity(0.28),
                  blurRadius: 28,
                  spreadRadius: 1,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.location_on_outlined,
                      color: Color(0xFFB794F4),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        '$city, $state',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Image.asset(
                      'assets/icons/dating/flamehear.png',
                      height: 28,
                      width: 28,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'Dating + Recovery',
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.75),
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Text(
                  'Your referral code',
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.75),
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFF1B1833),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFF2E2A4A)),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          referralCode,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 2,
                          ),
                        ),
                      ),
                      TextButton.icon(
                        onPressed: () => _copyCode(context),
                        style: TextButton.styleFrom(
                          foregroundColor: const Color(0xFFB794F4),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                            side: const BorderSide(color: Color(0xFF3A2F5C)),
                          ),
                        ),
                        icon: const Icon(Icons.copy, size: 16),
                        label: const Text('Copy'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                const Text(
                  "What's next?",
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  "We'll notify you as soon as dating unlocks in your city.",
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.7),
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              onPressed: () => Navigator.pop(context),
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.white.withOpacity(0.8),
                side: const BorderSide(color: Color(0xFF3A2F5C)),
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(28),
                ),
              ),
              child: const Text(
                'Back to Home',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
              ),
            ),
          ),
        ],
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
Widget _buildGradientButton({required String label, VoidCallback? onPressed}) {
  return GestureDetector(
    onTap: onPressed,
    child: Container(
      padding: const EdgeInsets.symmetric(vertical: 16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF6366f1), Color(0xFFec4899)],
        ),
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF6366f1).withOpacity(0.35),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Center(
        child: Text(
          label,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w600,
            fontSize: 16,
          ),
        ),
      ),
    ),
  );
}

Widget _buildCard({required Widget child}) {
  return Container(
    width: double.infinity,
    padding: const EdgeInsets.all(24),
    decoration: BoxDecoration(
      color: const Color(0xFF0f0f23),
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: const Color(0xFF3A2F5C), width: 1.2),
    ),
    child: child,
  );
}
