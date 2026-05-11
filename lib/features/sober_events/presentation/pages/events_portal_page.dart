import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:sober_synq/core/theme/app_theme.dart';
import 'package:sober_synq/core/widgets/custom_background.dart';
import 'package:sober_synq/core/utils/ui_scale.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:io';

// Controller that stores events and exposes sober / non-sober lists
import '../controllers/events_portal_controller.dart';

// Lists page that shows either sober or non-sober events
import 'package:sober_synq/features/sober_events/presentation/pages/events_list_page.dart';

class EventsPortalPage extends StatefulWidget {
  const EventsPortalPage({super.key});

  @override
  State<EventsPortalPage> createState() => _EventsPortalPageState();
}

class _EventsPortalPageState extends State<EventsPortalPage> {
  // Simple form controllers for the create-event sheet
  final _nameCtrl = TextEditingController();
  final _locationCtrl = TextEditingController();

  // Image picker
  final ImagePicker _imagePicker = ImagePicker();
  File? _selectedImage;

  // Classification + type
  final List<String> _soberTypes = const [
    'Sober Event',
    'Meeting',
    'Book Study',
    'Community Circle',
  ];
  final List<String> _nonSoberTypes = const [
    'Festival',
    'Club',
    'Concert',
    'Other',
  ];

  bool _isSoberEvent = true; // classification toggle
  String _selectedType = 'Sober Event';

  // Event date
  DateTime? _selectedDate;

  // Controller that stores events
  late final EventsPortalController _eventsController;

