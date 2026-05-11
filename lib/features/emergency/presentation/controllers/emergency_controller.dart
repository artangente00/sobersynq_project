import 'dart:async';
import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:get/get.dart';
import 'package:flutter/material.dart';
import 'dart:io' show Platform;
import 'package:flutter/services.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:dio/dio.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:geolocator/geolocator.dart';
import 'package:permission_handler/permission_handler.dart';
import '../../../../core/controllers/main_app_controller.dart';
import '../../../../core/services/emergency_contacts_service.dart';
import '../../../../core/models/emergency_contact.dart';
import '../../../../core/services/firebase_auth_service.dart';
import '../../../../core/services/firestore_service.dart';
import '../../../../core/theme/app_theme.dart';
import '../pages/contact_selection_page.dart';

class EmergencyController extends GetxController {
  final EmergencyContactsService _contactsService = EmergencyContactsService();
  final FirebaseAuthService _authService = FirebaseAuthService();
  final FirestoreService _firestoreService = Get.put(FirestoreService());
  final AudioPlayer _audioPlayer = AudioPlayer();

  final RxBool isSharingLocation = false.obs;
  final RxBool isSendingMessage = false.obs;
  final RxBool isCallingHotline = false.obs;
  final RxBool isCallingSponsor = false.obs;
  final RxBool isOpeningOracle = false.obs;
  final RxBool isEmergencyActive = false.obs;
  final RxBool isScreenBlinking = false.obs;
  final RxBool isCalmingActive = false.obs;
  final RxBool isOverrideActive = false.obs;
  final RxBool isOverridePromptVisible = false.obs;
  final RxBool isLiveTracking = false.obs;

  // Emergency contacts
  final RxList<EmergencyContact> selectedContacts = <EmergencyContact>[].obs;
  final RxList<EmergencyContact> availableContacts = <EmergencyContact>[].obs;
  final RxBool isLoadingContacts = false.obs;
  final RxBool hasContactPermission = false.obs;

  final RxMap<String, dynamic> milestoneStats = <String, dynamic>{}.obs;
  final RxBool isLoadingStats = false.obs;
  final RxString liveLocationLink = ''.obs;

  Timer? _breathTimer;
  StreamSubscription<Position>? _locationStream;

  // Emergency contact information
  final String crisisHotline = '911';
  final String sponsorPhone =
      '+1-555-0123'; // This would be stored in user preferences
  static const String _telnyxSmsEndpoint =
      'https://us-central1-sober-synq.cloudfunctions.net/sendTelnyxEmergencySms';
  static const String _telnyxVoiceEndpoint =
      'https://us-central1-sober-synq.cloudfunctions.net/startTelnyxEmergencyCall';

  // If you are not using Telnyx Call Control / voice alerts, keep this off to avoid 401s.
  static const bool _enableTelnyxVoiceAlerts = false;

  @override
  void onInit() {
    super.onInit();
    _loadSelectedContacts();
    _checkContactPermission();
    _prefetchMilestoneStats();
    _configureEmergencyAudio();
  }

  @override
  void onClose() {
    _breathTimer?.cancel();
    _locationStream?.cancel();
    _audioPlayer.stop();
    super.onClose();
  }

  // Load selected emergency contacts
  void _loadSelectedContacts() async {
    try {
      final contacts = await _contactsService.getSelectedContacts();
      selectedContacts.value = contacts;
    } catch (e) {
      print('Error loading selected contacts: $e');
    }
  }

  // Check contact permission status
  void _checkContactPermission() async {
    try {
      final permissionStatus = await _contactsService
          .getContactPermissionStatus();
      hasContactPermission.value = permissionStatus == PermissionStatus.granted;

      // If permission is granted, automatically load available contacts
      if (permissionStatus == PermissionStatus.granted) {
        print('Contact permission granted, loading available contacts...');
        await loadAvailableContacts();
      }
      // If permission is permanently denied, show a one-time message
      else if (permissionStatus == PermissionStatus.permanentlyDenied) {
        Future.delayed(const Duration(seconds: 1), () {
          _showSettingsDialog();
        });
      }
    } catch (e) {
      print('Error checking contact permission: $e');
    }
  }

