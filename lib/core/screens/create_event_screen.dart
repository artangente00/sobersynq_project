import 'dart:io';
import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';

import '../../models/event_model.dart';
import '../../services/event_service.dart';
import '../../services/giphy_service.dart';
import '../../services/storage_service.dart';
import 'event_settings_screen.dart';

class CreateEventScreen extends StatefulWidget {
  final String userId;
  final String userName;
  final EventTemplate? template;

  const CreateEventScreen({
    super.key,
    required this.userId,
    required this.userName,
    this.template,
  });

  @override
  State<CreateEventScreen> createState() => _CreateEventScreenState();
}

class EventTemplate {
  final String title;
  final String description;
  final String? coverUrl;
  final String? coverAssetPath;
  final String? themeId;
  final DateTime? dateTime;
  final bool autoLocation;

  const EventTemplate({
    required this.title,
    required this.description,
    this.coverUrl,
    this.coverAssetPath,
    this.themeId,
    this.dateTime,
    this.autoLocation = true,
  });
}

class _VisualPreset {
  const _VisualPreset({
    required this.id,
    required this.category,
    required this.colors,
    this.icon,
    this.isNew = false,
  });

  final String id;
  final String category;
  final List<Color> colors;
  final IconData? icon;
  final bool isNew;
}

class _CreateEventScreenState extends State<CreateEventScreen> {
  final _titleCtrl = TextEditingController(text: 'Untitled Event');
  final _descCtrl = TextEditingController();
  final _locationCtrl = TextEditingController();
  final _eventSvc = EventService();
  final _storageSvc = StorageService();
  final _giphySvc = GiphyService();

  DateTime _date = DateTime.now().add(const Duration(days: 3));
  File? _coverFile;
  String? _coverUrl;
  String? _coverAssetPath;
  bool _loading = false;
  bool _isPublic = true;
  String _selectedTheme = 'home';
  String _effectStyle = 'Stars';
  String _eventStyle = 'Classic';
  EventRsvpSettings _rsvpSettings = const EventRsvpSettings();
  int _cost = 0;
  final Map<String, String> _chipValues = {};
  final List<String> _cohosts = [];
  bool _templateApplied = false;

  static const _styles = ['Classic', 'Eclectic', 'Fancy', 'Literary', 'Digital'];
  static const _chips = ['Link', 'Playlist', 'Registry', 'Dress code', 'Parking'];
  static const Map<String, List<Color>> _themeGradients = {
    'home': [Color(0xFF3D4FCF), Color(0xFF7D386E), Color(0xFF0A0B11), Color(0xFF06070B)],
    'sunset': [Color(0xFFEA5C2B), Color(0xFFB63C7F), Color(0xFF1E1D4D), Color(0xFF070B17)],
    'neon': [Color(0xFF2849E0), Color(0xFF5A23B8), Color(0xFF182C75), Color(0xFF060A1C)],
    'forest': [Color(0xFF2D7D5A), Color(0xFF2C5A46), Color(0xFF122C22), Color(0xFF070F0C)],
    'midnight': [Color(0xFF1D2B5A), Color(0xFF3F2E66), Color(0xFF111522), Color(0xFF07090F)],
  };
  static const Map<String, Color> _themeCoverTint = {
    'home': Color(0xFFDBA3B3),
    'sunset': Color(0xFFCB7F6D),
    'neon': Color(0xFF595EC8),
    'forest': Color(0xFF4B8064),
    'midnight': Color(0xFF4A4E73),
  };
  static const List<_VisualPreset> _themePresets = [
    _VisualPreset(id: 'home', category: 'All', colors: [Color(0xFF6A7AE7), Color(0xFFC486D4)], icon: Icons.colorize_outlined),
    _VisualPreset(id: 'sunset', category: 'Trending', colors: [Color(0xFFFF8A5B), Color(0xFFFF4F8B)], isNew: true),
    _VisualPreset(id: 'neon', category: 'Fun', colors: [Color(0xFF3E5CFF), Color(0xFF7A2CFF)]),
    _VisualPreset(id: 'forest', category: 'Classic', colors: [Color(0xFF3D8A64), Color(0xFF1F4E3C)]),
    _VisualPreset(id: 'midnight', category: 'Dark', colors: [Color(0xFF1B2348), Color(0xFF3A245D)]),
    _VisualPreset(id: 'light_sky', category: 'Light', colors: [Color(0xFFDCE7FF), Color(0xFFEDF3FF)]),
    _VisualPreset(id: 'light_cream', category: 'Light', colors: [Color(0xFFF4EFE4), Color(0xFFE9DCC8)]),
    _VisualPreset(id: 'seasonal_berry', category: 'Seasonal', colors: [Color(0xFF6E0E35), Color(0xFF3B0A24)]),
  ];
  static const List<_VisualPreset> _effectPresets = [
    _VisualPreset(id: 'Stars', category: 'Classic', colors: [Color(0xFF3C2A78), Color(0xFF5C42A8)], icon: Icons.auto_awesome),
    _VisualPreset(id: 'Glow', category: 'Trending', colors: [Color(0xFF3947A8), Color(0xFF8450D6)], isNew: true),
    _VisualPreset(id: 'Hearts', category: 'Fun', colors: [Color(0xFF5D1E5F), Color(0xFF8E2B79)]),
    _VisualPreset(id: 'Snow', category: 'Seasonal', colors: [Color(0xFF334B8F), Color(0xFF6D84C9)]),
    _VisualPreset(id: 'Balloons', category: 'Fun', colors: [Color(0xFF2652A7), Color(0xFF854CD3)]),
    _VisualPreset(id: 'None', category: 'All', colors: [Color(0xFF3E3E3E), Color(0xFF5A5A5A)]),
  ];
  static const Map<String, List<Color>> _extraThemeGradients = {
    'light_sky': [Color(0xFFDCE7FF), Color(0xFFEDF3FF), Color(0xFFB9C9F3), Color(0xFF8FA3DC)],
    'light_cream': [Color(0xFFF4EFE4), Color(0xFFE9DCC8), Color(0xFFBFA989), Color(0xFF846E55)],
    'seasonal_berry': [Color(0xFF6E0E35), Color(0xFF3B0A24), Color(0xFF1B0918), Color(0xFF09050A)],
  };
  static const Map<String, Color> _extraThemeCoverTint = {
    'light_sky': Color(0xFFB9C9F3),
    'light_cream': Color(0xFFD4C4AA),
    'seasonal_berry': Color(0xFF7D3657),
  };