  @override
  void initState() {
    super.initState();
    // Use Get.put once; with your singleton controller this will be shared
    _eventsController = Get.put(EventsPortalController());
    _selectedType = _soberTypes.first;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _locationCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: CustomBackground(
        child: SafeArea(
          child: Column(
            children: [
              _buildHeader(context),
              SizedBox(height: UiScale.s(12)),
              Expanded(
                child: Align(
                  alignment: Alignment.topCenter,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 520),
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(
                        UiScale.s(20),
                        0,
                        UiScale.s(20),
                        UiScale.s(24),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            'Choose where you\'re heading tonight.',
                            style: AppTheme.bodyMedium.copyWith(
                              color: AppTheme.textSecondary,
                              fontSize: 13,
                            ),
                          ),
                          const SizedBox(height: 18),
                          _portalCard(
                            title: 'Sober Events',
                            subtitle:
                                'Meetings, book studies, sober gatherings & community circles.',
                            icon: Icons.self_improvement,
                            onTap: () {
                              // Show only Sober-classified events
                              Get.to(
                                () => const EventsListPage(showSober: true),
                              );
                            },
                          ),
                          const SizedBox(height: 16),
                          _portalCard(
                            title: 'Non-Sober Events',
                            subtitle:
                                'Festivals, clubs, concerts & large events where Sober Signal can protect you.',
                            icon: Icons.nightlife,
                            onTap: () {
                              // Show only Non-Sober-classified events
                              Get.to(
                                () => const EventsListPage(showSober: false),
                              );
                            },
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ───────────── HEADER WITH CREATE BUTTON ─────────────

  Widget _buildHeader(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
      child: Row(
        children: [
          GestureDetector(
            onTap: () => Navigator.of(context).pop(),
            child: const Icon(Icons.arrow_back, color: Colors.white),
          ),
          const SizedBox(width: 8),
          Text(
            'Events Portal',
            style: AppTheme.headingLarge.copyWith(
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
          ),
          const Spacer(),
          GestureDetector(
            onTap: () => _openCreateEventSheet(context),
            child: const Icon(
              Icons.add_circle_outline,
              color: Colors.white,
              size: 24,
            ),
          ),
        ],
      ),
    );
  }

  // ───────────── PORTAL CARDS ─────────────

  Widget _portalCard({
    required String title,
    required String subtitle,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppTheme.surfaceColor.withOpacity(0.95),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: Colors.white.withOpacity(0.22)),
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                color: Color(0xFF201935),
              ),
              child: Icon(icon, color: Colors.white, size: 22),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: AppTheme.headingMedium.copyWith(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: AppTheme.bodyMedium.copyWith(
                      fontSize: 12.5,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right, color: Colors.white70),
          ],
        ),
      ),
    );
  }

  // ───────────── IMAGE PICKER ─────────────

  Future<void> _pickImage(StateSetter setModalState) async {
    try {
      final XFile? pickedFile = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1920,
        maxHeight: 1080,
        imageQuality: 85,
      );

      if (pickedFile != null) {
        setModalState(() {
          _selectedImage = File(pickedFile.path);
        });
      }
    } catch (e) {
      Get.snackbar(
        'Error',
        'Failed to pick image: $e',
        snackPosition: SnackPosition.BOTTOM,
      );
    }
  }

  // ───────────── BOTTOM SHEET: CREATE EVENT ─────────────

  void _openCreateEventSheet(BuildContext context) {
    // reset form each time
    _nameCtrl.clear();
    _locationCtrl.clear();
    _isSoberEvent = true;
    _selectedType = _soberTypes.first;
    _selectedDate = null;
    _selectedImage = null;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) {
        return Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom,
          ),
          child: Container(
            decoration: BoxDecoration(
              color: AppTheme.backgroundColor.withOpacity(0.98),
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(24),
              ),
            ),
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
            child: StatefulBuilder(
              builder: (context, setModalState) {
                final typeOptions = _isSoberEvent
                    ? _soberTypes
                    : _nonSoberTypes;

                // Ensure selected type is valid for current classification
                if (!typeOptions.contains(_selectedType)) {
                  _selectedType = typeOptions.first;
                }

                return SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Text(
                            'Create Event',
                            style: AppTheme.headingMedium.copyWith(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const Spacer(),
                          IconButton(
                            onPressed: () => Navigator.of(context).pop(),
                            icon: const Icon(
                              Icons.close,
                              color: Colors.white70,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),

                      // Event Image Upload
                      Text('Event Image', style: AppTheme.bodyMedium),
                      const SizedBox(height: 6),
                      GestureDetector(
                        onTap: () => _pickImage(setModalState),
                        child: Container(
                          height: 180,
                          decoration: BoxDecoration(
                            color: AppTheme.surfaceColor.withOpacity(0.9),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: Colors.white.withOpacity(0.25),
                            ),
                          ),
                          child: _selectedImage == null
                              ? Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      Icons.add_photo_alternate_outlined,
                                      color: Colors.white.withOpacity(0.5),
                                      size: 48,
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      'Tap to add event image',
                                      style: AppTheme.bodyMedium.copyWith(
                                        color: AppTheme.textSecondary,
                                      ),
                                    ),
                                  ],
                                )
                              : Stack(
                                  children: [
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(16),
                                      child: Image.file(
                                        _selectedImage!,
                                        width: double.infinity,
                                        height: double.infinity,
                                        fit: BoxFit.cover,
                                      ),
                                    ),
                                    Positioned(
                                      top: 8,
                                      right: 8,
                                      child: GestureDetector(
                                        onTap: () {
                                          setModalState(() {
                                            _selectedImage = null;
                                          });
                                        },
                                        child: Container(
                                          padding: const EdgeInsets.all(6),
                                          decoration: BoxDecoration(
                                            color: Colors.black.withOpacity(
                                              0.7,
                                            ),
                                            shape: BoxShape.circle,
                                          ),
                                          child: const Icon(
                                            Icons.close,
                                            color: Colors.white,
                                            size: 18,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                        ),
                      ),
                      const SizedBox(height: 12),

                      // Event name
                      _buildTextField(
                        label: 'Event name',
                        hint: 'Coachella Weekend 1',
                        controller: _nameCtrl,
                      ),
                      const SizedBox(height: 12),

                      // Location
                      _buildTextField(
                        label: 'Location',
                        hint: 'Empire Polo Club, Indio, CA',
                        controller: _locationCtrl,
                      ),
                      const SizedBox(height: 12),

                      // Classification: Sober / Non-Sober
                      Text('Classification', style: AppTheme.bodyMedium),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          ChoiceChip(
                            label: const Text('Sober'),
                            selected: _isSoberEvent,
                            onSelected: (selected) {
                              if (!selected) return;
                              setModalState(() {
                                _isSoberEvent = true;
                                _selectedType = _soberTypes.first;
                              });
                            },
                          ),
                          const SizedBox(width: 8),
                          ChoiceChip(
                            label: const Text('Non-Sober'),
                            selected: !_isSoberEvent,
                            onSelected: (selected) {
                              if (!selected) return;
                              setModalState(() {
                                _isSoberEvent = false;
                                _selectedType = _nonSoberTypes.first;
                              });
                            },
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),

                      // Event date
                      Text('Event date', style: AppTheme.bodyMedium),
                      const SizedBox(height: 6),
                      OutlinedButton.icon(
                        onPressed: () async {
                          final now = DateTime.now();
                          final picked = await showDatePicker(
                            context: context,
                            initialDate: _selectedDate ?? now,
                            firstDate: DateTime(now.year - 1),
                            lastDate: DateTime(now.year + 3),
                          );
                          if (picked != null) {
                            setModalState(() => _selectedDate = picked);
                          }
                        },
                        icon: const Icon(Icons.calendar_today, size: 18),
                        label: Text(
                          _selectedDate == null
                              ? 'Select date'
                              : '${_selectedDate!.day.toString().padLeft(2, '0')}/'
                                    '${_selectedDate!.month.toString().padLeft(2, '0')}/'
                                    '${_selectedDate!.year}',
                        ),
                      ),
                      const SizedBox(height: 12),

                      // Event type (under the chosen classification)
                      Text('Event type', style: AppTheme.bodyMedium),
                      const SizedBox(height: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        decoration: BoxDecoration(
                          color: AppTheme.surfaceColor.withOpacity(0.9),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: Colors.white.withOpacity(0.25),
                          ),
                        ),
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<String>(
                            value: _selectedType,
                            isExpanded: true,
                            dropdownColor: AppTheme.surfaceColor,
                            items: typeOptions
                                .map(
                                  (t) => DropdownMenuItem(
                                    value: t,
                                    child: Text(
                                      t,
                                      style: const TextStyle(
                                        color: Colors.white,
                                      ),
                                    ),
                                  ),
                                )
                                .toList(),
                            onChanged: (v) {
                              if (v == null) return;
                              setModalState(() => _selectedType = v);
                            },
                          ),
                        ),
                      ),
                      const SizedBox(height: 18),

                      // Save
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: () async {
                            await _handleSaveEvent();
                          },
                          style: ElevatedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            backgroundColor: AppTheme.accentPurple,
                            foregroundColor: Colors.black,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(20),
                            ),
                          ),
                          child: const Text(
                            'Save Event',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        );
      },
    );
  }

  Widget _buildTextField({
    required String label,
    required String hint,
    required TextEditingController controller,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: AppTheme.bodyMedium),
        const SizedBox(height: 6),
        TextField(
          controller: controller,
          style: const TextStyle(color: Colors.white),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: TextStyle(
              color: AppTheme.textSecondary.withOpacity(0.7),
            ),
            filled: true,
            fillColor: AppTheme.surfaceColor.withOpacity(0.9),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide(color: Colors.white.withOpacity(0.25)),
            ),
            focusedBorder: const OutlineInputBorder(
              borderRadius: BorderRadius.all(Radius.circular(16)),
              borderSide: BorderSide(color: Colors.purpleAccent, width: 1.2),
            ),
          ),
        ),
      ],
    );
  }

  // Firestore-backed: controller.addEvent() is async
  Future<void> _handleSaveEvent() async {
    final name = _nameCtrl.text.trim();
    final location = _locationCtrl.text.trim();

    if (name.isEmpty || location.isEmpty) {
      Get.snackbar(
        'Missing info',
        'Please provide name and location for the event.',
        snackPosition: SnackPosition.BOTTOM,
      );
      return;
    }

    if (_selectedDate == null) {
      Get.snackbar(
        'Missing date',
        'Please select the date of the event.',
        snackPosition: SnackPosition.BOTTOM,
      );
      return;
    }

    await _eventsController.addEvent(
      name: name,
      location: location,
      type: _selectedType,
      isSober: _isSoberEvent,
      date: _selectedDate!,
      imageFile: _selectedImage,
    );

    Get.back(); // close the bottom sheet
    Get.snackbar(
      'Event created',
      '$name ($_selectedType) at $location',
      snackPosition: SnackPosition.BOTTOM,
    );
  }
}