  // Request contact permission and load contacts
  Future<void> requestContactPermissionAndLoad() async {
    try {
      isLoadingContacts.value = true;

      final permissionStatus = await _contactsService
          .requestContactPermission();
      hasContactPermission.value = permissionStatus == PermissionStatus.granted;

      if (permissionStatus == PermissionStatus.granted) {
        await loadAvailableContacts();
      } else if (permissionStatus == PermissionStatus.permanentlyDenied) {
        isLoadingContacts.value = false;
        _showSettingsDialog();
      } else {
        Get.snackbar(
          'Permission Required',
          'Contact access is needed to set up emergency contacts. Please grant permission when prompted.',
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: Colors.orange.shade700,
          colorText: Colors.white,
          duration: const Duration(seconds: 4),
        );
      }
    } catch (e) {
      print('Error requesting contact permission: $e');
      String errorMessage = 'Failed to access contacts';
      if (e.toString().contains('permission')) {
        errorMessage =
            'Contact access denied. Please grant permission in Settings.';
      }

      Get.snackbar(
        'Error',
        errorMessage,
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red.shade700,
        colorText: Colors.white,
        duration: const Duration(seconds: 4),
      );
    } finally {
      isLoadingContacts.value = false;
    }
  }

  // Load available contacts from device
  Future<void> loadAvailableContacts() async {
    try {
      isLoadingContacts.value = true;
      print('Loading available contacts...');
      final contacts = await _contactsService.getContactsForSelection();
      availableContacts.value = contacts;

      print('Successfully loaded ${contacts.length} contacts');

      if (contacts.isEmpty) {
        Get.snackbar(
          'No Contacts',
          'No contacts with phone numbers found on your device',
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: Colors.orange.shade700,
          colorText: Colors.white,
        );
      } else {
        // Show success message when contacts are loaded (only if not loading on startup)
        if (hasContactPermission.value) {
          Get.snackbar(
            'Contacts Loaded',
            'Found ${contacts.length} contacts with phone numbers',
            snackPosition: SnackPosition.BOTTOM,
            backgroundColor: const Color(0xFF4CAF50),
            colorText: Colors.white,
            duration: const Duration(seconds: 2),
          );
        }
      }
    } catch (e) {
      print('Error loading available contacts: $e');
      String errorMessage = 'Failed to load contacts';
      if (e.toString().contains('permission')) {
        errorMessage =
            'Contact access denied. Please grant permission in Settings.';
        hasContactPermission.value = false;
      } else if (e.toString().contains('denied')) {
        errorMessage =
            'Contact access denied. Please grant permission in Settings.';
        hasContactPermission.value = false;
      }

      Get.snackbar(
        'Error',
        errorMessage,
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red.shade700,
        colorText: Colors.white,
        duration: const Duration(seconds: 4),
      );
    } finally {
      isLoadingContacts.value = false;
    }
  }

  // Select/deselect a contact
  void toggleContactSelection(
    EmergencyContact contact, {
    String? customLabel,
  }) async {
    try {
      if (contact.isSelected) {
        // Remove from selected contacts
        selectedContacts.removeWhere((c) => c.id == contact.id);
        await _contactsService.removeContact(contact.id);
      } else {
        // Add to selected contacts if under limit
        if (selectedContacts.length < _contactsService.maxContacts) {
          final updatedContact = contact.copyWith(
            isSelected: true,
            customLabel: customLabel?.trim() ?? contact.customLabel,
          );
          selectedContacts.add(updatedContact);
          await _contactsService.saveSelectedContacts(selectedContacts);
        } else {
          Get.snackbar(
            'Limit Reached',
            'You can only select up to ${_contactsService.maxContacts} emergency contacts',
            snackPosition: SnackPosition.BOTTOM,
            backgroundColor: Colors.orange.shade700,
            colorText: Colors.white,
          );
        }
      }

      // Update available contacts list
      final index = availableContacts.indexWhere((c) => c.id == contact.id);
      if (index != -1) {
        availableContacts[index] = contact.copyWith(
          isSelected: !contact.isSelected,
        );
      }
    } catch (e) {
      print('Error toggling contact selection: $e');
      Get.snackbar(
        'Error',
        'Failed to update contact selection',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red.shade700,
        colorText: Colors.white,
      );
    }
  }