  @override
  void initState() {
    super.initState();
    _applyTemplate(widget.template);
  }

  void _applyTemplate(EventTemplate? template) {
    if (template == null) return;
    _titleCtrl.text = template.title;
    _descCtrl.text = template.description;
    _coverUrl = template.coverUrl;
    _coverAssetPath = template.coverAssetPath;
    _coverFile = null;
    if (template.themeId != null) {
      _selectedTheme = template.themeId!;
    }
    final now = DateTime.now();
    _date = template.dateTime ??
        DateTime(now.year, now.month, now.day, 19, 0)
            .add(const Duration(days: 7));
    if (_coverUrl != null || _coverAssetPath != null) {
      _effectStyle = 'None';
    }
    if (template.autoLocation) {
      _autoDetectLocation();
    }
    _templateApplied = true;
    if (mounted) {
      setState(() {});
    }
  }

  Future<void> _autoDetectLocation() async {
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) return;
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        return;
      }
      final pos = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.low,
      );
      final placemarks =
          await placemarkFromCoordinates(pos.latitude, pos.longitude);
      if (placemarks.isEmpty) return;
      final p = placemarks.first;
      final parts = <String>[];
      if ((p.locality ?? '').isNotEmpty) parts.add(p.locality!);
      if ((p.administrativeArea ?? '').isNotEmpty) {
        parts.add(p.administrativeArea!);
      }
      if (parts.isNotEmpty) {
        _locationCtrl.text = parts.join(', ');
      } else {
        _locationCtrl.text =
            '${pos.latitude.toStringAsFixed(3)}, ${pos.longitude.toStringAsFixed(3)}';
      }
      if (mounted) setState(() {});
    } catch (_) {
      // Best-effort only.
    }
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _descCtrl.dispose();
    _locationCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickCover() async {
    final file = await _storageSvc.pickImage();
    if (!mounted) return;
    if (file != null) {
      setState(() {
        _coverFile = file;
        _coverUrl = null;
        _coverAssetPath = null;
      });
    }
  }

  Future<void> _openCoverPicker() async {
    if (!_giphySvc.isConfigured) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Missing GIPHY key. Run with --dart-define=GIPHY_API_KEY=YOUR_KEY'),
        ),
      );
      await _pickCover();
      return;
    }

    final picked = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _GiphyPickerSheet(service: _giphySvc),
    );

    if (!mounted || picked == null) return;
    if (picked == '__upload__') {
      await _pickCover();
      return;
    }

    setState(() {
      _coverUrl = picked;
      _coverFile = null;
      _coverAssetPath = null;
    });
  }
  Future<void> _openLocationPicker() async {
    final picked = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _LocationSearchSheet(initialValue: _locationCtrl.text.trim()),
    );
    if (!mounted || picked == null) return;
    setState(() => _locationCtrl.text = picked);
  }
  Future<void> _pickDateAndTime() async {
    final d = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime.now().subtract(const Duration(days: 1)),
      lastDate: DateTime.now().add(const Duration(days: 730)),
    );
    if (!mounted || d == null) return;
    final t = await showTimePicker(context: context, initialTime: TimeOfDay.fromDateTime(_date));
    if (!mounted) return;
    final tt = t ?? TimeOfDay.fromDateTime(_date);
    setState(() {
      _date = DateTime(d.year, d.month, d.day, tt.hour, tt.minute);
    });
  }

  String _chipHint(String chip) {
    switch (chip) {
      case 'Link':
        return 'Paste event link';
      case 'Playlist':
        return 'Paste playlist URL';
      case 'Registry':
        return 'Paste registry URL';
      case 'Dress code':
        return 'e.g. Casual, Cocktail, Black tie';
      case 'Parking':
        return 'Add parking instructions';
      default:
        return 'Add details';
    }
  }

  Future<void> _openCohostPicker() async {
    final ctrl = TextEditingController();
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => StatefulBuilder(
        builder: (context, setSheetState) => Padding(
          padding: EdgeInsets.fromLTRB(
            16,
            16,
            16,
            16 + MediaQuery.of(context).viewInsets.bottom,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Add Cohosts',
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 20),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: ctrl,
                      decoration: const InputDecoration(
                        hintText: 'Type cohost name',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    onPressed: () {
                      final name = ctrl.text.trim();
                      if (name.isEmpty) return;
                      final exists = _cohosts.any(
                        (c) => c.toLowerCase() == name.toLowerCase(),
                      );
                      if (exists) return;
                      setState(() => _cohosts.add(name));
                      setSheetState(() {});
                      ctrl.clear();
                    },
                    style: FilledButton.styleFrom(backgroundColor: Colors.black),
                    child: const Text('Add'),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              if (_cohosts.isEmpty)
                const Text('No cohosts yet.', style: TextStyle(color: Colors.black54))
              else
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: _cohosts
                      .map(
                        (name) => Chip(
                          label: Text(name),
                          onDeleted: () {
                            setState(() => _cohosts.remove(name));
                            setSheetState(() {});
                          },
                        ),
                      )
                      .toList(),
                ),
              const SizedBox(height: 12),
              Align(
                alignment: Alignment.centerRight,
                child: FilledButton(
                  onPressed: () => Navigator.pop(context),
                  style: FilledButton.styleFrom(backgroundColor: Colors.black),
                  child: const Text('Done'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _editChipValue(String chip) async {
    final c = TextEditingController(text: _chipValues[chip] ?? '');
    final value = await showModalBottomSheet<String?>(
      context: context,
      isScrollControlled: true,
      builder: (_) => Padding(
        padding: EdgeInsets.fromLTRB(
          16,
          16,
          16,
          16 + MediaQuery.of(context).viewInsets.bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              chip,
              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 20),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: c,
              keyboardType: chip.contains('Link') || chip == 'Registry' || chip == 'Playlist'
                  ? TextInputType.url
                  : TextInputType.text,
              decoration: InputDecoration(
                hintText: _chipHint(chip),
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                TextButton(
                  onPressed: () => Navigator.pop(context, ''),
                  child: const Text('Clear'),
                ),
                const Spacer(),
                FilledButton(
                  onPressed: () => Navigator.pop(context, c.text.trim()),
                  style: FilledButton.styleFrom(backgroundColor: Colors.black),
                  child: const Text('Done'),
                ),
              ],
            ),
          ],
        ),
      ),
    );

    if (!mounted || value == null) return;
    setState(() {
      if (value.isEmpty) {
        _chipValues.remove(chip);
      } else {
        _chipValues[chip] = value;
      }
    });
  }

  Future<void> _openSettings() async {
    final updated = await Navigator.push<EventRsvpSettings>(
      context,
      MaterialPageRoute(builder: (_) => EventSettingsScreen(initial: _rsvpSettings)),
    );
    if (updated != null) {
      setState(() {
        _rsvpSettings = updated;
      });
    }
  }

  Future<void> _openCapacityPicker() async {
    final c = TextEditingController(
      text: _rsvpSettings.maxCapacity?.toString() ?? '',
    );
    final value = await showModalBottomSheet<int?>(
      context: context,
      builder: (_) => Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Set Spots',
              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 20),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: c,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Total spots',
                hintText: 'e.g. 80',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                TextButton(
                  onPressed: () => Navigator.pop(context, null),
                  child: const Text('No limit'),
                ),
                const Spacer(),
                FilledButton(
                  onPressed: () {
                    final parsed = int.tryParse(c.text.trim());
                    if (parsed == null || parsed <= 0) {
                      Navigator.pop(context, _rsvpSettings.maxCapacity);
                      return;
                    }
                    Navigator.pop(context, parsed);
                  },
                  style: FilledButton.styleFrom(backgroundColor: Colors.black),
                  child: const Text('Done'),
                ),
              ],
            ),
          ],
        ),
      ),
    );

    if (!mounted) return;
    setState(() {
      if (value == null) {
        _rsvpSettings = _rsvpSettings.copyWith(clearMaxCapacity: true);
      } else {
        _rsvpSettings = _rsvpSettings.copyWith(maxCapacity: value);
      }
    });
  }

  String get _slotsLabel {
    final cap = _rsvpSettings.maxCapacity;
    if (cap == null) return 'Spots: Unlimited';
    return '$cap/$cap spots left';
  }

  List<Color> get _activeThemeGradient =>
      _themeGradients[_selectedTheme] ??
      _extraThemeGradients[_selectedTheme] ??
      _themeGradients['home']!;
  Color get _activeCoverTint =>
      _themeCoverTint[_selectedTheme] ??
      _extraThemeCoverTint[_selectedTheme] ??
      _themeCoverTint['home']!;

  Future<void> _openThemePicker() async {
    final picked = await _openPresetPicker(
      title: 'Theme',
      selectedId: _selectedTheme,
      categories: const ['All', 'Dark', 'Trending', 'Fun', 'Light', 'Seasonal'],
      presets: _themePresets,
    );
    if (!mounted || picked == null) return;
    setState(() => _selectedTheme = picked);
  }

  Future<void> _openEffectPicker() async {
    final picked = await _openPresetPicker(
      title: 'Effect',
      selectedId: _effectStyle,
      categories: const ['All', 'Fun', 'Classic', 'Trending', 'Seasonal', 'Sports'],
      presets: _effectPresets,
    );
    if (!mounted || picked == null) return;
    setState(() => _effectStyle = picked);
  }

  Future<String?> _openPresetPicker({
    required String title,
    required String selectedId,
    required List<String> categories,
    required List<_VisualPreset> presets,
  }) async {
    var activeCategory = categories.first;
    return showModalBottomSheet<String>(
      context: context,
      backgroundColor: const Color(0xFF111522),
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      builder: (_) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            final filtered = activeCategory == 'All'
                ? presets
                : presets.where((p) => p.category == activeCategory).toList();
            return SafeArea(
              child: SizedBox(
                height: MediaQuery.of(context).size.height * 0.82,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            title,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                              fontSize: 34,
                            ),
                          ),
                          const Spacer(),
                          const Icon(Icons.casino_outlined, color: Colors.white, size: 28),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        children: categories.map((category) {
                          final selected = activeCategory == category;
                          return InkWell(
                            borderRadius: BorderRadius.circular(999),
                            onTap: () => setSheetState(() => activeCategory = category),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(999),
                                color: Colors.white.withValues(alpha: selected ? 0.2 : 0.08),
                                border: Border.all(
                                  color: selected
                                      ? Colors.white.withValues(alpha: 0.75)
                                      : Colors.transparent,
                                ),
                              ),
                              child: Text(
                                category,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 16,
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 14),
                      Expanded(
                        child: GridView.builder(
                          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 4,
                            mainAxisSpacing: 14,
                            crossAxisSpacing: 14,
                            childAspectRatio: 1,
                          ),
                          itemCount: filtered.length,
                          itemBuilder: (_, i) {
                            final preset = filtered[i];
                            final selected = preset.id == selectedId;
                            return InkWell(
                              borderRadius: BorderRadius.circular(999),
                              onTap: () => Navigator.pop(context, preset.id),
                              child: Stack(
                                children: [
                                  Container(
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      gradient: LinearGradient(
                                        begin: Alignment.topLeft,
                                        end: Alignment.bottomRight,
                                        colors: preset.colors,
                                      ),
                                      border: Border.all(
                                        color: selected ? Colors.white : Colors.white.withValues(alpha: 0.2),
                                        width: selected ? 3 : 1,
                                      ),
                                    ),
                                    child: preset.icon == null
                                        ? null
                                        : Center(
                                            child: Icon(
                                              preset.icon,
                                              color: Colors.white,
                                              size: 22,
                                            ),
                                          ),
                                  ),
                                  if (preset.isNew)
                                    Positioned(
                                      top: 0,
                                      right: 0,
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                                        decoration: BoxDecoration(
                                          color: const Color(0xFFFF2E5F),
                                          borderRadius: BorderRadius.circular(10),
                                        ),
                                        child: const Text(
                                          'NEW',
                                          style: TextStyle(
                                            color: Colors.white,
                                            fontSize: 10,
                                            fontWeight: FontWeight.w800,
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
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  List<Widget> _buildCoverEffects() {
    return const [];
  }

  Future<void> _submit() async {
    if (_titleCtrl.text.trim().isEmpty) return;
    setState(() => _loading = true);
    try {
      final event = EventModel(
        id: '',
        title: _titleCtrl.text.trim(),
        description: _descCtrl.text.trim(),
        hostId: widget.userId,
        hostName: widget.userName,
        cohosts: _cohosts,
        date: _date,
        location: _locationCtrl.text.trim(),
        coverImageUrl: _coverUrl,
        eventStyle: _eventStyle,
        isPublic: _isPublic,
        rsvpSettings: _rsvpSettings,
      );
      final id = await _eventSvc.createEvent(event);
      if (_coverFile != null) {
        final url = await _storageSvc.uploadEventCover(id, _coverFile!);
        await _eventSvc.updateCoverImage(id, url);
      }
      if (mounted) Navigator.pop(context);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_templateApplied && widget.template != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _applyTemplate(widget.template);
        }
      });
    }
    return Scaffold(
      backgroundColor: const Color(0xFF07080E),
      body: Stack(
        children: [
          Positioned.fill(
            child: Image.asset(
              'assets/icons/event_background.png',
              fit: BoxFit.cover,
            ),
          ),
          Positioned.fill(
            child: Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Color(0xAA2D1B45),
                    Color(0xA06C2A4D),
                    Color(0xB0331733),
                    Color(0xE00A0B11),
                  ],
                  stops: [0.0, 0.28, 0.55, 1.0],
                ),
              ),
            ),
          ),
          SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(8, 8, 8, 120),
              child: Column(
                children: [
                  Row(children: [
                    _round(Icons.close, onTap: () => Navigator.pop(context)),
                    const Spacer(),
                    FilledButton(
                      onPressed: _loading ? null : _submit,
                      style: FilledButton.styleFrom(backgroundColor: Colors.black, foregroundColor: Colors.white),
                      child: _loading ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Text('Save'),
                    ),
                  ]),
                  const SizedBox(height: 8),
                  GestureDetector(
                    onTap: () => setState(() => _isPublic = !_isPublic),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: const Color(0xFF334155)),
                        color: const Color(0xFF1E293B),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.public, size: 16, color: Colors.white),
                          const SizedBox(width: 6),
                          Text(
                            _isPublic ? 'Make it public' : 'Private event',
                            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
                          ),
                          const Icon(Icons.chevron_right, color: Colors.white),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  _panel(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      TextField(
                        controller: _titleCtrl,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 14,
                          fontWeight: FontWeight.w900,
                          height: 1.05,
                        ),
                        cursorColor: Colors.white,
                        decoration: const InputDecoration(border: InputBorder.none),
                      ),
                      const SizedBox(height: 6),
                      SizedBox(
                        height: 42,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          itemCount: _styles.length,
                          separatorBuilder: (_, __) => const SizedBox(width: 8),
                          itemBuilder: (_, i) {
                            final s = _styles[i];
                            final on = s == _eventStyle;
                            return GestureDetector(
                              onTap: () => setState(() => _eventStyle = s),
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 14),
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: on
                                      ? const Color(0xFF22C55E)
                                      : const Color(0xFF1E293B),
                                  borderRadius: BorderRadius.circular(999),
                                  border: Border.all(color: const Color(0xFF334155)),
                                ),
                                child: Text(
                                  s,
                                  style: TextStyle(
                                    color: on ? Colors.white : const Color(0xFFCBD5F5),
                                    fontWeight: FontWeight.w700,
                                    fontStyle: s == 'Fancy' ? FontStyle.italic : FontStyle.normal,
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ]),
                  ),
                  const SizedBox(height: 8),
                  GestureDetector(
                    onTap: _openCoverPicker,
                    child: Container(
                      height: 320,
                      width: double.infinity,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(4),
                        color: _activeCoverTint,
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: _buildCoverContent(),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  _line(Icons.calendar_today, '${DateFormat('EEEE, MMM d').format(_date)}\n${DateFormat('h:mma').format(_date).toLowerCase()}', onTap: _pickDateAndTime, trailing: const Icon(Icons.expand_more)),
                  const SizedBox(height: 6),
                  _line(
                    Icons.person,
                    _cohosts.isEmpty
                        ? 'Hosted by (optional) host nickname'
                        : 'Hosted by ${widget.userName} + ${_cohosts.length} cohost${_cohosts.length == 1 ? '' : 's'}',
                    trailing: OutlinedButton(
                      onPressed: _openCohostPicker,
                      style: OutlinedButton.styleFrom(
                        side: BorderSide(color: Colors.white.withValues(alpha: 0.45)),
                        foregroundColor: Colors.white,
                      ),
                      child: const Text('+ Add cohosts'),
                    ),
                    onTap: _openCohostPicker,
                  ),
                  const SizedBox(height: 6),
                  _line(
                    Icons.place,
                    _locationCtrl.text.isEmpty ? 'Location' : _locationCtrl.text,
                    onTap: _openLocationPicker,
                  ),
                  const SizedBox(height: 6),
                  _line(
                    Icons.group,
                    _slotsLabel,
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text('Waitlist', style: TextStyle(color: Colors.white.withValues(alpha: 0.92))),
                        Switch(
                          value: _rsvpSettings.enableWaitlist,
                          onChanged: (v) => setState(
                            () => _rsvpSettings = _rsvpSettings.copyWith(
                              enableWaitlist: v,
                            ),
                          ),
                          activeThumbColor: Colors.black,
                        ),
                      ],
                    ),
                    onTap: _openCapacityPicker,
                  ),
                  const SizedBox(height: 6),
                  _line(Icons.local_offer, _cost == 0 ? 'Cost per person' : 'Cost per person: USD $_cost', onTap: () async {
                    final c = TextEditingController(text: _cost == 0 ? '' : _cost.toString());
                    final value = await showModalBottomSheet<int>(context: context, builder: (_) => Padding(padding: const EdgeInsets.all(16), child: Column(mainAxisSize: MainAxisSize.min, children: [const Text('Chip In', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 20)), const SizedBox(height: 12), TextField(controller: c, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Cost per person', border: OutlineInputBorder())), const SizedBox(height: 12), FilledButton(onPressed: () => Navigator.pop(context, int.tryParse(c.text.trim()) ?? 0), style: FilledButton.styleFrom(backgroundColor: Colors.black), child: const Text('Done'))])));
                    if (value != null) setState(() => _cost = value);
                  }),
                  const SizedBox(height: 6),
                  SizedBox(
                    height: 42,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: _chips.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 8),
                      itemBuilder: (_, i) {
                        final chip = _chips[i];
                        final hasValue = (_chipValues[chip] ?? '').trim().isNotEmpty;
                        return InkWell(
                          borderRadius: BorderRadius.circular(999),
                          onTap: () => _editChipValue(chip),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                            decoration: BoxDecoration(
                              color: hasValue
                                  ? Colors.white.withValues(alpha: 0.2)
                                  : Colors.transparent,
                              border: Border.all(color: Colors.white.withValues(alpha: 0.45)),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              hasValue ? '✓ $chip' : '+ $chip',
                              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  if (_chipValues.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    ..._chipValues.entries.map(
                      (entry) => Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: _line(
                          Icons.label_outline,
                          '${entry.key}: ${entry.value}',
                          onTap: () => _editChipValue(entry.key),
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 6),
                  Text(
                    'Event vibe',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.9),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 6),
                  TextField(
                    controller: _descCtrl,
                    minLines: 5,
                    maxLines: 8,
                    style: const TextStyle(color: Colors.white),
                    cursorColor: Colors.white,
                    decoration: InputDecoration(
                      hintText: 'Green fits, loud laughs, zero awkward silences.',
                      hintStyle: TextStyle(color: Colors.white.withValues(alpha: 0.7)),
                      filled: true,
                      fillColor: const Color(0xFF1E293B),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: const BorderSide(color: Color(0xFF334155)),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: const BorderSide(color: Color(0xFF334155)),
                      ),
                      focusedBorder: const OutlineInputBorder(
                        borderRadius: BorderRadius.all(Radius.circular(16)),
                        borderSide: BorderSide(color: Color(0xFF94A3B8), width: 1.1),
                      ),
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

  Widget _panel({required Widget child}) => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: const Color(0xFF1E293B),
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: const Color(0xFF334155)),
    ),
    child: child,
  );

  Widget _line(IconData icon, String text, {required VoidCallback onTap, Widget? trailing}) {
    return InkWell(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        decoration: BoxDecoration(
          color: const Color(0xFF1E293B),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFF334155)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 18, color: Colors.white),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                text,
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
              ),
            ),
            if (trailing != null) trailing,
          ],
        ),
      ),
    );
  }

  Widget _round(IconData icon, {required VoidCallback onTap}) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(24),
    child: Container(
      width: 48,
      height: 48,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.white.withValues(alpha: 0.12),
        border: Border.all(color: Colors.white.withValues(alpha: 0.45)),
      ),
      child: Icon(icon, size: 28, color: Colors.white),
    ),
  );

  Widget _dock(String label, IconData icon, {required VoidCallback onTap}) => InkWell(
    onTap: onTap,
    child: SizedBox(
      width: 86,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 28, color: Colors.black87),
          const SizedBox(height: 6),
          Text(label, style: const TextStyle(color: Colors.black87, fontWeight: FontWeight.w700)),
        ],
      ),
    ),
  );

  Widget _buildCoverContent() {
    if (_coverFile != null) {
      return Image.file(_coverFile!, fit: BoxFit.cover);
    }
    if (_coverUrl != null) {
      return Image.network(
        _coverUrl!,
        fit: BoxFit.cover,
        loadingBuilder: (context, child, progress) {
          if (progress == null) return child;
          if (_coverAssetPath != null) {
            return Image.asset(_coverAssetPath!, fit: BoxFit.cover);
          }
          return const SizedBox.shrink();
        },
        errorBuilder: (_, __, ___) {
          if (_coverAssetPath != null) {
            return Image.asset(_coverAssetPath!, fit: BoxFit.cover);
          }
          return const SizedBox.shrink();
        },
      );
    }
    if (_coverAssetPath != null) {
      return Image.asset(
        _coverAssetPath!,
        fit: BoxFit.cover,
        gaplessPlayback: true,
      );
    }
    return Center(
      child: Text(
        _titleCtrl.text.toUpperCase(),
        textAlign: TextAlign.center,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 14,
          fontWeight: FontWeight.w900,
          height: 1.0,
          shadows: [Shadow(color: Colors.black45, blurRadius: 6)],
        ),
      ),
    );
  }
}

class _GiphyPickerSheet extends StatefulWidget {
  final GiphyService service;

  const _GiphyPickerSheet({required this.service});

  @override
  State<_GiphyPickerSheet> createState() => _GiphyPickerSheetState();
}

class _GiphyPickerSheetState extends State<_GiphyPickerSheet> {
  final _searchCtrl = TextEditingController();
  List<GiphyGif> _posterItems = const [];
  List<GiphyGif> _gifItems = const [];
  List<GiphyGif> _photoItems = const [];
  bool _loading = true;
  String? _error;
  int _tabIndex = 1; // 0 posters, 1 gifs, 2 photos

  static const List<String> _quickTags = [
    'Trending',
    'Birthday',
    'Elegant',
    'Minimal',
    'Dinner Party',
    'Themed',
    'Chill',
    'Holiday',
  ];

  @override
  void initState() {
    super.initState();
    _loadForCurrentTab();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  List<GiphyGif> get _currentItems {
    if (_tabIndex == 0) return _posterItems;
    if (_tabIndex == 2) return _photoItems;
    return _gifItems;
  }

  Future<void> _loadForCurrentTab() async {
    if (_tabIndex == 0) {
      await _loadPosters();
      return;
    }
    if (_tabIndex == 2) {
      await _loadPhotos();
      return;
    }
    await _loadGifs();
  }

  Future<void> _loadGifs() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final data = await widget.service.trending(limit: 40);
      if (!mounted) return;
      setState(() {
        _gifItems = data;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  Future<void> _loadPosters() async {
    await _loadStaticImagesForTab(
      tab: 0,
      seedPrefix: 'poster-party-invite',
    );
  }

  Future<void> _loadPhotos() async {
    await _loadStaticImagesForTab(
      tab: 2,
      seedPrefix: 'photo-party-lifestyle',
    );
  }

  Future<void> _loadStaticImagesForTab({
    required int tab,
    required String seedPrefix,
    String? query,
  }) async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final stamp = DateTime.now().millisecondsSinceEpoch;
      final q = (query ?? '').trim().isEmpty
          ? seedPrefix
          : '${seedPrefix}_${(query ?? '').trim().replaceAll(RegExp(r'\\s+'), '_')}';
      final data = List<GiphyGif>.generate(40, (i) {
        final seed = Uri.encodeComponent('${q}_${stamp}_$i');
        // Static image URLs (jpg), not GIFs.
        final preview = 'https://picsum.photos/seed/$seed/500/700';
        final original = 'https://picsum.photos/seed/$seed/1000/1400';
        return GiphyGif(
          id: 'static_$seed',
          title: 'Image ${i + 1}',
          previewUrl: preview,
          originalUrl: original,
        );
      });
      if (!mounted) return;
      setState(() {
        if (tab == 0) {
          _posterItems = data;
        } else {
          _photoItems = data;
        }
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  Future<void> _search() async {
    final query = _searchCtrl.text.trim();
    if (query.isEmpty) {
      await _loadForCurrentTab();
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      if (_tabIndex == 0) {
        await _loadStaticImagesForTab(
          tab: 0,
          seedPrefix: 'poster-party-invite',
          query: query,
        );
        return;
      }
      if (_tabIndex == 2) {
        await _loadStaticImagesForTab(
          tab: 2,
          seedPrefix: 'photo-party-lifestyle',
          query: query,
        );
        return;
      }
      final data = await widget.service.search(query, limit: 40);
      if (!mounted) return;
      setState(() {
        _gifItems = data;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  Future<void> _pickQuickTag(String tag) async {
    if (tag.toLowerCase() == 'trending') {
      await _loadForCurrentTab();
      return;
    }
    _searchCtrl.text = tag;
    await _search();
  }

  @override
  Widget build(BuildContext context) {
    return FractionallySizedBox(
      heightFactor: 0.9,
      child: Container(
        decoration: const BoxDecoration(
          color: Color(0xFFE7F3DD),
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: Column(
          children: [
            const SizedBox(height: 10),
            Container(
              width: 58,
              height: 5,
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(40),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 6),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close, size: 30),
                  ),
                  const Spacer(),
                  TextButton.icon(
                    onPressed: () => Navigator.pop(context, '__upload__'),
                    icon: const Icon(Icons.upload),
                    label: const Text('Upload'),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 10),
              child: TextField(
                controller: _searchCtrl,
                onSubmitted: (_) => _search(),
                style: const TextStyle(color: Colors.black, fontSize: 22),
                cursorColor: Colors.black,
                decoration: InputDecoration(
                  hintText: 'Find an image...',
                  hintStyle: TextStyle(color: Colors.black.withValues(alpha: 0.45)),
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: IconButton(
                    icon: const Icon(Icons.arrow_forward),
                    onPressed: _search,
                  ),
                  filled: true,
                  fillColor: Colors.white.withValues(alpha: 0.55),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(999),
                    borderSide: BorderSide(color: Colors.black.withValues(alpha: 0.08)),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(999),
                    borderSide: BorderSide(color: Colors.black.withValues(alpha: 0.08)),
                  ),
                ),
              ),
            ),
            SizedBox(
              height: 42,
              child: ListView.separated(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                scrollDirection: Axis.horizontal,
                itemCount: _quickTags.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (_, i) {
                  final tag = _quickTags[i];
                  final selected = (i == 0 && _searchCtrl.text.trim().isEmpty);
                  return InkWell(
                    onTap: () => _pickQuickTag(tag),
                    borderRadius: BorderRadius.circular(999),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(999),
                        color: Colors.white.withValues(alpha: 0.4),
                        border: selected ? Border.all(color: Colors.black.withValues(alpha: 0.45)) : null,
                      ),
                      child: Text(tag, style: const TextStyle(fontWeight: FontWeight.w700)),
                    ),
                  );
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 0),
              child: Row(
                children: [
                  _tab('Posters', 0),
                  const SizedBox(width: 18),
                  _tab('GIFs', 1),
                  const SizedBox(width: 18),
                  _tab('Photos', 2),
                ],
              ),
            ),
            Expanded(
              child: Builder(
                builder: (_) {
                  if (_loading) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (_error != null) {
                    return Center(
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Text(
                          _error!,
                          textAlign: TextAlign.center,
                        ),
                      ),
                    );
                  }
                  final items = _currentItems;
                  if (items.isEmpty) {
                    return const Center(
                      child: Text(
                        'No results.',
                        style: TextStyle(color: Colors.black),
                      ),
                    );
                  }
                  return GridView.builder(
                    padding: const EdgeInsets.fromLTRB(10, 0, 10, 20),
                    itemCount: items.length,
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      crossAxisSpacing: 8,
                      mainAxisSpacing: 8,
                      childAspectRatio: 0.72,
                    ),
                    itemBuilder: (_, i) {
                      final gif = items[i];
                      return GestureDetector(
                        onTap: () => Navigator.pop(context, gif.originalUrl),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(6),
                          child: Image.network(
                            gif.previewUrl,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => Container(color: Colors.black12),
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 16),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: () => Navigator.pop(context, '__upload__'),
                  style: FilledButton.styleFrom(
                    backgroundColor: Colors.black,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  icon: const Icon(Icons.upload),
                  label: const Text('Upload image'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _tab(String label, int index) {
    final selected = _tabIndex == index;
    return InkWell(
      onTap: () {
        setState(() => _tabIndex = index);
        _loadForCurrentTab();
      },
      child: Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 18,
                fontWeight: selected ? FontWeight.w800 : FontWeight.w500,
              ),
            ),
            const SizedBox(height: 6),
            Container(
              height: 2,
              width: 62,
              color: selected ? Colors.black : Colors.transparent,
            ),
          ],
        ),
      ),
    );
  }
}



class _LocationSuggestion {
  final String title;
  final String subtitle;
  final String fullText;

  const _LocationSuggestion({
    required this.title,
    required this.subtitle,
    required this.fullText,
  });
}

class _LocationSearchSheet extends StatefulWidget {
  final String initialValue;

  const _LocationSearchSheet({required this.initialValue});

  @override
  State<_LocationSearchSheet> createState() => _LocationSearchSheetState();
}

class _LocationSearchSheetState extends State<_LocationSearchSheet> {
  final TextEditingController _searchCtrl = TextEditingController();
  final FocusNode _focusNode = FocusNode();
  Timer? _debounce;

  bool _loading = false;
  String? _error;
  List<_LocationSuggestion> _items = const [];

  @override
  void initState() {
    super.initState();
    _searchCtrl.text = widget.initialValue;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _focusNode.requestFocus();
    });
    if (_searchCtrl.text.trim().isNotEmpty) {
      _search(_searchCtrl.text.trim());
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchCtrl.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _onChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 320), () {
      _search(value.trim());
    });
  }

  Future<void> _search(String query) async {
    if (query.isEmpty) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = null;
        _items = const [];
      });
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final url =
          'https://nominatim.openstreetmap.org/search?format=jsonv2&addressdetails=1&limit=12&q=${Uri.encodeQueryComponent(query)}';
      final res = await http.get(
        Uri.parse(url),
        headers: const {
          'User-Agent': 'SoberSynq/1.0 (LocationSearch)',
          'Accept': 'application/json',
        },
      );

      if (res.statusCode != 200) {
        throw Exception('Location search failed (${res.statusCode})');
      }

      final parsed = jsonDecode(res.body) as List<dynamic>;
      final suggestions = <_LocationSuggestion>[];
      for (final e in parsed) {
        if (e is! Map) continue;
        final map = Map<String, dynamic>.from(e);
        final display = (map['display_name'] ?? '').toString().trim();
        if (display.isEmpty) continue;
        final parts = display.split(',');
        final title = parts.first.trim();
        final subtitle = parts.length > 1 ? parts.skip(1).join(',').trim() : '';
        suggestions.add(
          _LocationSuggestion(
            title: title,
            subtitle: subtitle,
            fullText: display,
          ),
        );
      }

      if (!mounted) return;
      setState(() {
        _items = suggestions;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return FractionallySizedBox(
      heightFactor: 0.9,
      child: Container(
        decoration: const BoxDecoration(
          color: Color(0xFFE7F3DD),
          borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
        ),
        child: SafeArea(
          top: false,
          child: Column(
            children: [
              const SizedBox(height: 8),
              Container(
                width: 60,
                height: 5,
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(20),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 10, 14, 8),
                child: Row(
                  children: [
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.close, size: 30),
                    ),
                    const Expanded(
                      child: Text(
                        'Location',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                      ),
                    ),
                    const SizedBox(width: 46),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 0, 14, 10),
                child: TextField(
                  controller: _searchCtrl,
                  focusNode: _focusNode,
                  onChanged: _onChanged,
                  onSubmitted: (v) => _search(v.trim()),
                  style: const TextStyle(color: Colors.black, fontSize: 34 / 2),
                  cursorColor: Colors.black,
                  decoration: InputDecoration(
                    hintText: 'Find a place...',
                    hintStyle: TextStyle(color: Colors.black.withValues(alpha: 0.45)),
                    prefixIcon: const Icon(Icons.search, size: 30),
                    suffixIcon: _searchCtrl.text.isEmpty
                        ? null
                        : IconButton(
                            onPressed: () {
                              _searchCtrl.clear();
                              _search('');
                              setState(() {});
                            },
                            icon: const Icon(Icons.close),
                          ),
                    filled: true,
                    fillColor: Colors.white.withValues(alpha: 0.46),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(999),
                      borderSide: BorderSide(color: Colors.black.withValues(alpha: 0.35)),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(999),
                      borderSide: BorderSide(color: Colors.black.withValues(alpha: 0.35)),
                    ),
                  ),
                ),
              ),
              Expanded(
                child: Builder(
                  builder: (_) {
                    final query = _searchCtrl.text.trim();
                    if (query.isEmpty) {
                      return const Center(
                        child: Text(
                          'Search a location to see suggestions.',
                          style: TextStyle(color: Colors.black),
                        ),
                      );
                    }

                    if (_loading) {
                      return const Center(child: CircularProgressIndicator());
                    }

                    if (_error != null) {
                      return Center(
                        child: Padding(
                          padding: const EdgeInsets.all(20),
                          child: Text(
                            _error!,
                            textAlign: TextAlign.center,
                          ),
                        ),
                      );
                    }

                    return ListView(
                      children: [
                        ListTile(
                          leading: const Icon(Icons.edit),
                          title: Text(
                            'Use "$query"',
                            style: const TextStyle(
                              color: Colors.black,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          onTap: () => Navigator.pop(context, query),
                        ),
                        const SizedBox(height: 2),
                        ..._items.map(
                          (item) => ListTile(
                            leading: const Icon(Icons.location_on_outlined),
                            title: Text(
                              item.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.black,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            subtitle: item.subtitle.isEmpty
                                ? null
                                : Text(
                                    item.subtitle,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: Colors.black87,
                                    ),
                                  ),
                            onTap: () => Navigator.pop(context, item.fullText),
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
