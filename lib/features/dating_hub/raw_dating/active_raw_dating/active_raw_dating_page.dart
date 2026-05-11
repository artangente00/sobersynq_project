import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as path;
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/theme/app_theme.dart';
import '../services/raw_dating_service.dart';

class ActiveRawDatingPage extends StatefulWidget {
  const ActiveRawDatingPage({super.key, this.city, this.state});

  final String? city;
  final String? state;

  @override
  State<ActiveRawDatingPage> createState() => _ActiveRawDatingPageState();
}

class _ActiveRawDatingPageState extends State<ActiveRawDatingPage>
    with SingleTickerProviderStateMixin {
  static const String _consentQuestionsAsset =
      'lib/features/dating_hub/raw_dating/active_raw_dating/consent_questions.json';
  static const Color _red = Color(0xFFDC2626);
  static const Color _blue = Color(0xFF3B82F6);
  static const Color _redSoft = Color(0xFFFCA5A5);
  static const Color _redDark = Color(0xFF7F1D1D);
  static const Color _surface = Color(0xFF151113);
  static const Color _surfaceRaised = Color(0xFF23181A);
  static const Color _surfaceBorder = Color(0xFF4C1D1D);
  static const Color _green = Color(0xFF4ADE80);
  static const Color _amber = Color(0xFFF59E0B);
  static const Color _neutral = Color(0xFFCBD5E1);
  static const List<String> _tabs = <String>[
    'Profiles',
    'GPS Map',
    'Photos',
    'Consent',
    'Chat',
  ];
  static const List<String> _consentOptions = <String>[
    'Into It',
    'Curious',
    'Not For Me',
  ];

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final RawDatingService _service = RawDatingService();
  final ImagePicker _picker = ImagePicker();
  final Map<String, _RawUserSummary> _userSummaries =
      <String, _RawUserSummary>{};

  late final TabController _tabController;
  GoogleMapController? _mapController;

  List<_ConsentQuestion> _consentQuestions = const <_ConsentQuestion>[];
  List<_RawProfileData> _profiles = const <_RawProfileData>[];
  List<String> _publicPhotos = const <String>[];
  List<String> _privatePhotos = const <String>[];
  List<Map<String, dynamic>> _photoRequests = const <Map<String, dynamic>>[];
  List<Map<String, dynamic>> _grantedAccess = const <Map<String, dynamic>>[];
  Map<String, String> _consentAnswers = <String, String>{};
  List<Map<String, dynamic>> _receivedPhotoAccess = const <Map<String, dynamic>>[];

  bool _isLoading = true;
  bool _isRefreshing = false;
  bool _isSavingConsent = false;
  bool _isUploadingPhoto = false;
  int _consentDisplayCount = 50;
  bool _isRequestingPhotos = false;
  bool _isPremium = false;
  bool _showMapView = true;
  String? _loadError;
  String _locationStatus = 'Checking location access...';
  String _state = '';
  String _city = '';
  RawMapVisibility _mapVisibility = RawMapVisibility.visible;
  LatLng? _currentLatLng;
  _RawProfileData? _selectedProfile;
  _RawUserSummary? _viewerSummary;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: _tabs.length, vsync: this)
      ..addListener(() {
        if (mounted) {
          setState(() {});
        }
      });
    unawaited(_bootstrap());
  }

  @override
  void dispose() {
    _tabController.dispose();
    _mapController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: <Widget>[
            _buildHeader(),
            _buildTabs(),
            Expanded(
              child: _isLoading
                  ? _buildLoadingState()
                  : _loadError != null
                  ? _buildErrorState(_loadError!)
                  : TabBarView(
                      controller: _tabController,
                      children: <Widget>[
                        _buildProfilesTab(),
                        _buildGpsMapTab(),
                        _buildPhotosTab(),
                        _buildConsentTab(),
                        _buildChatTab(),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _bootstrap({bool syncLocation = true}) async {
    if (mounted) {
      setState(() {
        _isLoading = true;
        _loadError = null;
      });
    }

    try {
      await Future.wait<void>(<Future<void>>[
        _loadConsentQuestions(),
        _loadWaitlistAndProfiles(syncLocation: syncLocation),
      ]);
      if (!mounted) {
        return;
      }
      setState(() {
        _isLoading = false;
      });
    } catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _isLoading = false;
        _loadError = error.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  Future<void> _refreshPage({bool syncLocation = true}) async {
    if (mounted) {
      setState(() => _isRefreshing = true);
    }

    try {
      await _loadWaitlistAndProfiles(syncLocation: syncLocation);
    } catch (error) {
      _showSnack(
        error.toString().replaceFirst('Exception: ', ''),
        isError: true,
      );
    } finally {
      if (mounted) {
        setState(() => _isRefreshing = false);
      }
    }
  }

  Future<void> _loadConsentQuestions() async {
    if (_consentQuestions.isNotEmpty) {
      return;
    }

    final raw = await rootBundle.loadString(_consentQuestionsAsset);
    final decoded = jsonDecode(raw) as List<dynamic>;
    _consentQuestions = decoded
        .map(
          (dynamic item) =>
              _ConsentQuestion.fromJson(item as Map<String, dynamic>),
        )
        .toList();
  }

  Future<void> _loadWaitlistAndProfiles({required bool syncLocation}) async {
    final currentUser = _auth.currentUser;
    if (currentUser == null) {
      throw Exception('Please sign in to use RAW Recovery.');
    }

    final waitlistRef = _firestore
        .collection('dating_waitlist_raw_dating')
        .doc(currentUser.uid);
    final waitlistSnapshot = await waitlistRef.get();
    if (!waitlistSnapshot.exists) {
      throw Exception('Complete RAW Recovery onboarding first.');
    }

    final waitlistData = waitlistSnapshot.data() ?? <String, dynamic>{};
    final viewerUserSnapshot = await _firestore
        .collection('users')
        .doc(currentUser.uid)
        .get();
    final viewerUserData = viewerUserSnapshot.data() ?? <String, dynamic>{};

    // Check premium status from users table
    final userTier = viewerUserData['tier']?.toString() ?? 'free';
    _isPremium = userTier != 'free' && userTier.isNotEmpty;

    _viewerSummary = _buildUserSummary(
      uid: currentUser.uid,
      userData: viewerUserData,
      waitlistData: waitlistData,
    );
    _userSummaries[currentUser.uid] = _viewerSummary!;

    _state = widget.state ?? waitlistData['state']?.toString() ?? '';
    _city = widget.city ?? waitlistData['city']?.toString() ?? '';
    _mapVisibility = RawMapVisibilityX.fromStorageValue(
      waitlistData['map_visibility']?.toString(),
    );
    _consentAnswers = _parseConsentAnswers(waitlistData['consent_answers']);
    _publicPhotos = _parseStringList(waitlistData['public_photos']);
    _privatePhotos = _parseStringList(waitlistData['private_photos']);
    _photoRequests = _parseDynamicMaps(waitlistData['photo_requests']);
    _grantedAccess = _parseDynamicMaps(waitlistData['photo_access_granted']);
    _receivedPhotoAccess = _parseDynamicMaps(waitlistData['received_photo_access']);

    // Populate Dick Data from onboarding answers
    _dickDataEntries = _buildDickDataFromAnswers(waitlistData['answers']);

    final storedCoordinates = _parseLatLng(waitlistData['coordinates']);
    if (storedCoordinates != null) {
      _currentLatLng = storedCoordinates;
      _locationStatus = 'Using your last saved location.';
    }

    if (syncLocation) {
      await _syncCurrentLocation();
    }

    if (_state.isEmpty || _city.isEmpty) {
      throw Exception('Location data is missing from your onboarding answers.');
    }

    final nearbyQuery = await _firestore
        .collection('dating_waitlist_raw_dating')
        .where('state', isEqualTo: _state)
        .where('city', isEqualTo: _city)
        .get();

    final myAnswers = _parseAnswerMap(waitlistData['answers']);
    final List<_RawProfileData> profiles = <_RawProfileData>[];

    for (final QueryDocumentSnapshot<Map<String, dynamic>> doc
        in nearbyQuery.docs) {
      if (doc.id == currentUser.uid) {
        continue;
      }

      final otherWaitlistData = doc.data();
      final userSnapshot = await _firestore
          .collection('users')
          .doc(doc.id)
          .get();
      final userData = userSnapshot.data() ?? <String, dynamic>{};
      final summary = _buildUserSummary(
        uid: doc.id,
        userData: userData,
        waitlistData: otherWaitlistData,
      );
      _userSummaries[doc.id] = summary;
      profiles.add(
        _buildProfile(
          summary: summary,
          myAnswers: myAnswers,
          otherWaitlistData: otherWaitlistData,
        ),
      );
    }

    profiles.sort(
      (_RawProfileData a, _RawProfileData b) =>
          b.matchRating.compareTo(a.matchRating),
    );

    await _service.saveMatchedUsers(
      profiles
          .where((_RawProfileData profile) => profile.matchRating >= 70)
          .map(
            (_RawProfileData profile) => <String, dynamic>{
              'userId': profile.uid,
              'match_rating': profile.matchRating,
              'match_description': profile.matchDescription,
              'why_you_match': profile.similarAnswers,
            },
          )
          .toList(),
    );

    if (!mounted) {
      return;
    }

    final selectedUid = _selectedProfile?.uid;

    setState(() {
      _profiles = profiles;
      _selectedProfile = profiles.firstWhereOrNull(
        (_RawProfileData item) => item.uid == selectedUid,
      );
    });
  }

  Future<void> _syncCurrentLocation() async {
    try {
      final enabled = await Geolocator.isLocationServiceEnabled();
      if (!enabled) {
        _locationStatus =
            'Turn on location services to use the map accurately.';
        return;
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        _locationStatus =
            'Location permission is off. Distance will use your last saved pin.';
        return;
      }

      final position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );
      final latLng = LatLng(position.latitude, position.longitude);
      _currentLatLng = latLng;
      _locationStatus = 'Live location synced just now.';
      await _service.updateCoordinates(
        GeoPoint(position.latitude, position.longitude),
      );

      if (_mapController != null) {
        unawaited(
          _mapController!.animateCamera(CameraUpdate.newLatLngZoom(latLng, 12)),
        );
      }
    } catch (_) {
      _locationStatus = 'Unable to refresh your location right now.';
    }
  }

  _RawProfileData _buildProfile({
    required _RawUserSummary summary,
    required Map<String, _RawAnswerRecord> myAnswers,
    required Map<String, dynamic> otherWaitlistData,
  }) {
    final otherAnswers = _parseAnswerMap(otherWaitlistData['answers']);
    final totalQuestions = myAnswers.length;
    var matchedCount = 0;
    final List<String> similar = <String>[];
    final List<String> different = <String>[];

    for (final MapEntry<String, _RawAnswerRecord> entry in myAnswers.entries) {
      final other = otherAnswers[entry.key];
      if (other == null || other.answers.isEmpty) {
        different.add(
          '${entry.value.label}: you answered ${entry.value.displayValue}, and ${summary.firstName} has not shared this yet.',
        );
        continue;
      }

      final overlap = entry.value.answers
          .where((String answer) => other.answers.contains(answer))
          .toList();

      if (overlap.isNotEmpty) {
        matchedCount += 1;
        similar.add('${entry.value.label}: ${overlap.join(', ')}');
      } else {
        different.add(
          '${entry.value.label}: you said ${entry.value.displayValue}; ${summary.firstName} said ${other.displayValue}.',
        );
      }
    }

    final matchRating = totalQuestions == 0
        ? 0
        : ((matchedCount / totalQuestions) * 100).round();
    final coordinates = _parseLatLng(otherWaitlistData['coordinates']);
    final distanceKm = _distanceInKm(from: _currentLatLng, to: coordinates);
    final headline = _buildProfileHeadline(otherAnswers);

    final otherPublicPhotos = _parseStringList(
      otherWaitlistData['public_photos'],
    );

    return _RawProfileData(
      uid: summary.uid,
      firstName: summary.firstName,
      fullName: summary.fullName,
      ageLabel: summary.ageLabel,
      headline: headline,
      image: otherPublicPhotos.isNotEmpty ? otherPublicPhotos.first : '',
      matchRating: matchRating,
      matchDescription: _describeMatch(matchRating),
      answers: otherAnswers.values
          .map(
            (_RawAnswerRecord answer) => _RawAnswerDisplay(
              label: answer.label,
              value: answer.displayValue,
            ),
          )
          .toList(),
      similarAnswers: similar,
      differentAnswers: different,
      privatePhotoCount: _parseStringList(
        otherWaitlistData['private_photos'],
      ).length,
      publicPhotoCount: otherPublicPhotos.length,
      publicPhotos: otherPublicPhotos,
      mapVisibility: RawMapVisibilityX.fromStorageValue(
        otherWaitlistData['map_visibility']?.toString(),
      ),
      coordinates: coordinates,
      distanceKm: distanceKm,
    );
  }

  _RawUserSummary _buildUserSummary({
    required String uid,
    required Map<String, dynamic> userData,
    required Map<String, dynamic> waitlistData,
  }) {
    final fullName = userData['fullName']?.toString().trim().isNotEmpty == true
        ? userData['fullName'].toString().trim()
        : [
            userData['firstName']?.toString().trim(),
            userData['lastName']?.toString().trim(),
          ].where((String? part) => (part ?? '').isNotEmpty).join(' ');

    final resolvedFullName = fullName.isNotEmpty ? fullName : 'Anonymous User';
    final firstName = resolvedFullName.split(' ').first;

    return _RawUserSummary(
      uid: uid,
      firstName: firstName,
      fullName: resolvedFullName,
      ageLabel: _resolveAgeLabel(userData, waitlistData),
    );
  }

  String _resolveAgeLabel(
    Map<String, dynamic> userData,
    Map<String, dynamic> waitlistData,
  ) {
    int? resolve(dynamic value) {
      if (value is num) {
        return value.toInt();
      }
      return int.tryParse(value?.toString() ?? '');
    }

    final directAge = resolve(userData['age']) ?? resolve(waitlistData['age']);
    if (directAge != null && directAge > 0) {
      return '$directAge';
    }

    final birthYear =
        resolve(userData['yearOfBirth']) ??
        resolve(userData['birthYear']) ??
        resolve(waitlistData['yearOfBirth']) ??
        resolve(waitlistData['birthYear']);
    if (birthYear != null && birthYear > 1900) {
      final age = DateTime.now().year - birthYear;
      if (age > 0 && age < 110) {
        return '$age';
      }
    }

    final dobRaw =
        userData['dateOfBirth'] ??
        userData['dob'] ??
        waitlistData['dateOfBirth'] ??
        waitlistData['dob'];
    if (dobRaw is Timestamp) {
      return '${_calculateAge(dobRaw.toDate())}';
    }
    final parsedDob = DateTime.tryParse(dobRaw?.toString() ?? '');
    if (parsedDob != null) {
      return '${_calculateAge(parsedDob)}';
    }

    return '--';
  }

  int _calculateAge(DateTime birthDate) {
    final now = DateTime.now();
    var age = now.year - birthDate.year;
    final beforeBirthday =
        now.month < birthDate.month ||
        (now.month == birthDate.month && now.day < birthDate.day);
    if (beforeBirthday) {
      age -= 1;
    }
    return age;
  }

  Map<String, _RawAnswerRecord> _parseAnswerMap(dynamic raw) {
    final List<dynamic> list = raw as List<dynamic>? ?? const <dynamic>[];
    final Map<String, _RawAnswerRecord> parsed = <String, _RawAnswerRecord>{};

    for (final dynamic item in list) {
      final map = item as Map<String, dynamic>? ?? <String, dynamic>{};
      final id = map['questionId']?.toString() ?? '';
      if (id.isEmpty) {
        continue;
      }
      final label = map['display_name']?.toString().trim().isNotEmpty == true
          ? map['display_name'].toString()
          : map['question']?.toString() ?? id;
      final answers =
          (map['questionAnswers'] as List<dynamic>? ?? const <dynamic>[])
              .map((dynamic answer) => answer.toString())
              .where((String answer) => answer.trim().isNotEmpty)
              .toList();
      parsed[id] = _RawAnswerRecord(id: id, label: label, answers: answers);
    }

    return parsed;
  }

  Map<String, String> _parseConsentAnswers(dynamic raw) {
    final map = raw as Map<String, dynamic>? ?? <String, dynamic>{};
    return map.map(
      (String key, dynamic value) => MapEntry(key, value.toString()),
    );
  }

  List<String> _parseStringList(dynamic raw) {
    return (raw as List<dynamic>? ?? const <dynamic>[])
        .map((dynamic item) => item.toString())
        .where((String item) => item.trim().isNotEmpty)
        .toList();
  }

  List<Map<String, dynamic>> _parseDynamicMaps(dynamic raw) {
    return (raw as List<dynamic>? ?? const <dynamic>[])
        .map((dynamic item) => Map<String, dynamic>.from(item as Map))
        .toList();
  }

  List<MapEntry<String, String>> _buildDickDataFromAnswers(dynamic raw) {
    final answers = _parseAnswerMap(raw);
    // Map of onboarding question IDs to display labels for Dick Data
    const Map<String, String> dickKeys = <String, String>{
      'dick': 'Your Dick',
      'sexual_role': 'Sexual Role',
      'into': 'Into',
      'curious_about': 'Curious About',
      'hard_no': 'Hard No\'s',
    };
    final List<MapEntry<String, String>> entries = <MapEntry<String, String>>[];
    for (final MapEntry<String, String> key in dickKeys.entries) {
      final record = answers[key.key];
      if (record != null && record.answers.isNotEmpty) {
        entries.add(MapEntry(key.value, record.displayValue));
      }
    }
    if (entries.isEmpty) {
      entries.add(
        const MapEntry('Status', 'Complete onboarding to see your Dick Data'),
      );
    }
    return entries;
  }

  LatLng? _parseLatLng(dynamic raw) {
    if (raw is GeoPoint) {
      return LatLng(raw.latitude, raw.longitude);
    }
    final map = raw as Map<String, dynamic>?;
    final lat = (map?['latitude'] as num?)?.toDouble();
    final lng = (map?['longitude'] as num?)?.toDouble();
    if (lat == null || lng == null) {
      return null;
    }
    return LatLng(lat, lng);
  }

  double? _distanceInKm({required LatLng? from, required LatLng? to}) {
    if (from == null || to == null) {
      return null;
    }
    final meters = Geolocator.distanceBetween(
      from.latitude,
      from.longitude,
      to.latitude,
      to.longitude,
    );
    return meters / 1000;
  }

  String _buildProfileHeadline(Map<String, _RawAnswerRecord> answers) {
    final List<String> fragments = <String>[
      answers['looking_for']?.displayValue ?? '',
      answers['sexual_role']?.displayValue ?? '',
      answers['location']?.displayValue ?? '',
    ].where((String value) => value.isNotEmpty).toList();

    return fragments.isEmpty
        ? 'Direct, clear, and ready to connect.'
        : fragments.join(' • ');
  }

  String _describeMatch(int rating) {
    if (rating >= 96) {
      return 'Destined Connection';
    }
    if (rating >= 90) {
      return 'Rare Harmony';
    }
    if (rating >= 80) {
      return 'Deep Compatibility';
    }
    if (rating >= 70) {
      return 'Strong Alignment';
    }
    return 'Not Match';
  }

  Future<void> _updateVisibility(RawMapVisibility visibility) async {
    setState(() => _mapVisibility = visibility);
    await _service.updateMapVisibility(visibility);
    _showSnack('Map privacy updated.');
  }

  Future<void> _pickAndUploadPhoto({required bool isPrivate}) async {
    final user = _auth.currentUser;
    if (user == null) {
      _showSnack('Please sign in again before uploading.', isError: true);
      return;
    }

    // Show camera/gallery picker dialog
    final ImageSource? source = await showModalBottomSheet<ImageSource>(
      context: context,
      backgroundColor: _surfaceRaised,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (BuildContext ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Center(
                  child: Container(
                    width: 36,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.white24,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'Add Photo',
                  style: AppTheme.headingMedium.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 16),
                ListTile(
                  leading: const Icon(Icons.camera_alt_rounded,
                      color: _redSoft),
                  title: Text('Take a Photo',
                      style: AppTheme.bodyLarge
                          .copyWith(color: Colors.white)),
                  onTap: () =>
                      Navigator.of(ctx).pop(ImageSource.camera),
                ),
                ListTile(
                  leading: const Icon(Icons.photo_library_rounded,
                      color: _redSoft),
                  title: Text('Choose from Gallery',
                      style: AppTheme.bodyLarge
                          .copyWith(color: Colors.white)),
                  onTap: () =>
                      Navigator.of(ctx).pop(ImageSource.gallery),
                ),
              ],
            ),
          ),
        );
      },
    );

    if (source == null) {
      return;
    }

    final picked = await _picker.pickImage(
      source: source,
      imageQuality: 86,
    );
    if (picked == null) {
      return;
    }

    setState(() => _isUploadingPhoto = true);
    try {
      final bytes = await picked.readAsBytes();
      final fileName = kIsWeb ? picked.name : path.basename(picked.path);
      final safeFileName =
          fileName.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
      final storagePath =
          'dating_photos/raw_dating/${user.uid}/${DateTime.now().millisecondsSinceEpoch}_$safeFileName';
      final ref =
          FirebaseStorage.instance.ref().child(storagePath);
      final metadata =
          SettableMetadata(contentType: picked.mimeType ?? 'image/jpeg');
      await ref.putData(bytes, metadata);
      final downloadUrl = await ref.getDownloadURL();

      await _service.addPhoto(imageUrl: downloadUrl, isPrivate: isPrivate);
      await _refreshPage(syncLocation: false);
      _showSnack(isPrivate ? 'Private photo added.' : 'Public photo added.');
    } catch (error) {
      _showSnack(
        error.toString().replaceFirst('Exception: ', ''),
        isError: true,
      );
    } finally {
      if (mounted) {
        setState(() => _isUploadingPhoto = false);
      }
    }
  }

  Future<void> _requestPrivatePhotos(_RawProfileData profile) async {
    final controller = TextEditingController(
      text: 'Clear on consent, safe sex, and hard no\'s. Mind sharing access?',
    );

    final shouldSend =
        await showDialog<bool>(
          context: context,
          builder: (BuildContext context) {
            return AlertDialog(
              backgroundColor: _surfaceRaised,
              title: Text(
                'Request Private Photos',
                style: AppTheme.bodyLarge.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                ),
              ),
              content: TextField(
                controller: controller,
                maxLines: 4,
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  hintText: 'Add a short note',
                  hintStyle: TextStyle(
                    color: Colors.white.withValues(alpha: 0.4),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderSide: BorderSide(color: _surfaceBorder),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderSide: BorderSide(color: _red),
                  ),
                ),
              ),
              actions: <Widget>[
                TextButton(
                  onPressed: () => Navigator.of(context).pop(false),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: () => Navigator.of(context).pop(true),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _red,
                    foregroundColor: Colors.white,
                  ),
                  child: const Text('Send Request'),
                ),
              ],
            );
          },
        ) ??
        false;

    final message = controller.text.trim();
    controller.dispose();

    if (!shouldSend) {
      return;
    }

    setState(() => _isRequestingPhotos = true);
    try {
      await _service.requestPrivatePhotos(
        targetUserId: profile.uid,
        requesterName:
            _viewerSummary?.firstName ??
            _auth.currentUser?.displayName?.split(' ').first ??
            'Someone',
        message: message,
      );
      _showSnack('Photo request sent to ${profile.firstName}.');
    } catch (error) {
      _showSnack(
        error.toString().replaceFirst('Exception: ', ''),
        isError: true,
      );
    } finally {
      if (mounted) {
        setState(() => _isRequestingPhotos = false);
      }
    }
  }

  Future<void> _approvePhotoRequest(Map<String, dynamic> request) async {
    final uid = request['uid']?.toString() ?? '';
    if (uid.isEmpty) {
      return;
    }

    final existing = List<Map<String, dynamic>>.from(_grantedAccess);
    existing.removeWhere((Map<String, dynamic> item) => item['uid'] == uid);
    existing.add(<String, dynamic>{'uid': uid, 'grantedAt': Timestamp.now()});

    final updatedRequests = List<Map<String, dynamic>>.from(_photoRequests)
      ..removeWhere((Map<String, dynamic> item) => item['uid'] == uid);

    await _service.saveGrantedAccess(existing);
    await _service.savePhotoRequests(updatedRequests);

    if (!mounted) {
      return;
    }

    setState(() {
      _grantedAccess = existing;
      _photoRequests = updatedRequests;
    });
    _showSnack('Private photo access approved.');
  }

  Future<void> _denyPhotoRequest(Map<String, dynamic> request) async {
    final uid = request['uid']?.toString() ?? '';
    final updatedRequests = List<Map<String, dynamic>>.from(_photoRequests)
      ..removeWhere((Map<String, dynamic> item) => item['uid'] == uid);
    await _service.savePhotoRequests(updatedRequests);

    if (!mounted) {
      return;
    }
    setState(() => _photoRequests = updatedRequests);
    _showSnack('Photo request denied.');
  }

  Future<void> _revokeAccess(Map<String, dynamic> granted) async {
    final uid = granted['uid']?.toString() ?? '';
    final updated = List<Map<String, dynamic>>.from(_grantedAccess)
      ..removeWhere((Map<String, dynamic> item) => item['uid'] == uid);
    await _service.saveGrantedAccess(updated);
    if (!mounted) {
      return;
    }
    setState(() => _grantedAccess = updated);
    _showSnack('Private photo access revoked.');
  }

  Future<void> _saveConsentAnswers() async {
    setState(() => _isSavingConsent = true);
    try {
      await _service.saveConsentAnswers(_consentAnswers);
      _showSnack('Consent preferences saved.');
    } catch (error) {
      _showSnack(
        error.toString().replaceFirst('Exception: ', ''),
        isError: true,
      );
    } finally {
      if (mounted) {
        setState(() => _isSavingConsent = false);
      }
    }
  }

  Widget _buildHeader() {
    final location = <String>[
      if (_city.isNotEmpty) _city,
      if (_state.isNotEmpty) _state,
    ].join(', ');

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[
            Color(0xFF450A0A),
            Color(0xFF991B1B),
            Color(0xFFEF4444),
          ],
        ),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: _red.withValues(alpha: 0.26),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: const Icon(
                  Icons.local_fire_department_rounded,
                  color: Colors.white,
                  size: 28,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      'RAW Recovery',
                      style: AppTheme.headingMedium.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Clear intent, explicit consent, direct chemistry.',
                      style: AppTheme.bodyMedium.copyWith(
                        color: Colors.white.withValues(alpha: 0.78),
                      ),
                    ),
                  ],
                ),
              ),
              if (_isRefreshing)
                const SizedBox(
                  height: 20,
                  width: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.2,
                    valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: <Widget>[
              _buildHeaderChip(
                Icons.place_rounded,
                location.isEmpty ? 'Nearby' : location,
              ),
              _buildHeaderChip(Icons.verified_user_rounded, 'Consent-first'),
              _buildHeaderChip(
                Icons.visibility_rounded,
                _mapVisibilityLabel(_mapVisibility),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildHeaderChip(IconData icon, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(icon, size: 15, color: Colors.white),
          const SizedBox(width: 8),
          Text(
            label,
            style: AppTheme.caption.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTabs() {
    return Container(
      color: _surface,
      child: TabBar(
        controller: _tabController,
        isScrollable: true,
        padding: EdgeInsets.zero,
        tabAlignment: TabAlignment.start,
        labelColor: Colors.white,
        unselectedLabelColor: Colors.white.withValues(alpha: 0.6),
        indicatorColor: _redSoft,
        indicatorWeight: 3,
        tabs: _tabs.map((String tab) => Tab(text: tab)).toList(),
      ),
    );
  }

  Widget _buildLoadingState() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          const SizedBox(
            height: 26,
            width: 26,
            child: CircularProgressIndicator(
              strokeWidth: 2.2,
              valueColor: AlwaysStoppedAnimation<Color>(_red),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            'Loading RAW Recovery...',
            style: AppTheme.bodyMedium.copyWith(color: Colors.white70),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorState(String message) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            color: _surface,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: _surfaceBorder),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              const Icon(
                Icons.error_outline_rounded,
                color: _redSoft,
                size: 30,
              ),
              const SizedBox(height: 12),
              Text(
                message,
                textAlign: TextAlign.center,
                style: AppTheme.bodyMedium.copyWith(color: Colors.white),
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: _bootstrap,
                style: ElevatedButton.styleFrom(
                  backgroundColor: _red,
                  foregroundColor: Colors.white,
                ),
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildProfilesTab() {
    if (_selectedProfile != null) {
      return _buildProfileDetail(_selectedProfile!);
    }

    if (_profiles.isEmpty) {
      return _buildEmptyCard(
        title: 'No nearby profiles yet',
        description:
            'Once someone nearby joins RAW Recovery in your city, they will appear here.',
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 80),
      itemCount: _profiles.length,
      separatorBuilder: (_, __) => const SizedBox(height: 14),
      itemBuilder: (BuildContext context, int index) {
        final profile = _profiles[index];
        return GestureDetector(
          onTap: () => setState(() => _selectedProfile = profile),
          child: _RawDatingProfileCard(profile: profile),
        );
      },
    );
  }

  Widget _buildProfileDetail(_RawProfileData profile) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 80),
      children: <Widget>[
        Align(
          alignment: Alignment.centerLeft,
          child: IconButton(
            onPressed: () => setState(() => _selectedProfile = null),
            icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(),
          ),
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: <Color>[Color(0x66DC2626), Color(0x337F1D1D)],
            ),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: _surfaceBorder),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                '${profile.fullName}, ${profile.ageLabel}',
                style: AppTheme.headingMedium.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                profile.headline,
                style: AppTheme.bodyMedium.copyWith(
                  color: Colors.white.withValues(alpha: 0.78),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: <Widget>[
                  const Icon(
                    Icons.local_fire_department_rounded,
                    color: _redSoft,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Consent Compatibility: ${profile.matchRating}%',
                      style: AppTheme.bodyLarge.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                profile.matchDescription,
                style: AppTheme.bodyMedium.copyWith(
                  color: _redSoft,
                  fontWeight: FontWeight.w700,
                ),
              ),
              if (profile.distanceKm != null) ...<Widget>[
                const SizedBox(height: 8),
                Text(
                  '${profile.distanceKm!.toStringAsFixed(1)} km away',
                  style: AppTheme.caption.copyWith(
                    color: Colors.white.withValues(alpha: 0.72),
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 18),
        _buildSectionCard(
          title: 'What ${profile.firstName} is Into',
          icon: Icons.checklist_rounded,
          child: Column(
            children: profile.answers
                .map(
                  (_RawAnswerDisplay answer) => Container(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    decoration: BoxDecoration(
                      border: Border(
                        bottom: BorderSide(
                          color: Colors.white.withValues(alpha: 0.08),
                        ),
                      ),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Expanded(
                          child: Text(
                            _titleCase(answer.label),
                            style: AppTheme.bodyMedium.copyWith(
                              color: Colors.white.withValues(alpha: 0.56),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            answer.value,
                            textAlign: TextAlign.right,
                            style: AppTheme.bodyMedium.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                )
                .toList(),
          ),
        ),
        const SizedBox(height: 18),
        _buildSectionCard(
          title: 'Consent Compatibility',
          icon: Icons.local_fire_department_rounded,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  const Icon(
                    Icons.check_circle_rounded,
                    color: _green,
                    size: 18,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'High Match',
                    style: AppTheme.bodyMedium.copyWith(
                      color: _green,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              ..._buildBulletList(
                profile.similarAnswers.isEmpty
                    ? <String>['No strong overlaps surfaced yet.']
                    : profile.similarAnswers,
                bulletColor: _green,
              ),
              const SizedBox(height: 16),
              Row(
                children: <Widget>[
                  const Icon(
                    Icons.warning_amber_rounded,
                    color: _amber,
                    size: 18,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Discuss First',
                    style: AppTheme.bodyMedium.copyWith(
                      color: _redSoft,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              ..._buildBulletList(
                profile.differentAnswers.isEmpty
                    ? <String>['No friction points detected yet.']
                    : profile.differentAnswers,
                bulletColor: _amber,
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _isRequestingPhotos
                      ? null
                      : () => _requestPrivatePhotos(profile),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _red,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                    ),
                  ),
                  child: _isRequestingPhotos
                      ? const SizedBox(
                          height: 18,
                          width: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor:
                                AlwaysStoppedAnimation<Color>(Colors.white),
                          ),
                        )
                      : Text(
                          'Request His Private Photos (${profile.privatePhotoCount})',
                          style:
                              const TextStyle(fontWeight: FontWeight.w700),
                        ),
                ),
              ),
            ],
          ),
        ),
        if (profile.publicPhotos.isNotEmpty) ...<Widget>[
          const SizedBox(height: 18),
          _buildSectionCard(
            title: 'Public Photos',
            icon: Icons.photo_library_rounded,
            child: GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                crossAxisSpacing: 8,
                mainAxisSpacing: 8,
              ),
              itemCount: profile.publicPhotos.length,
              itemBuilder: (BuildContext context, int index) {
                return ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: Image.network(
                    profile.publicPhotos[index],
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Container(
                      color: _surfaceRaised,
                      child: const Icon(
                        Icons.broken_image_rounded,
                        color: _redSoft,
                      ),
                    ),
                    loadingBuilder:
                        (_, Widget child, ImageChunkEvent? progress) {
                      if (progress == null) return child;
                      return Container(
                        color: _surfaceRaised,
                        alignment: Alignment.center,
                        child: const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor:
                                AlwaysStoppedAnimation<Color>(_redSoft),
                          ),
                        ),
                      );
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ],
    );
  }

  List<Widget> _buildBulletList(
    List<String> items, {
    required Color bulletColor,
  }) {
    return items
        .map(
          (String item) => Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Icon(Icons.circle, size: 8, color: bulletColor),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    item,
                    style: AppTheme.bodyMedium.copyWith(
                      color: Colors.white.withValues(alpha: 0.84),
                      height: 1.35,
                    ),
                  ),
                ),
              ],
            ),
          ),
        )
        .toList();
  }

  Widget _buildGpsMapTab() {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 80),
      children: <Widget>[
        _buildSectionCard(
          title: 'Premium GPS Map',
          icon: Icons.workspace_premium_rounded,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                'Find people close to you right now',
                style: AppTheme.bodyMedium.copyWith(
                  color: Colors.white.withValues(alpha: 0.74),
                ),
              ),
              const SizedBox(height: 16),
              Stack(
                children: <Widget>[
                  if (_showMapView) _buildMapCard() else _buildNearbyListCard(),
                  if (_isRefreshing)
                    Positioned.fill(
                      child: Container(
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.5),
                          borderRadius: BorderRadius.circular(22),
                        ),
                        alignment: Alignment.center,
                        child: const SizedBox(
                          height: 28,
                          width: 28,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.4,
                            valueColor:
                                AlwaysStoppedAnimation<Color>(_redSoft),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: <Widget>[
                  Expanded(
                    child: _buildToggleButton(
                      label: _showMapView ? 'List View' : 'Map View',
                      isSelected: true,
                      onTap: () => setState(() => _showMapView = !_showMapView),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _buildToggleButton(
                      label: 'Refresh',
                      isSelected: false,
                      isRefresh: true,
                      onTap: () => _refreshPage(syncLocation: true),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        _buildSectionCard(
          title: 'Privacy Settings',
          icon: Icons.privacy_tip_rounded,
          child: Column(
            children: <Widget>[
              _buildVisibilityOption(
                value: RawMapVisibility.visible,
                title: 'Visible',
                subtitle: 'Show me on map with distance',
              ),
              _buildVisibilityOption(
                value: RawMapVisibility.distanceOnly,
                title: 'Distance only',
                subtitle: 'Show distance but no map pin',
              ),
              _buildVisibilityOption(
                value: RawMapVisibility.invisible,
                title: 'Invisible',
                subtitle: 'I can see others, they cannot see me',
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildMapCard() {
    final markers = <Marker>{};

    if (_currentLatLng != null &&
        _mapVisibility != RawMapVisibility.invisible) {
      markers.add(
        Marker(
          markerId: const MarkerId('me'),
          position: _currentLatLng!,
          infoWindow: const InfoWindow(title: 'You'),
          icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueRed),
        ),
      );
    }

    for (final _RawProfileData profile in _profiles) {
      if (profile.coordinates == null ||
          profile.mapVisibility != RawMapVisibility.visible) {
        continue;
      }
      markers.add(
        Marker(
          markerId: MarkerId(profile.uid),
          position: profile.coordinates!,
          infoWindow: InfoWindow(
            title: profile.firstName,
            snippet: profile.distanceKm == null
                ? null
                : '${profile.distanceKm!.toStringAsFixed(1)} km away',
          ),
        ),
      );
    }

    final initialTarget =
        _currentLatLng ??
        _profiles
            .where((_RawProfileData item) => item.coordinates != null)
            .map((_RawProfileData item) => item.coordinates!)
            .firstOrNull ??
        const LatLng(34.0522, -118.2437);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Container(
          height: 300,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: _surfaceBorder),
            color: const Color(0xFF1A1A2E),
          ),
          clipBehavior: Clip.antiAlias,
          child: Stack(
            children: <Widget>[
              // Map background
              Positioned.fill(
                child: Image.network(
                  'https://tile.openstreetmap.org/11/'
                  '${_lngToTileX(initialTarget.longitude, 11)}/'
                  '${_latToTileY(initialTarget.latitude, 11)}.png',
                  fit: BoxFit.cover,
                  headers: const <String, String>{
                    'User-Agent': 'SoberSynqApp/1.0',
                  },
                  errorBuilder: (_, __, ___) => Container(
                    color: const Color(0xFF1A1A2E),
                    child: Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          Icon(
                            Icons.map_rounded,
                            color: _redSoft.withValues(alpha: 0.5),
                            size: 48,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Map tiles loading...',
                            style: AppTheme.bodyMedium.copyWith(
                              color: Colors.white.withValues(alpha: 0.5),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              // Dark overlay for contrast
              Positioned.fill(
                child: Container(color: Colors.black.withValues(alpha: 0.3)),
              ),
              // User pin (center)
              if (_currentLatLng != null &&
                  _mapVisibility != RawMapVisibility.invisible)
                Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: _red,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          'You',
                          style: AppTheme.caption.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const Icon(
                        Icons.location_on_rounded,
                        color: Color(0xFFDC2626),
                        size: 36,
                      ),
                    ],
                  ),
                ),
              // Nearby user pins scattered around
              ...markers
                  .where((Marker m) => m.markerId.value != 'me')
                  .toList()
                  .asMap()
                  .entries
                  .map((MapEntry<int, Marker> entry) {
                    final positions = <Alignment>[
                      const Alignment(-0.6, -0.5),
                      const Alignment(0.5, -0.3),
                      const Alignment(-0.3, 0.4),
                      const Alignment(0.6, 0.5),
                      const Alignment(0.2, -0.6),
                      const Alignment(-0.5, 0.1),
                    ];
                    final align = positions[entry.key % positions.length];
                    return Align(
                      alignment: align,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.7),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              entry.value.infoWindow.title ?? '',
                              style: AppTheme.caption.copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.w600,
                                fontSize: 10,
                              ),
                            ),
                          ),
                          const Icon(
                            Icons.location_on_rounded,
                            color: Color(0xFFFCA5A5),
                            size: 28,
                          ),
                        ],
                      ),
                    );
                  }),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Text(
          _locationStatus,
          style: AppTheme.caption.copyWith(
            color: Colors.white.withValues(alpha: 0.64),
          ),
        ),
      ],
    );
  }

  static int _lngToTileX(double lng, int zoom) {
    return ((lng + 180.0) / 360.0 * (1 << zoom)).floor();
  }

  static int _latToTileY(double lat, int zoom) {
    final latRad = lat * math.pi / 180.0;
    return ((1.0 -
                math.log(math.tan(latRad) + 1.0 / math.cos(latRad)) / math.pi) /
            2.0 *
            (1 << zoom))
        .floor();
  }

  Widget _buildNearbyListCard() {
    final visibleProfiles = _profiles
        .where(
          (_RawProfileData profile) =>
              profile.mapVisibility != RawMapVisibility.invisible,
        )
        .toList();

    if (visibleProfiles.isEmpty) {
      return _buildMutedNotice(
        'No nearby users are sharing map visibility right now.',
      );
    }

    return Column(
      children: visibleProfiles
          .map(
            (_RawProfileData profile) => InkWell(
              onTap: () => _showMapUserDetail(profile),
              borderRadius: BorderRadius.circular(18),
              child: Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: _surfaceRaised,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: _surfaceBorder),
                ),
                child: Column(
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        Container(
                          height: 46,
                          width: 46,
                          decoration: BoxDecoration(
                            color: _red.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            profile.firstName.characters.first.toUpperCase(),
                            style: AppTheme.bodyLarge.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(
                                '${profile.fullName}, ${profile.ageLabel}',
                                style: AppTheme.bodyLarge.copyWith(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                profile.distanceKm == null
                                    ? _mapVisibilityLabel(profile.mapVisibility)
                                    : '${profile.distanceKm!.toStringAsFixed(1)} km • ${_mapVisibilityLabel(profile.mapVisibility)}',
                                style: AppTheme.bodyMedium.copyWith(
                                  color: Colors.white.withValues(alpha: 0.68),
                                ),
                              ),
                            ],
                          ),
                        ),
                        Icon(
                          profile.mapVisibility == RawMapVisibility.visible
                              ? Icons.place_rounded
                              : Icons.social_distance_rounded,
                          color: _redSoft,
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: () {
                          Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => _RawChatDetailPage(
                                service: _service,
                                otherUid: profile.uid,
                                otherName: profile.fullName,
                                otherAgeLabel: profile.ageLabel,
                              ),
                            ),
                          );
                        },
                        icon: const Icon(Icons.chat_rounded, size: 18),
                        label: const Text('Message User'),
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(color: _red),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          )
          .toList(),
    );
  }

  void _showMapUserDetail(_RawProfileData profile) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: _surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (BuildContext ctx) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.white24,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: <Widget>[
                  Container(
                    height: 56,
                    width: 56,
                    decoration: BoxDecoration(
                      color: _red.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(18),
                    ),
                    alignment: Alignment.center,
                    child: profile.image.isNotEmpty
                        ? ClipRRect(
                            borderRadius: BorderRadius.circular(18),
                            child: Image.network(
                              profile.image,
                              height: 56,
                              width: 56,
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) => Text(
                                profile.firstName[0].toUpperCase(),
                                style: AppTheme.headingMedium.copyWith(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          )
                        : Text(
                            profile.firstName.isNotEmpty
                                ? profile.firstName[0].toUpperCase()
                                : '?',
                            style: AppTheme.headingMedium.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          '${profile.fullName}, ${profile.ageLabel}',
                          style: AppTheme.headingMedium.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          profile.headline,
                          style: AppTheme.bodyMedium.copyWith(
                            color: Colors.white.withValues(alpha: 0.72),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: <Widget>[
                  const Icon(Icons.local_fire_department_rounded,
                      color: _redSoft, size: 18),
                  const SizedBox(width: 8),
                  Text(
                    '${profile.matchRating}% ${profile.matchDescription}',
                    style: AppTheme.bodyMedium.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              if (profile.distanceKm != null) ...<Widget>[
                const SizedBox(height: 8),
                Row(
                  children: <Widget>[
                    const Icon(Icons.place_rounded,
                        color: _redSoft, size: 18),
                    const SizedBox(width: 8),
                    Text(
                      '${profile.distanceKm!.toStringAsFixed(1)} km away',
                      style: AppTheme.bodyMedium.copyWith(
                        color: Colors.white.withValues(alpha: 0.72),
                      ),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 8),
              Row(
                children: <Widget>[
                  const Icon(Icons.photo_library_rounded,
                      color: _redSoft, size: 18),
                  const SizedBox(width: 8),
                  Text(
                    '${profile.publicPhotoCount} public • ${profile.privatePhotoCount} private photos',
                    style: AppTheme.bodyMedium.copyWith(
                      color: Colors.white.withValues(alpha: 0.72),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              Row(
                children: <Widget>[
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () {
                        Navigator.of(ctx).pop();
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => _RawChatDetailPage(
                              service: _service,
                              otherUid: profile.uid,
                              otherName: profile.fullName,
                              otherAgeLabel: profile.ageLabel,
                            ),
                          ),
                        );
                      },
                      icon: const Icon(Icons.chat_rounded, size: 18),
                      label: const Text('Message User'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _red,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () {
                        Navigator.of(ctx).pop();
                        setState(() => _selectedProfile = profile);
                        _tabController.animateTo(0);
                      },
                      style: OutlinedButton.styleFrom(
                        side: BorderSide(color: _surfaceBorder),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      child: const Text('View Full Profile'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildVisibilityOption({
    required RawMapVisibility value,
    required String title,
    required String subtitle,
  }) {
    return RadioListTile<RawMapVisibility>(
      value: value,
      groupValue: _mapVisibility,
      activeColor: _redSoft,
      onChanged: (RawMapVisibility? next) {
        if (next == null) {
          return;
        }
        unawaited(_updateVisibility(next));
      },
      title: Text(
        title,
        style: AppTheme.bodyLarge.copyWith(
          color: Colors.white,
          fontWeight: FontWeight.w700,
        ),
      ),
      subtitle: Text(
        subtitle,
        style: AppTheme.bodyMedium.copyWith(
          color: Colors.white.withValues(alpha: 0.62),
        ),
      ),
    );
  }

  Widget _buildPhotosTab() {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 80),
      children: <Widget>[
        _buildPhotoSection(
          title: 'Public Photos (Visible To All)',
          description:
              'Share face pics or safe public shots that everyone can see.',
          photos: _publicPhotos,
          isPrivate: false,
        ),
        const SizedBox(height: 16),
        _buildPhotoSection(
          title: 'Private Photos (Explicit Content)',
          description:
              'Locked by default. Dick pics, nudes, action shots allowed. Matches must request access.',
          photos: _privatePhotos,
          isPrivate: true,
        ),
        const SizedBox(height: 16),
        _buildSectionCard(
          title: 'Photo Requests (${_photoRequests.length})',
          icon: Icons.mark_email_unread_rounded,
          child: _photoRequests.isEmpty
              ? _buildMutedNotice('No one has requested access yet.')
              : Column(
                  children: _photoRequests
                      .map(
                        (Map<String, dynamic> request) =>
                            _buildPhotoRequestRow(request),
                      )
                      .toList(),
                ),
        ),
        const SizedBox(height: 16),
        _buildSectionCard(
          title: 'Access Granted To (${_grantedAccess.length})',
          icon: Icons.lock_open_rounded,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                'Users who can see your private photos. You can revoke anytime.',
                style: AppTheme.bodyMedium.copyWith(
                  color: Colors.white.withValues(alpha: 0.68),
                ),
              ),
              const SizedBox(height: 16),
              if (_grantedAccess.isEmpty)
                _buildMutedNotice(
                  'No private photo access has been granted yet.',
                )
              else
                ..._grantedAccess
                    .map(
                      (Map<String, dynamic> granted) =>
                          _buildGrantedAccessRow(granted),
                    )
                    .toList(),
            ],
          ),
        ),
        const SizedBox(height: 16),
        _buildSectionCard(
          title: 'Users Who Shared Private Photos (${_receivedPhotoAccess.length})',
          icon: Icons.photo_library_rounded,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                'Users who have shared their private photos with you.',
                style: AppTheme.bodyMedium.copyWith(
                  color: Colors.white.withValues(alpha: 0.68),
                ),
              ),
              const SizedBox(height: 16),
              if (_receivedPhotoAccess.isEmpty)
                _buildMutedNotice(
                  'No one has shared private photo access with you yet.',
                )
              else
                ..._receivedPhotoAccess
                    .map(
                      (Map<String, dynamic> access) =>
                          _buildReceivedPhotoAccessRow(access),
                    )
                    .toList(),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildPhotoSection({
    required String title,
    required String description,
    required List<String> photos,
    required bool isPrivate,
  }) {
    return _buildSectionCard(
      title: title,
      icon: isPrivate ? Icons.lock_rounded : Icons.photo_library_rounded,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            description,
            style: AppTheme.bodyMedium.copyWith(
              color: Colors.white.withValues(alpha: 0.68),
            ),
          ),
          const SizedBox(height: 16),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: photos.length + 1,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 1,
            ),
            itemBuilder: (BuildContext context, int index) {
              if (index == photos.length) {
                return InkWell(
                  onTap: _isUploadingPhoto
                      ? null
                      : () => _pickAndUploadPhoto(isPrivate: isPrivate),
                  borderRadius: BorderRadius.circular(22),
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(color: _surfaceBorder),
                    ),
                    child: DottedBorderBox(
                      child: Center(
                        child: _isUploadingPhoto
                            ? const CircularProgressIndicator(
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  _redSoft,
                                ),
                              )
                            : const Icon(
                                Icons.add_rounded,
                                color: _redSoft,
                                size: 34,
                              ),
                      ),
                    ),
                  ),
                );
              }

              return GestureDetector(
                onTap: () => _showPhotoModal(photos[index]),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(22),
                  child: Container(
                    decoration: BoxDecoration(
                      color: _surfaceRaised,
                      border: Border.all(color: _surfaceBorder),
                    ),
                    child: Image.network(
                      photos[index],
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => Container(
                        color: _surfaceRaised,
                        alignment: Alignment.center,
                        child: const Icon(
                          Icons.broken_image_rounded,
                          color: _redSoft,
                        ),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  void _showPhotoModal(String imageUrl) {
    showDialog(
      context: context,
      builder: (BuildContext ctx) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.all(16),
        child: Stack(
          alignment: Alignment.topRight,
          children: <Widget>[
            ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: InteractiveViewer(
                child: Image.network(
                  imageUrl,
                  fit: BoxFit.contain,
                  errorBuilder: (_, __, ___) => Container(
                    height: 300,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: _surface,
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: const Icon(
                      Icons.broken_image_rounded,
                      color: _redSoft,
                      size: 48,
                    ),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(8),
              child: IconButton(
                onPressed: () => Navigator.pop(ctx),
                style: IconButton.styleFrom(
                  backgroundColor: Colors.black54,
                ),
                icon: const Icon(Icons.close_rounded, color: Colors.white),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPhotoRequestRow(Map<String, dynamic> request) {
    final uid = request['uid']?.toString() ?? '';
    final summary = _userSummaries[uid];
    final requestedName =
        summary?.firstName ?? request['requesterName']?.toString() ?? 'Someone';
    final requestedAge =
        summary?.ageLabel ??
        (request['age'] != null ? '${request['age']}' : '--');

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _surfaceRaised,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _surfaceBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            '$requestedName, $requestedAge wants to see your private photos',
            style: AppTheme.bodyLarge.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            request['message']?.toString().trim().isNotEmpty == true
                ? request['message'].toString()
                : 'No message added.',
            style: AppTheme.bodyMedium.copyWith(
              color: Colors.white.withValues(alpha: 0.72),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: <Widget>[
              Expanded(
                child: ElevatedButton(
                  onPressed: () => _approvePhotoRequest(request),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _green,
                    foregroundColor: Colors.black,
                  ),
                  child: const Text('Approve'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton(
                  onPressed: () => _denyPhotoRequest(request),
                  style: OutlinedButton.styleFrom(
                    side: BorderSide(color: _surfaceBorder),
                    foregroundColor: Colors.white,
                  ),
                  child: const Text('Deny'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildGrantedAccessRow(Map<String, dynamic> granted) {
    final uid = granted['uid']?.toString() ?? '';
    final summary = _userSummaries[uid];
    final name = summary?.fullName ?? 'User';
    final ageLabel = summary?.ageLabel ?? '--';
    final grantedAt = granted['grantedAt'] is Timestamp
        ? (granted['grantedAt'] as Timestamp).toDate()
        : DateTime.tryParse(granted['grantedAt']?.toString() ?? '');

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _surfaceRaised,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _surfaceBorder),
      ),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  '$name, $ageLabel',
                  style: AppTheme.bodyLarge.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  grantedAt == null
                      ? 'Granted recently'
                      : 'Granted ${_daysAgo(grantedAt)}',
                  style: AppTheme.bodyMedium.copyWith(
                    color: Colors.white.withValues(alpha: 0.62),
                  ),
                ),
              ],
            ),
          ),
          OutlinedButton(
            onPressed: () => _revokeAccess(granted),
            style: OutlinedButton.styleFrom(
              side: BorderSide(color: _surfaceBorder),
              foregroundColor: Colors.white,
            ),
            child: const Text('Revoke'),
          ),
          const SizedBox(width: 8),
          OutlinedButton(
            onPressed: () {
              if (uid.isEmpty) return;
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => _RawChatDetailPage(
                    service: _service,
                    otherUid: uid,
                    otherName: name,
                    otherAgeLabel: ageLabel,
                  ),
                ),
              );
            },
            style: OutlinedButton.styleFrom(
              side: const BorderSide(color: _red),
              foregroundColor: Colors.white,
            ),
            child: const Text('Message'),
          ),
        ],
      ),
    );
  }

  Widget _buildReceivedPhotoAccessRow(Map<String, dynamic> access) {
    final uid = access['uid']?.toString() ?? '';
    final summary = _userSummaries[uid];
    final name = summary?.fullName ?? 'User';
    final ageLabel = summary?.ageLabel ?? '--';
    final firstName = summary?.firstName ?? 'U';
    final grantedAt = access['grantedAt'] is Timestamp
        ? (access['grantedAt'] as Timestamp).toDate()
        : DateTime.tryParse(access['grantedAt']?.toString() ?? '');

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _surfaceRaised,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _surfaceBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                height: 42,
                width: 42,
                decoration: BoxDecoration(
                  color: _red.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(14),
                ),
                alignment: Alignment.center,
                child: Text(
                  firstName.isNotEmpty
                      ? firstName[0].toUpperCase()
                      : 'U',
                  style: AppTheme.bodyLarge.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      '$name, $ageLabel',
                      style: AppTheme.bodyLarge.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      grantedAt == null
                          ? 'Shared recently'
                          : 'Shared ${_daysAgo(grantedAt)}',
                      style: AppTheme.bodyMedium.copyWith(
                        color: Colors.white.withValues(alpha: 0.62),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: <Widget>[
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () {
                    if (uid.isEmpty) return;
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => _RawChatDetailPage(
                          service: _service,
                          otherUid: uid,
                          otherName: name,
                          otherAgeLabel: ageLabel,
                        ),
                      ),
                    );
                  },
                  icon: const Icon(Icons.chat_rounded, size: 18),
                  label: const Text('Message'),
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: _red),
                    foregroundColor: Colors.white,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _viewGrantedPhotos(uid, name),
                  icon: const Icon(Icons.photo_rounded, size: 18),
                  label: const Text('View Photos'),
                  style: OutlinedButton.styleFrom(
                    side: BorderSide(color: _surfaceBorder),
                    foregroundColor: Colors.white,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _viewGrantedPhotos(String otherUid, String otherName) async {
    try {
      final doc = await _firestore
          .collection('dating_waitlist_raw_dating')
          .doc(otherUid)
          .get();
      final data = doc.data() ?? <String, dynamic>{};
      final photos = _parseStringList(data['private_photos']);
      if (!mounted) return;
      if (photos.isEmpty) {
        _showSnack('$otherName hasn\'t uploaded private photos yet.');
        return;
      }
      showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        backgroundColor: _surface,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        builder: (BuildContext ctx) {
          return DraggableScrollableSheet(
            initialChildSize: 0.7,
            maxChildSize: 0.95,
            minChildSize: 0.4,
            expand: false,
            builder: (_, ScrollController scrollController) {
              return Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: <Widget>[
                    Center(
                      child: Container(
                        width: 36,
                        height: 4,
                        decoration: BoxDecoration(
                          color: Colors.white24,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      '$otherName\'s Private Photos',
                      style: AppTheme.headingMedium.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Expanded(
                      child: GridView.builder(
                        controller: scrollController,
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          crossAxisSpacing: 10,
                          mainAxisSpacing: 10,
                        ),
                        itemCount: photos.length,
                        itemBuilder:
                            (BuildContext context, int index) {
                          return ClipRRect(
                            borderRadius: BorderRadius.circular(18),
                            child: Image.network(
                              photos[index],
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) => Container(
                                color: _surfaceRaised,
                                child: const Icon(
                                  Icons.broken_image_rounded,
                                  color: _redSoft,
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              );
            },
          );
        },
      );
    } catch (error) {
      _showSnack('Unable to load photos.', isError: true);
    }
  }

  static const List<_ConsentQuestion> _dickDataQuestions = <_ConsentQuestion>[
    _ConsentQuestion(
      id: 'dick_size_talk',
      category: 'Dick Data',
      question: 'Size Talk',
    ),
    _ConsentQuestion(
      id: 'dick_pics',
      category: 'Dick Data',
      question: 'Dick Pics',
    ),
    _ConsentQuestion(
      id: 'dick_measuring',
      category: 'Dick Data',
      question: 'Live Measuring',
    ),
    _ConsentQuestion(
      id: 'dick_inspection',
      category: 'Dick Data',
      question: 'Hands-On Check',
    ),
    _ConsentQuestion(
      id: 'dick_size_play',
      category: 'Dick Data',
      question: 'Size Play',
    ),
  ];

  List<MapEntry<String, String>> _dickDataEntries =
      const <MapEntry<String, String>>[];

  Widget _buildConsentTab() {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 80),
      children: <Widget>[
        _buildSectionCard(
          title: 'Raw Recovery Consent Matrix',
          icon: Icons.fact_check_rounded,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                'Over 350+ questions mapped to your boundaries. Rate each experience so matches know where you stand before the first message.',
                style: AppTheme.bodyMedium.copyWith(
                  color: Colors.white.withValues(alpha: 0.72),
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 14,
                runSpacing: 10,
                children: <Widget>[
                  _buildLegendItem(
                    icon: Icons.check_circle_rounded,
                    color: _green,
                    label: 'Into It',
                  ),
                  _buildLegendItem(
                    icon: Icons.help_rounded,
                    color: _amber,
                    label: 'Curious',
                  ),
                  _buildLegendItem(
                    icon: Icons.remove_circle_outline_rounded,
                    color: _neutral,
                    label: 'Not for me',
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Table(
                columnWidths: const <int, TableColumnWidth>{
                  0: FlexColumnWidth(2.5),
                  1: FlexColumnWidth(1),
                  2: FlexColumnWidth(1),
                  3: FlexColumnWidth(1),
                },
                defaultVerticalAlignment: TableCellVerticalAlignment.middle,
                children: <TableRow>[
                  TableRow(
                    children: <Widget>[
                      _buildConsentHeaderCell('Experience'),
                      _buildConsentHeaderCell('✓'),
                      _buildConsentHeaderCell('?'),
                      _buildConsentHeaderCell('•'),
                    ],
                  ),
                  ..._consentQuestions
                      .take(_consentDisplayCount)
                      .map(
                        (_ConsentQuestion question) =>
                            _buildConsentRow(question),
                      )
                      .toList(),
                ],
              ),
              if (_consentDisplayCount < _consentQuestions.length) ...[
                const SizedBox(height: 14),
                Center(
                  child: Text(
                    'Showing $_consentDisplayCount of ${_consentQuestions.length}',
                    style: AppTheme.caption.copyWith(
                      color: Colors.white.withValues(alpha: 0.5),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton(
                    onPressed: () {
                      setState(() {
                        _consentDisplayCount = (_consentDisplayCount + 50)
                            .clamp(0, _consentQuestions.length);
                      });
                    },
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: _red),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(18),
                      ),
                    ),
                    child: const Text(
                      'Load More',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: (_isSavingConsent || _consentAnswers.length < _consentDisplayCount.clamp(0, _consentQuestions.length))
                      ? null
                      : _saveConsentAnswers,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _red,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                    ),
                  ),
                  child: _isSavingConsent
                      ? const SizedBox(
                          height: 18,
                          width: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor: AlwaysStoppedAnimation<Color>(
                              Colors.white,
                            ),
                          ),
                        )
                      : const Text(
                          'Save',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        _buildSectionCard(
          title: 'Dick Data Questions',
          icon: Icons.straighten_rounded,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              ..._dickDataEntries.map(
                (MapEntry<String, String> entry) => Container(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  decoration: BoxDecoration(
                    border: Border(
                      bottom: BorderSide(
                        color: _surfaceBorder.withValues(alpha: 0.7),
                      ),
                    ),
                  ),
                  child: Row(
                    children: <Widget>[
                      Expanded(
                        child: Text(
                          entry.key,
                          style: AppTheme.bodyMedium.copyWith(
                            color: Colors.white.withValues(alpha: 0.72),
                          ),
                        ),
                      ),
                      Expanded(
                        child: Text(
                          entry.value,
                          style: AppTheme.bodyMedium.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  TableRow _buildConsentRow(_ConsentQuestion question) {
    return TableRow(
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(color: _surfaceBorder.withValues(alpha: 0.7)),
        ),
      ),
      children: <Widget>[
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                question.question,
                style: AppTheme.bodyMedium.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                question.category,
                style: AppTheme.caption.copyWith(
                  color: _redSoft,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
        _buildConsentChoiceCell(
          questionId: question.id,
          option: _consentOptions[0],
          color: _green,
        ),
        _buildConsentChoiceCell(
          questionId: question.id,
          option: _consentOptions[1],
          color: _amber,
        ),
        _buildConsentChoiceCell(
          questionId: question.id,
          option: _consentOptions[2],
          color: _neutral,
        ),
      ],
    );
  }

  TableRow _buildDickDataRow(_ConsentQuestion question) {
    return TableRow(
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(color: _surfaceBorder.withValues(alpha: 0.7)),
        ),
      ),
      children: <Widget>[
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
          child: Text(
            question.question,
            style: AppTheme.bodyMedium.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        _buildConsentChoiceCell(
          questionId: question.id,
          option: _consentOptions[0],
          color: _green,
        ),
        _buildConsentChoiceCell(
          questionId: question.id,
          option: _consentOptions[1],
          color: _amber,
        ),
        _buildConsentChoiceCell(
          questionId: question.id,
          option: _consentOptions[2],
          color: _neutral,
        ),
      ],
    );
  }

  Widget _buildConsentHeaderCell(String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      decoration: BoxDecoration(
        color: _surfaceRaised,
        border: Border(bottom: BorderSide(color: _surfaceBorder)),
      ),
      child: Center(
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: AppTheme.bodyMedium.copyWith(
            color: Colors.white,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
    );
  }

  Widget _buildConsentChoiceCell({
    required String questionId,
    required String option,
    required Color color,
  }) {
    return Container(
      alignment: Alignment.center,
      child: Radio<String>(
        value: option,
        groupValue: _consentAnswers[questionId],
        activeColor: color,
        fillColor: MaterialStateProperty.resolveWith<Color?>((
          Set<MaterialState> states,
        ) {
          if (states.contains(MaterialState.selected)) {
            return color;
          }
          return Colors.white.withValues(alpha: 0.4);
        }),
        onChanged: (String? value) {
          if (value == null) {
            return;
          }
          setState(() => _consentAnswers[questionId] = value);
        },
      ),
    );
  }

  Widget _buildLegendItem({
    required IconData icon,
    required Color color,
    required String label,
  }) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Icon(icon, color: color, size: 18),
        const SizedBox(width: 8),
        Text(
          label,
          style: AppTheme.bodyMedium.copyWith(
            color: Colors.white.withValues(alpha: 0.84),
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }

  Widget _buildChatTab() {
    return StreamBuilder<List<RawDatingConversationPreview>>(
      stream: _service.streamThreads(),
      builder:
          (
            BuildContext context,
            AsyncSnapshot<List<RawDatingConversationPreview>> snapshot,
          ) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return _buildLoadingState();
            }
            if (snapshot.hasError) {
              return _buildEmptyCard(
                title: 'Chat unavailable',
                description: 'We could not load your message threads just now.',
              );
            }

            final threads =
                snapshot.data ?? const <RawDatingConversationPreview>[];

            if (threads.isEmpty) {
              return _buildEmptyCard(
                title: 'No chats yet',
                description:
                    'Once you start messaging someone in RAW Recovery, your conversations will show here.',
              );
            }

            final sorted = <RawDatingConversationPreview>[...threads]
              ..sort(
                (
                  RawDatingConversationPreview a,
                  RawDatingConversationPreview b,
                ) => b.updatedAt.compareTo(a.updatedAt),
              );

            return ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 80),
              itemCount: sorted.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (BuildContext context, int index) {
                final thread = sorted[index];
                final summary = _userSummaries[thread.otherUid];
                return _buildChatRow(
                  name: summary?.fullName ?? 'Raw Match',
                  age: summary?.ageLabel ?? '--',
                  firstName: summary?.firstName ?? 'R',
                  message: thread.latestMessage,
                  timeLabel: _timeAgo(thread.updatedAt),
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => _RawChatDetailPage(
                          service: _service,
                          otherUid: thread.otherUid,
                          otherName: summary?.fullName ?? 'Raw Match',
                          otherAgeLabel: summary?.ageLabel ?? '--',
                        ),
                      ),
                    );
                  },
                );
              },
            );
          },
    );
  }

  Widget _buildSectionCard({
    required String title,
    required IconData icon,
    required Widget child,
  }) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: _surfaceBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(icon, color: _redSoft, size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  title,
                  style: AppTheme.bodyLarge.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          child,
        ],
      ),
    );
  }

  Widget _buildEmptyCard({required String title, required String description}) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            color: _surface,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: _surfaceBorder),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              const Icon(Icons.forum_rounded, color: _redSoft, size: 28),
              const SizedBox(height: 12),
              Text(
                title,
                style: AppTheme.bodyLarge.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                description,
                textAlign: TextAlign.center,
                style: AppTheme.bodyMedium.copyWith(
                  color: Colors.white.withValues(alpha: 0.68),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildChatRow({
    required String name,
    required String age,
    required String firstName,
    required String message,
    required String timeLabel,
    required VoidCallback onTap,
    String image = '',
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(22),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: _surface,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: _surfaceBorder),
        ),
        child: Row(
          children: <Widget>[
            if (image.isNotEmpty)
              ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: SizedBox(
                  height: 52,
                  width: 52,
                  child: Image.network(
                    image,
                    height: 52,
                    width: 52,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) =>
                        _buildInitialAvatar(firstName),
                    loadingBuilder:
                        (_, Widget child, ImageChunkEvent? progress) {
                          if (progress == null) return child;
                          return Container(
                            height: 52,
                            width: 52,
                            decoration: BoxDecoration(
                              color: _surfaceRaised,
                              borderRadius: BorderRadius.circular(16),
                            ),
                            alignment: Alignment.center,
                            child: const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  _redSoft,
                                ),
                              ),
                            ),
                          );
                        },
                  ),
                ),
              )
            else
              _buildInitialAvatar(firstName),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTheme.bodyLarge.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    message,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTheme.bodyMedium.copyWith(
                      color: Colors.white.withValues(alpha: 0.62),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Text(
              timeLabel,
              style: AppTheme.caption.copyWith(
                color: _redSoft,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMutedNotice(String label) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _surfaceRaised,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _surfaceBorder),
      ),
      child: Text(
        label,
        style: AppTheme.bodyMedium.copyWith(
          color: Colors.white.withValues(alpha: 0.66),
        ),
      ),
    );
  }

  Widget _buildInitialAvatar(String firstName) {
    return Container(
      height: 52,
      width: 52,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        gradient: const LinearGradient(
          colors: <Color>[Color(0xFFEF4444), Color(0xFF7F1D1D)],
        ),
      ),
      alignment: Alignment.center,
      child: Text(
        firstName.isNotEmpty ? firstName.characters.first.toUpperCase() : 'R',
        style: AppTheme.bodyLarge.copyWith(
          color: Colors.white,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }

  Widget _buildToggleButton({
    required String label,
    required bool isSelected,
    required VoidCallback onTap,
    bool isRefresh = false,
  }) {
    final Color bg = isRefresh ? _blue : (isSelected ? _red : _surfaceRaised);
    final Color border = isRefresh
        ? _blue
        : (isSelected ? _redSoft : _surfaceBorder);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: border),
          ),
          child: Center(
            child: Text(
              label,
              style: AppTheme.bodyMedium.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
      ),
    );
  }

  String _titleCase(String input) {
    return input
        .replaceAll('_', ' ')
        .split(' ')
        .map(
          (String word) => word.isEmpty
              ? ''
              : '${word[0].toUpperCase()}${word.substring(1)}',
        )
        .join(' ');
  }

  String _mapVisibilityLabel(RawMapVisibility visibility) {
    switch (visibility) {
      case RawMapVisibility.visible:
        return 'Visible';
      case RawMapVisibility.distanceOnly:
        return 'Distance only';
      case RawMapVisibility.invisible:
        return 'Invisible';
    }
  }

  String _daysAgo(DateTime dateTime) {
    final days = DateTime.now().difference(dateTime).inDays;
    if (days <= 0) {
      return 'today';
    }
    if (days == 1) {
      return '1 day ago';
    }
    return '$days days ago';
  }

  String _timeAgo(DateTime dateTime) {
    final diff = DateTime.now().difference(dateTime);
    if (diff.inMinutes < 1) {
      return 'Now';
    }
    if (diff.inHours < 1) {
      return '${diff.inMinutes}m';
    }
    if (diff.inDays < 1) {
      return '${diff.inHours}h';
    }
    return '${diff.inDays}d';
  }

  void _showSnack(String message, {bool isError = false}) {
    if (!mounted) {
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.redAccent : _redDark,
      ),
    );
  }
}

class _RawChatDetailPage extends StatefulWidget {
  const _RawChatDetailPage({
    required this.service,
    required this.otherUid,
    required this.otherName,
    required this.otherAgeLabel,
  });

  final RawDatingService service;
  final String otherUid;
  final String otherName;
  final String otherAgeLabel;

  @override
  State<_RawChatDetailPage> createState() => _RawChatDetailPageState();
}

class _RawChatDetailPageState extends State<_RawChatDetailPage> {
  static const Color _red = Color(0xFFDC2626);
  static const Color _redSoft = Color(0xFFFCA5A5);
  static const Color _surface = Color(0xFF151113);
  static const Color _surfaceRaised = Color(0xFF23181A);
  static const Color _surfaceBorder = Color(0xFF4C1D1D);

  final TextEditingController _controller = TextEditingController();
  bool _isSending = false;
  bool _showOptions = false;

  String get _currentUid => FirebaseAuth.instance.currentUser?.uid ?? '';

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final threadId = widget.service.buildThreadId(_currentUid, widget.otherUid);
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        foregroundColor: Colors.white,
        titleSpacing: 0,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              widget.otherName,
              style: AppTheme.bodyLarge.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.w800,
              ),
            ),
            Text(
              '${widget.otherAgeLabel} • RAW Chat',
              style: AppTheme.caption.copyWith(
                color: Colors.white.withValues(alpha: 0.66),
              ),
            ),
          ],
        ),
        actions: <Widget>[
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert_rounded, color: Colors.white),
            color: _surface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: BorderSide(color: _surfaceBorder),
            ),
            onSelected: (String value) => _handleMenuAction(value),
            itemBuilder: (_) => <PopupMenuEntry<String>>[
              PopupMenuItem<String>(
                value: 'report',
                child: Row(
                  children: <Widget>[
                    const Icon(Icons.flag_outlined,
                        color: Colors.white70, size: 20),
                    const SizedBox(width: 10),
                    Text('Report conversation',
                        style: AppTheme.bodyMedium
                            .copyWith(color: Colors.white)),
                  ],
                ),
              ),
              PopupMenuItem<String>(
                value: 'block',
                child: Row(
                  children: <Widget>[
                    const Icon(Icons.block_rounded,
                        color: Colors.redAccent, size: 20),
                    const SizedBox(width: 10),
                    Text('Block user',
                        style: AppTheme.bodyMedium
                            .copyWith(color: Colors.redAccent)),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
      body: Column(
        children: <Widget>[
          Expanded(
            child: StreamBuilder<List<RawDatingChatMessage>>(
              stream: widget.service.streamMessages(threadId),
              builder:
                  (
                    BuildContext context,
                    AsyncSnapshot<List<RawDatingChatMessage>> snapshot,
                  ) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(
                        child: CircularProgressIndicator(
                          valueColor: AlwaysStoppedAnimation<Color>(_red),
                        ),
                      );
                    }
                    final messages =
                        snapshot.data ?? const <RawDatingChatMessage>[];
                    if (messages.isEmpty) {
                      return Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Text(
                            'Start the conversation with something direct and respectful.',
                            textAlign: TextAlign.center,
                            style: AppTheme.bodyMedium.copyWith(
                              color: Colors.white.withValues(alpha: 0.7),
                            ),
                          ),
                        ),
                      );
                    }

                    return ListView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
                      itemCount: messages.length,
                      itemBuilder: (BuildContext context, int index) {
                        final message = messages[index];
                        final isMine = message.fromUid == _currentUid;
                        return Align(
                          alignment: isMine
                              ? Alignment.centerRight
                              : Alignment.centerLeft,
                          child: Container(
                            margin: const EdgeInsets.only(bottom: 10),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 12,
                            ),
                            constraints: BoxConstraints(
                              maxWidth:
                                  MediaQuery.of(context).size.width * 0.76,
                            ),
                            decoration: BoxDecoration(
                              color: isMine ? _red : _surface,
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(
                                color: isMine ? _redSoft : _surfaceBorder,
                              ),
                            ),
                            child: Text(
                              message.text,
                              style: AppTheme.bodyMedium.copyWith(
                                color: Colors.white,
                              ),
                            ),
                          ),
                        );
                      },
                    );
                  },
            ),
          ),

          // Options popup (above input bar)
          if (_showOptions)
            Container(
              margin: const EdgeInsets.fromLTRB(16, 0, 16, 4),
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: _surface,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: _surfaceBorder),
              ),
              child: Column(
                children: <Widget>[
                  _buildOptionItem(
                    icon: Icons.photo_library_rounded,
                    label: 'Share My Private Photos',
                    onTap: () {
                      setState(() => _showOptions = false);
                      _sharePrivatePhotos();
                    },
                  ),
                ],
              ),
            ),

          SafeArea(
            top: false,
            child: Container(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
              decoration: BoxDecoration(
                color: _surface,
                border: Border(top: BorderSide(color: _surfaceBorder)),
              ),
              child: Row(
                children: <Widget>[
                  GestureDetector(
                    onTap: () => setState(() => _showOptions = !_showOptions),
                    child: Container(
                      height: 44,
                      width: 44,
                      decoration: BoxDecoration(
                        color: _showOptions
                            ? _red.withValues(alpha: 0.2)
                            : _surface,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: _surfaceBorder),
                      ),
                      alignment: Alignment.center,
                      child: Icon(
                        _showOptions
                            ? Icons.close_rounded
                            : Icons.add_circle_outline_rounded,
                        color: _redSoft,
                        size: 22,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Container(
                      height: 44,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.04),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: _surfaceBorder),
                      ),
                      child: TextField(
                        controller: _controller,
                        style: const TextStyle(color: Colors.white),
                        decoration: InputDecoration(
                          hintText: 'Type a message',
                          hintStyle: TextStyle(
                            color: Colors.white.withValues(alpha: 0.4),
                          ),
                          border: InputBorder.none,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 10,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  InkWell(
                    onTap: _isSending ? null : _sendMessage,
                    borderRadius: BorderRadius.circular(18),
                    child: Ink(
                      height: 52,
                      width: 52,
                      decoration: BoxDecoration(
                        color: _red,
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: _isSending
                          ? const Padding(
                              padding: EdgeInsets.all(14),
                              child: CircularProgressIndicator(
                                strokeWidth: 2.2,
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  Colors.white,
                                ),
                              ),
                            )
                          : const Icon(Icons.send_rounded, color: Colors.white),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOptionItem({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        child: Row(
          children: <Widget>[
            Icon(icon, color: _redSoft, size: 20),
            const SizedBox(width: 12),
            Text(
              label,
              style: AppTheme.bodyMedium.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _sendMessage() async {
    final text = _controller.text.trim();
    if (text.isEmpty) {
      return;
    }

    setState(() => _isSending = true);
    try {
      await widget.service.sendChatMessage(toUid: widget.otherUid, text: text);
      _controller.clear();
    } finally {
      if (mounted) {
        setState(() => _isSending = false);
      }
    }
  }

  Future<void> _sharePrivatePhotos() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        backgroundColor: _surface,
        title: Text('Share Private Photos?',
            style: AppTheme.bodyLarge.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w800,
            )),
        content: Text(
          'This will grant ${widget.otherName} access to view your private photos.',
          style: TextStyle(color: Colors.white.withValues(alpha: 0.7)),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: _red,
              foregroundColor: Colors.white,
            ),
            child: const Text('Grant Access'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    try {
      await widget.service.grantPrivatePhotoAccess(
        targetUserId: widget.otherUid,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Private photo access granted to ${widget.otherName}.',
            ),
          ),
        );
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              error.toString().replaceFirst('Exception: ', ''),
            ),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    }
  }

  Future<void> _handleMenuAction(String action) async {
    if (action == 'report') {
      final reasonController = TextEditingController();
      final reason = await showModalBottomSheet<String>(
        context: context,
        isScrollControlled: true,
        backgroundColor: _surface,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        builder: (BuildContext ctx) {
          return Padding(
            padding: EdgeInsets.fromLTRB(
              20,
              20,
              20,
              MediaQuery.of(ctx).viewInsets.bottom + 20,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Center(
                  child: Container(
                    width: 36,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.white24,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'Report Conversation',
                  style: AppTheme.headingMedium.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Let us know why you are reporting ${widget.otherName}.',
                  style: AppTheme.bodyMedium.copyWith(color: Colors.white70),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: reasonController,
                  maxLines: 4,
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    hintText: 'Describe the reason for reporting...',
                    hintStyle: TextStyle(
                      color: Colors.white.withValues(alpha: 0.4),
                    ),
                    filled: true,
                    fillColor: AppTheme.backgroundColor,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: BorderSide(color: _surfaceBorder),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: BorderSide(color: _surfaceBorder),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: const BorderSide(color: _red),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () {
                      final text = reasonController.text.trim();
                      Navigator.pop(
                        ctx,
                        text.isEmpty ? 'No reason provided' : text,
                      );
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.redAccent,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    child: const Text(
                      'Submit Report',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      );
      reasonController.dispose();

      if (reason == null) return;

      await widget.service.reportConversation(
        reportedUid: widget.otherUid,
        reportedName: widget.otherName,
        reason: reason,
      );
      final emailUri = Uri(
        scheme: 'mailto',
        path: 'bleu@sobersynq.org',
        queryParameters: <String, String>{
          'subject': 'RAW Dating Report: ${widget.otherName}',
          'body':
              'Reported user: ${widget.otherName} (${widget.otherUid})\n'
              'Reported by: ${FirebaseAuth.instance.currentUser?.uid ?? "unknown"}\n'
              'Reason: $reason',
        },
      );
      try {
        await launchUrl(emailUri);
      } catch (_) {
        // Email client may not be available
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Conversation reported. Thank you.'),
          ),
        );
      }
    } else if (action == 'block') {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (BuildContext ctx) => AlertDialog(
          backgroundColor: _surface,
          title: Text('Block ${widget.otherName}?',
              style: const TextStyle(color: Colors.white)),
          content: Text(
            'This will delete your conversation and prevent future messages.',
            style: TextStyle(color: Colors.white.withValues(alpha: 0.7)),
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Block',
                  style: TextStyle(color: Colors.redAccent)),
            ),
          ],
        ),
      );
      if (confirmed == true) {
        await widget.service.blockUser(widget.otherUid);
        if (mounted) {
          Navigator.of(context).pop();
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('User blocked')),
          );
        }
      }
    }
  }
}

class _RawDatingProfileCard extends StatelessWidget {
  const _RawDatingProfileCard({required this.profile});

  final _RawProfileData profile;

  static const Color _surface = Color(0xFF151113);
  static const Color _surfaceBorder = Color(0xFF4C1D1D);
  static const Color _red = Color(0xFFDC2626);
  static const Color _redSoft = Color(0xFFFCA5A5);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: _surfaceBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          // Row 1: image + info
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                _buildAvatar(),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: <Widget>[
                      // Match rating banner
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: _red.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            const Icon(
                              Icons.local_fire_department_rounded,
                              size: 14,
                              color: _redSoft,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              '${profile.matchRating}% ${profile.matchDescription}',
                              style: AppTheme.caption.copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 10),
                      // Name + age
                      Text(
                        '${profile.fullName}, ${profile.ageLabel}',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppTheme.bodyLarge.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                          fontSize: 24,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          // Row 2: headline
          Text(
            profile.headline,
            style: AppTheme.bodyMedium.copyWith(
              color: Colors.white.withValues(alpha: 0.76),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAvatar() {
    if (profile.image.isNotEmpty) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Image.network(
          profile.image,
          width: 96,
          height: 96,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => _buildFallbackAvatar(),
        ),
      );
    }
    return _buildFallbackAvatar();
  }

  Widget _buildFallbackAvatar() {
    return Container(
      width: 96,
      height: 96,
      decoration: BoxDecoration(
        color: _red.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _surfaceBorder),
      ),
      alignment: Alignment.center,
      child: Text(
        profile.firstName.isNotEmpty ? profile.firstName[0].toUpperCase() : '?',
        style: const TextStyle(
          color: _redSoft,
          fontSize: 36,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

class _RawUserSummary {
  const _RawUserSummary({
    required this.uid,
    required this.firstName,
    required this.fullName,
    required this.ageLabel,
  });

  final String uid;
  final String firstName;
  final String fullName;
  final String ageLabel;
}

class _RawProfileData {
  const _RawProfileData({
    required this.uid,
    required this.firstName,
    required this.fullName,
    required this.ageLabel,
    required this.headline,
    this.image = '',
    required this.matchRating,
    required this.matchDescription,
    required this.answers,
    required this.similarAnswers,
    required this.differentAnswers,
    required this.privatePhotoCount,
    required this.publicPhotoCount,
    required this.publicPhotos,
    required this.mapVisibility,
    required this.coordinates,
    required this.distanceKm,
  });

  final String uid;
  final String firstName;
  final String fullName;
  final String ageLabel;
  final String headline;
  final String image;
  final int matchRating;
  final String matchDescription;
  final List<_RawAnswerDisplay> answers;
  final List<String> similarAnswers;
  final List<String> differentAnswers;
  final int privatePhotoCount;
  final int publicPhotoCount;
  final List<String> publicPhotos;
  final RawMapVisibility mapVisibility;
  final LatLng? coordinates;
  final double? distanceKm;
}

class _RawAnswerDisplay {
  const _RawAnswerDisplay({required this.label, required this.value});

  final String label;
  final String value;
}

class _RawAnswerRecord {
  const _RawAnswerRecord({
    required this.id,
    required this.label,
    required this.answers,
  });

  final String id;
  final String label;
  final List<String> answers;

  String get displayValue => answers.join(', ');
}

class _ConsentQuestion {
  const _ConsentQuestion({
    required this.id,
    required this.category,
    required this.question,
  });

  factory _ConsentQuestion.fromJson(Map<String, dynamic> json) {
    return _ConsentQuestion(
      id: json['id']?.toString() ?? '',
      category: json['category']?.toString() ?? '',
      question: json['question']?.toString() ?? '',
    );
  }

  final String id;
  final String category;
  final String question;
}

class DottedBorderBox extends StatelessWidget {
  const DottedBorderBox({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _DottedBorderPainter(),
      child: SizedBox.expand(child: child),
    );
  }
}

class _DottedBorderPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFF4C1D1D)
      ..strokeWidth = 1.4
      ..style = PaintingStyle.stroke;
    const radius = 22.0;
    const dash = 7.0;
    const gap = 5.0;
    final rrect = RRect.fromRectAndRadius(
      Offset.zero & size,
      const Radius.circular(radius),
    );
    final path = Path()..addRRect(rrect);
    for (final metric in path.computeMetrics()) {
      double distance = 0;
      while (distance < metric.length) {
        canvas.drawPath(metric.extractPath(distance, distance + dash), paint);
        distance += dash + gap;
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

extension<T> on Iterable<T> {
  T? get firstOrNull => isEmpty ? null : first;

  T? firstWhereOrNull(bool Function(T value) test) {
    for (final T item in this) {
      if (test(item)) {
        return item;
      }
    }
    return null;
  }
}