  Future<void> updateContactLabel({
    required EmergencyContact contact,
    required String customLabel,
  }) async {
    try {
      final trimmed = customLabel.trim();

      final selectedIndex = selectedContacts.indexWhere(
        (c) => c.id == contact.id || c.phoneNumber == contact.phoneNumber,
      );
      if (selectedIndex == -1) {
        return;
      }

      final updatedSelected = selectedContacts[selectedIndex].copyWith(
        customLabel: trimmed,
      );
      selectedContacts[selectedIndex] = updatedSelected;
      await _contactsService.saveSelectedContacts(selectedContacts);

      final availableIndex = availableContacts.indexWhere(
        (c) => c.id == contact.id || c.phoneNumber == contact.phoneNumber,
      );
      if (availableIndex != -1) {
        availableContacts[availableIndex] = availableContacts[availableIndex]
            .copyWith(customLabel: trimmed);
      }
    } catch (e) {
      print('Error updating contact label: $e');
      Get.snackbar(
        'Error',
        'Failed to update contact label',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red.shade700,
        colorText: Colors.white,
      );
    }
  }

  // Send emergency message to all selected contacts
  Future<void> sendEmergencyMessageToContacts() async {
    // Ensure we have the latest selected contacts loaded before sending.
    if (selectedContacts.isEmpty) {
      try {
        final contacts = await _contactsService.getSelectedContacts();
        selectedContacts.value = contacts;
      } catch (_) {
        // Keep existing list if refresh fails
      }
    }
    await _sendDistressAlerts(includeLocation: true, overrideMode: false);
  }

  // Send emergency message to a specific contact (does not require the contact to be selected)
  Future<void> sendEmergencyMessageToContact(EmergencyContact contact) async {
    await _sendDistressAlerts(
      includeLocation: true,
      overrideMode: false,
      recipients: [contact],
    );
  }

  // Call first emergency contact
  Future<void> callFirstEmergencyContact() async {
    if (selectedContacts.isEmpty) {
      Get.snackbar(
        'No Contacts',
        'Please select emergency contacts first',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.orange.shade700,
        colorText: Colors.white,
      );
      return;
    }

    try {
      isCallingSponsor.value = true;

      final firstContact = selectedContacts.first;
      final Uri phoneUri = Uri(scheme: 'tel', path: firstContact.phoneNumber);

      await launchUrl(phoneUri);

      Get.snackbar(
        'Calling ${firstContact.name}',
        'Connecting to your emergency contact...',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.green.shade700,
        colorText: Colors.white,
      );
    } catch (e) {
      print('Error calling emergency contact: $e');
      Get.snackbar(
        'Error',
        'Failed to make the call',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red.shade700,
        colorText: Colors.white,
      );
    } finally {
      isCallingSponsor.value = false;
    }
  }

  void shareLocation() async {
    await _sendDistressAlerts(includeLocation: true, overrideMode: false);
  }

  void sendQuickMessage() async {
    isSendingMessage.value = true;

    try {
      // Create the SMS URI with pre-filled number and message
      final Uri smsUri = Uri(
        scheme: 'sms',
        path: crisisHotline, // 988
        queryParameters: {'body': 'This is an alert'},
      );

      // Launch the messaging app with pre-filled content
      await launchUrl(smsUri);
    } catch (e) {
      // Silent error handling - no user feedback needed
    } finally {
      isSendingMessage.value = false;
    }
  }

  void callCrisisHotline() async {
    isCallingHotline.value = true;

    try {
      // Create the phone call URI to open dialer with number pre-filled
      final Uri phoneUri = Uri(scheme: 'tel', path: crisisHotline);

      // Launch the phone dialer with the crisis hotline number pre-filled
      await launchUrl(phoneUri);
    } catch (e) {
      // Silent error handling - no user feedback needed
    } finally {
      isCallingHotline.value = false;
    }
  }

  void callSponsor() {
    // Use the same logic as callFirstEmergencyContact
    callFirstEmergencyContact();
  }

  Future<void> _sendDistressAlerts({
    required bool includeLocation,
    required bool overrideMode,
    List<EmergencyContact>? recipients,
  }) async {
    if (isSendingMessage.value) {
      return;
    }

    var targetRecipients =
        recipients ?? List<EmergencyContact>.from(selectedContacts);
    if (targetRecipients.isEmpty && recipients == null) {
      try {
        final latestContacts = await _contactsService.getSelectedContacts();
        selectedContacts.value = latestContacts;
        targetRecipients = List<EmergencyContact>.from(latestContacts);
      } catch (_) {
        // Keep current recipients if refresh fails.
      }
    }
    final recipientCount = targetRecipients.length;

    if (targetRecipients.isEmpty) {
      Get.snackbar(
        'No Contacts',
        'Please select emergency contacts first',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.orange.shade700,
        colorText: Colors.white,
      );
      return;
    }

    try {
      if (includeLocation) {
        isSharingLocation.value = true;
      }
      isSendingMessage.value = true;

      final locationLink = includeLocation ? await _tryBuildLocationLink() : '';
      final smsBody = await _buildDistressMessage(
        locationLink: locationLink, // include live link in initial SMS
        severe: overrideMode,
        shortForm: true,
      );
      final emailBody = await _buildDistressMessage(
        locationLink: locationLink,
        severe: overrideMode,
        shortForm: false,
      );

      final telnyxSmsSent = await _sendTelnyxSms(
        smsBody,
        recipients: targetRecipients,
      );
      if (_enableTelnyxVoiceAlerts) {
        unawaited(
          _startTelnyxVoiceAlert(emailBody, recipients: targetRecipients),
        );
      }

      if (telnyxSmsSent) {
        Get.snackbar(
          'Emergency Alert Sent',
          'Sent to $recipientCount contact${recipientCount == 1 ? '' : 's'}.',
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: Colors.green.shade700,
          colorText: Colors.white,
          duration: const Duration(seconds: 3),
        );
      }

      var launchedSms = telnyxSmsSent;
      if (!launchedSms) {
        launchedSms = await _launchSmsToContacts(
          smsBody,
          recipients: targetRecipients,
        );
        if (launchedSms) {
          Get.snackbar(
            'SMS Ready',
            'Your Messages app is open. Tap send to alert your contacts.',
            snackPosition: SnackPosition.BOTTOM,
            backgroundColor: const Color(0xFF8B5CF6),
            colorText: Colors.white,
            duration: const Duration(seconds: 4),
          );
        }
      }
      if (!launchedSms && locationLink.isNotEmpty) {
        // Retry without link to avoid MMS/length blocks if first send fails
        final smsBodyNoLink = await _buildDistressMessage(
          locationLink: '',
          severe: overrideMode,
          shortForm: true,
        );
        launchedSms = await _launchSmsToContacts(
          smsBodyNoLink,
          recipients: targetRecipients,
        );
        if (launchedSms) {
          Get.snackbar(
            'SMS Ready',
            'Your Messages app is open. Tap send to alert your contacts.',
            snackPosition: SnackPosition.BOTTOM,
            backgroundColor: const Color(0xFF8B5CF6),
            colorText: Colors.white,
            duration: const Duration(seconds: 4),
          );
        }
      }
      if (!launchedSms) {
        // Fallback to email if no valid numbers or SMS blocked
        await _launchEmailToContacts(
          emailBody,
          recipients: targetRecipients,
          locationLink: locationLink,
          severe: overrideMode,
        );
        Get.snackbar(
          'Email Draft Opened',
          'SMS could not be sent. An email draft was opened instead.',
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: Colors.orange.shade700,
          colorText: Colors.white,
          duration: const Duration(seconds: 4),
        );
      }
      // Fire off push notifications if tokens are present
      await _sendPushNotifications(
        body: emailBody,
        locationLink: locationLink,
        severe: overrideMode,
        recipients: targetRecipients,
      );
    } catch (e) {
      print('Error sending distress alerts: $e');
      Get.snackbar(
        'Error',
        'Could not send emergency alert. Please try again.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red.shade700,
        colorText: Colors.white,
      );
    } finally {
      isSendingMessage.value = false;
      isSharingLocation.value = false;
    }
  }

  Future<String> _buildDistressMessage({
    required String locationLink,
    required bool severe,
    required bool shortForm,
  }) async {
    final user = _authService.currentUser;
    final userProfile = user != null
        ? await _firestoreService.getUserProfile(user.uid)
        : null;

    final name = (userProfile?['fullName'] ?? user?.displayName ?? 'a member')
        .toString();
    final email = user?.email ?? (userProfile?['email'] ?? '');
    final phone =
        userProfile?['phone']?.toString() ??
        userProfile?['phoneNumber']?.toString() ??
        '';

    final contactText = phone.isNotEmpty
        ? 'Call me: $phone'
        : (email.toString().isNotEmpty ? 'Email: $email' : 'Reach me ASAP');

    if (shortForm) {
      // SMS-friendly; include link if present, otherwise keep ultra short
      final locationSection = locationLink.isNotEmpty
          ? ' Live: $locationLink'
          : '';
      final escalation = severe
          ? ' Override 2.0.'
          : ' If unreachable, call 911/crisis hotline.';
      return 'SOS: $name from SOBERSYNQ. Need help. $contactText.$locationSection$escalation';
    }

    final base =
        'This is $name from SOBERSYNQ. I\'m in distress and need immediate support. Please reach me at ${phone.isNotEmpty ? phone : (email.toString().isNotEmpty ? email : 'my phone/email')} ASAP.';

    final escalation = severe
        ? ' This is an Override 2.0 escalation. If you cannot reach me, please call 911 or a crisis hotline immediately.'
        : '';

    final locationSection = locationLink.isNotEmpty
        ? ' Live location: $locationLink'
        : '';

    return '$base$escalation$locationSection';
  }

  Future<String> _tryBuildLocationLink() async {
    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        return '';
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        return '';
      }

      final position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );
      final link =
          'https://maps.google.com/?q=${position.latitude},${position.longitude}';
      liveLocationLink.value = link;
      return link;
    } catch (e) {
      print('Error building location link: $e');
      return '';
    }
  }

  List<String> _extractValidPhoneNumbersFrom(
    List<EmergencyContact> recipients, {
    int maxCount = 5,
  }) {
    return recipients
        .map((contact) => contact.phoneNumber.replaceAll(RegExp(r'[^\d+]'), ''))
        .where((number) => number.isNotEmpty)
        .take(maxCount)
        .toList();
  }

  Future<bool> _sendTelnyxSms(
    String message, {
    required List<EmergencyContact> recipients,
  }) async {
    final numbers = _extractValidPhoneNumbersFrom(recipients, maxCount: 5);
    if (numbers.isEmpty) {
      return false;
    }

    try {
      final user = _authService.currentUser;
      final token = await user?.getIdToken();
      if (token == null) {
        return false;
      }

      final dio = Dio();
      final response = await dio.post(
        _telnyxSmsEndpoint,
        data: {'toNumbers': numbers, 'message': message},
        options: Options(
          headers: {'Authorization': 'Bearer $token'},
          sendTimeout: const Duration(seconds: 10),
          receiveTimeout: const Duration(seconds: 10),
        ),
      );

      final sent = (response.data?['sent'] ?? 0) as int? ?? 0;
      return sent > 0;
    } catch (e) {
      print('Telnyx SMS send failed: $e');
      return false;
    }
  }

  Future<void> _startTelnyxVoiceAlert(
    String message, {
    required List<EmergencyContact> recipients,
  }) async {
    final numbers = _extractValidPhoneNumbersFrom(recipients, maxCount: 3);
    if (numbers.isEmpty) {
      return;
    }

    try {
      final user = _authService.currentUser;
      final token = await user?.getIdToken();
      if (token == null) {
        return;
      }

      final dio = Dio();
      await dio.post(
        _telnyxVoiceEndpoint,
        data: {'toNumbers': numbers, 'message': message},
        options: Options(
          headers: {'Authorization': 'Bearer $token'},
          sendTimeout: const Duration(seconds: 10),
          receiveTimeout: const Duration(seconds: 10),
        ),
      );
    } catch (e) {
      print('Telnyx voice start failed: $e');
    }
  }

  Future<bool> _launchSmsToContacts(
    String message, {
    required List<EmergencyContact> recipients,
  }) async {
    final validPhoneNumbers = _extractValidPhoneNumbersFrom(
      recipients,
      maxCount: 5,
    );

    if (validPhoneNumbers.isEmpty) {
      return false;
    }

    final path = Platform.isIOS
        ? validPhoneNumbers.first
        : validPhoneNumbers.join(';');
    final smsUri = Uri(
      scheme: 'sms',
      path: path,
      queryParameters: {'body': message},
    );

    final launched = await launchUrl(smsUri);
    return launched;
  }

  Future<void> _launchEmailToContacts(
    String message, {
    required List<EmergencyContact> recipients,
    required String locationLink,
    required bool severe,
  }) async {
    // Pull any emails stored with contacts (optional)
    final emails = recipients
        .map((c) => c.email.trim())
        .where((e) => e.isNotEmpty)
        .take(5)
        .toList();

    // Fallback to user email so at least one email intent is opened
    final fallbackEmail = _authService.userEmail;
    if (emails.isEmpty && (fallbackEmail == null || fallbackEmail.isEmpty)) {
      return;
    }

    final recipientList = emails.isNotEmpty ? emails.join(',') : fallbackEmail!;
    final subject = severe
        ? 'Distress Signal Override 2.0'
        : 'Distress Signal Alert';
    final mailUri = Uri(
      scheme: 'mailto',
      path: recipientList,
      queryParameters: {
        'subject': subject,
        'body':
            '$message${locationLink.isNotEmpty ? '\n\nLive location: $locationLink' : ''}',
      },
    );

    await launchUrl(mailUri);
  }

  void openOracleChat() {
    isOpeningOracle.value = true;

    // Navigate to oracle tab (index 2) in main app
    Future.delayed(const Duration(milliseconds: 500), () {
      isOpeningOracle.value = false;
      // Navigate to oracle tab using main app controller
      try {
        final mainController = Get.find<MainAppController>();
        mainController.navigateToOracle();
        // Navigate to the main app with oracle tab active
        Get.offAllNamed('/home', arguments: {'initialIndex': 1});
      } catch (e) {
        // Fallback to direct oracle route
        Get.offAllNamed('/oracle');
      }
    });
  }

  void showEmergencyHelp() {
    isEmergencyActive.value = true;
    isCalmingActive.value = true;
    isOverridePromptVisible.value = false;
    _startCalmingSequence();
    // Auto-send distress alerts as soon as the user taps "I NEED HELP".
    unawaited(_sendDistressAlerts(includeLocation: true, overrideMode: false));
    _prefetchMilestoneStats();
  }

  void sendDistressNow() {
    _sendDistressAlerts(includeLocation: true, overrideMode: false);
  }

  void triggerOverride() {
    isOverrideActive.value = true;
    isOverridePromptVisible.value = false;
    isCalmingActive.value = true; // keep calming visible through escalation
    _startLiveTracking();
    _sendDistressAlerts(includeLocation: true, overrideMode: true);
  }

  void _startCalmingSequence() {
    isScreenBlinking.value = true;
    _startBreathingHaptics();
    _playSoothingTrack();
  }

  void _stopCalmingSequence() {
    isScreenBlinking.value = false;
    isEmergencyActive.value = false;
    isCalmingActive.value = false;
    isOverrideActive.value = false;
    isOverridePromptVisible.value = false;
    _breathTimer?.cancel();
    _locationStream?.cancel();
    isLiveTracking.value = false;
    _audioPlayer.stop();
  }

  // Public method to stop emergency blinking (called from UI)
  void stopEmergencyBlinking() {
    _stopCalmingSequence();

    // Show confirmation message
    Get.snackbar(
      'Emergency Acknowledged',
      'You are safe. Remember: You are strong and you can get through this.',
      snackPosition: SnackPosition.BOTTOM,
      backgroundColor: Colors.green.shade700,
      colorText: Colors.white,
      duration: const Duration(seconds: 3),
      margin: const EdgeInsets.all(16),
      borderRadius: 12,
      icon: const Icon(Icons.check_circle, color: Colors.white, size: 24),
    );
  }

  // Hide overlay but keep calming effects active
  void minimizeCalmingOverlay() {
    isScreenBlinking.value = false;
  }

  void goBack() {
    Get.back();
  }

  void openSettings() {
    Get.snackbar(
      'Emergency Settings',
      'Emergency support settings coming soon...',
      snackPosition: SnackPosition.BOTTOM,
      backgroundColor: const Color(0xFF8B5CF6),
      colorText: Colors.white,
    );
  }

  // Open contact selection page
  void openContactSelectionPage() {
    Get.to(() => ContactSelectionPage(controller: this));
  }

  void _startBreathingHaptics() {
    _breathTimer?.cancel();
    // 4-4-4 box breathing style pulses
    _breathTimer = Timer.periodic(const Duration(seconds: 4), (_) {
      HapticFeedback.lightImpact();
    });
  }

  Future<void> _playSoothingTrack() async {
    try {
      const double emergencyVolume = 1.0;
      await _audioPlayer.setVolume(emergencyVolume);
      await _audioPlayer.stop();
      await _audioPlayer.setReleaseMode(ReleaseMode.loop);

      // Build a prioritized list of local assets: soothing.mp3, soothing.wav, then any mp3/wav under assets/audio
      final candidates = <String>[];
      candidates.addAll([
        'assets/audio/soothing.mp3',
        'assets/audio/soothing.wav',
      ]);
      try {
        final manifestContent = await rootBundle.loadString(
          'AssetManifest.json',
        );
        final Map<String, dynamic> manifestMap =
            json.decode(manifestContent) as Map<String, dynamic>;
        final dynamicKeys = manifestMap.keys;
        for (final key in dynamicKeys) {
          if (key.startsWith('assets/audio/') &&
              (key.toLowerCase().endsWith('.mp3') ||
                  key.toLowerCase().endsWith('.wav'))) {
            if (!candidates.contains(key)) {
              candidates.add(key);
            }
          }
        }
      } catch (e) {
        print('Could not read asset manifest for audio: $e');
      }

      for (final assetPath in candidates) {
        try {
          final relative = assetPath.replaceFirst('assets/', '');
          // Preload to verify it exists
          await rootBundle.load(assetPath);
          await _audioPlayer.play(
            AssetSource(relative),
            volume: emergencyVolume,
          );
          return;
        } catch (e) {
          print('Failed to play $assetPath: $e');
        }
      }

      // Remote fallback
      await _audioPlayer.play(
        UrlSource(
          'https://cdn.pixabay.com/download/audio/2021/11/09/audio_1cba1c72e5.mp3?filename=calm-meditation-120820.mp3',
        ),
        volume: emergencyVolume,
      );
    } catch (e) {
      print('Failed to start soothing track: $e');
    }
  }

  void pauseSoothingTrack() {
    _audioPlayer.pause();
  }

  void resumeSoothingTrack() {
    _audioPlayer.resume();
  }

  Future<void> _configureEmergencyAudio() async {
    // Force audio through speaker at highest gain and reduce other audio.
    final context = AudioContext(
      android: AudioContextAndroid(
        isSpeakerphoneOn: true,
        stayAwake: true,
        contentType: AndroidContentType.sonification,
        usageType: AndroidUsageType.alarm,
        audioFocus: AndroidAudioFocus.gainTransientMayDuck,
      ),
      iOS: AudioContextIOS(
        category: AVAudioSessionCategory.playback,
        options: {AVAudioSessionOptions.duckOthers},
      ),
    );

    try {
      await _audioPlayer.setAudioContext(context);
      await _audioPlayer.setVolume(1.0);
    } catch (e) {
      print('Failed to apply emergency audio context: $e');
    }
  }

  // Push notifications via external endpoint (requires backend support)
  Future<void> _sendPushNotifications({
    required String body,
    required String locationLink,
    required bool severe,
    required List<EmergencyContact> recipients,
  }) async {
    // Collect tokens from selected contacts
    final tokens = recipients
        .map((c) => c.fcmToken.trim())
        .where((t) => t.isNotEmpty)
        .toList();
    if (tokens.isEmpty) return;

    // Endpoint to call; replace with your deployed Cloud Function/endpoint
    const pushEndpoint =
        'https://us-central1-sober-synq.cloudfunctions.net/sendDistressPush';
    if (pushEndpoint.isEmpty) {
      print('Push endpoint not configured; skipping push notifications.');
      return;
    }

    final dio = Dio();
    try {
      await dio.post(
        pushEndpoint,
        data: {
          'tokens': tokens,
          'title': severe ? 'Distress Signal Override 2.0' : 'Distress Signal',
          'body': body,
          'link': locationLink,
          'severe': severe,
        },
      );
    } catch (e) {
      print('Push notification send failed: $e');
    }
  }

  void _startLiveTracking() async {
    try {
      isLiveTracking.value = true;
      final initialLink = await _tryBuildLocationLink();
      if (initialLink.isEmpty) {
        return;
      }

      _locationStream?.cancel();
      _locationStream =
          Geolocator.getPositionStream(
            locationSettings: const LocationSettings(
              accuracy: LocationAccuracy.high,
              distanceFilter: 20,
            ),
          ).listen((position) {
            final link =
                'https://maps.google.com/?q=${position.latitude},${position.longitude}';
            liveLocationLink.value = link;
          });
    } catch (e) {
      print('Error starting live tracking: $e');
      isLiveTracking.value = false;
    }
  }

  Future<void> _prefetchMilestoneStats() async {
    try {
      isLoadingStats.value = true;
      final user = _authService.currentUser;
      if (user == null) {
        isLoadingStats.value = false;
        return;
      }

      Map<String, dynamic> stats = {};
      try {
        stats = await _firestoreService.getUserStatistics(user.uid);
      } catch (e) {
        print('Primary stats fetch failed: $e');
      }

      // Pull vault entries to enrich counts when primary stats are missing
      int vaultCount = 0;
      int gratitudeCountFromVault = 0;
      int gratitudeCountFromPosts = 0;
      try {
        final vaultSnapshot = await _firestoreService
            .getMilestoneVaultEntries(user.uid)
            .first;
        vaultCount = vaultSnapshot.docs.length;
        gratitudeCountFromVault = vaultSnapshot.docs
            .where(
              (d) =>
                  (d.data() as Map<String, dynamic>? ?? {})['sourceType'] ==
                  'gratitude',
            )
            .length;
      } catch (e) {
        print('Vault stats fetch failed: $e');
      }

      // Try direct gratitude collection as fallback
      try {
        final gratitudeSnapshot = await _firestoreService
            .getUserGratitudePosts(user.uid)
            .first;
        gratitudeCountFromPosts = gratitudeSnapshot.docs.length;
      } catch (e) {
        print('Gratitude posts fetch failed: $e');
      }

      // Fallback sobriety days using profile date if not provided
      int sobrietyDays = stats['sobrietyDays'] ?? 0;
      if (sobrietyDays == 0) {
        try {
          final profile = await _firestoreService.getUserProfile(user.uid);
          DateTime? parseDate(dynamic raw) {
            if (raw is Timestamp) return raw.toDate();
            if (raw is DateTime) return raw;
            if (raw is String) return DateTime.tryParse(raw);
            return null;
          }

          final start =
              parseDate(profile?['sobrietyStartDate']) ??
              parseDate(profile?['createdAt']);
          if (start != null) {
            sobrietyDays = DateTime.now().difference(start).inDays;
          }
        } catch (e) {
          print('Sobriety fallback failed: $e');
        }
      }

      milestoneStats.assignAll({
        'sobrietyDays': sobrietyDays,
        'gratitudePostsCount': (stats['gratitudePostsCount'] ?? 0) == 0
            ? (gratitudeCountFromVault > 0
                  ? gratitudeCountFromVault
                  : gratitudeCountFromPosts)
            : (stats['gratitudePostsCount'] ?? 0),
        'completedStepsCount': stats['completedStepsCount'] ?? 0,
        'vaultEntries': vaultCount > 0
            ? vaultCount
            : (stats['vaultEntries'] ?? 0) ?? 0,
      });
    } catch (e) {
      print('Unable to load milestone stats: $e');
      milestoneStats.assignAll({
        'sobrietyDays': 0,
        'gratitudePostsCount': 0,
        'completedStepsCount': 0,
        'vaultEntries': 0,
      });
    } finally {
      isLoadingStats.value = false;
    }
  }

  /// Public refresh to allow UI to re-pull stats if they were missing
  Future<void> refreshMilestoneStats() async {
    await _prefetchMilestoneStats();
  }

  // Show settings dialog for permanently denied permissions
  void _showSettingsDialog() {
    Get.dialog(
      AlertDialog(
        backgroundColor: AppTheme.cardColor,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          'Permission Required',
          style: AppTheme.headingMedium.copyWith(
            fontSize: 20,
            fontWeight: FontWeight.w600,
          ),
        ),
        content: Text(
          'Contact access has been permanently denied. To set up emergency contacts, please enable contact access in your device Settings.',
          style: AppTheme.bodyMedium.copyWith(color: AppTheme.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () {
              if (Get.isDialogOpen ?? false) {
                Navigator.of(Get.overlayContext!, rootNavigator: true).pop();
              }
            },
            child: Text(
              'Cancel',
              style: AppTheme.bodyMedium.copyWith(
                color: AppTheme.textSecondary,
              ),
            ),
          ),
          ElevatedButton(
            onPressed: () {
              Get.back();
              openAppSettings();
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.accentPurple,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            child: const Text('Open Settings'),
          ),
        ],
      ),
      barrierDismissible: true,
    );
  }
}
