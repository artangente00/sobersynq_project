import 'package:flutter/material.dart';

import '../../models/event_model.dart';

class EventSettingsScreen extends StatefulWidget {
  final EventRsvpSettings initial;

  const EventSettingsScreen({super.key, required this.initial});

  @override
  State<EventSettingsScreen> createState() => _EventSettingsScreenState();
}

class _EventSettingsScreenState extends State<EventSettingsScreen> {
  late EventRsvpSettings _settings;

  @override
  void initState() {
    super.initState();
    _settings = widget.initial;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF1EEE8),
      appBar: AppBar(
        title: const Text('Event Settings'),
        backgroundColor: Colors.transparent,
        foregroundColor: const Color(0xFF1A1A1A),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
        children: [
          _section(
            title: 'RSVPs',
            child: Column(
              children: [
                _row(
                  'Max Capacity',
                  subtitle: _settings.maxCapacity == null
                      ? 'None (unlimited spots)'
                      : '${_settings.maxCapacity} guests',
                  trailing: TextButton(
                    onPressed: _editCapacity,
                    child: const Text('Edit'),
                  ),
                ),
                _toggle(
                  'Enable Waitlist',
                  _settings.enableWaitlist,
                  onChanged: (v) {
                    setState(() {
                      _settings = _settings.copyWith(enableWaitlist: v);
                    });
                  },
                ),
                _row(
                  'Plus ones',
                  subtitle: 'Up to ${_settings.plusOnes}',
                  trailing: DropdownButton<int>(
                    value: _settings.plusOnes,
                    underline: const SizedBox.shrink(),
                    items: List.generate(6, (i) => i)
                        .map(
                          (n) => DropdownMenuItem<int>(
                            value: n,
                            child: Text('Up to $n'),
                          ),
                        )
                        .toList(),
                    onChanged: (v) {
                      if (v == null) return;
                      setState(() {
                        _settings = _settings.copyWith(plusOnes: v);
                      });
                    },
                  ),
                ),
                _toggle(
                  'Require names',
                  _settings.requireGuestNames,
                  onChanged: (v) {
                    setState(() {
                      _settings = _settings.copyWith(requireGuestNames: v);
                    });
                  },
                ),
                _toggle(
                  'Allow Guests to Invite Mutuals',
                  _settings.allowGuestsInviteMutuals,
                  onChanged: (v) {
                    setState(() {
                      _settings = _settings.copyWith(allowGuestsInviteMutuals: v);
                    });
                  },
                ),
                _row(
                  'RSVP Button Style',
                  trailing: SegmentedButton<String>(
                    showSelectedIcon: false,
                    segments: const [
                      ButtonSegment(value: 'icons', label: Text('Icons')),
                      ButtonSegment(value: 'text', label: Text('Text')),
                    ],
                    selected: {_settings.rsvpButtonStyle},
                    onSelectionChanged: (values) {
                      setState(() {
                        _settings = _settings.copyWith(rsvpButtonStyle: values.first);
                      });
                    },
                  ),
                ),
                _toggle(
                  'Guests can RSVP "Maybe"',
                  _settings.allowMaybeRsvp,
                  onChanged: (v) {
                    setState(() {
                      _settings = _settings.copyWith(allowMaybeRsvp: v);
                    });
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, _settings),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF111111),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            ),
            child: const Text('Save Settings'),
          ),
        ],
      ),
    );
  }

  Future<void> _editCapacity() async {
    final ctrl = TextEditingController(
      text: _settings.maxCapacity?.toString() ?? '',
    );

    final result = await showDialog<int?>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Max Capacity'),
          content: TextField(
            controller: ctrl,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              hintText: 'Leave blank for unlimited',
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, null),
              child: const Text('Unlimited'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                final parsed = int.tryParse(ctrl.text.trim());
                Navigator.pop(context, parsed);
              },
              child: const Text('Save'),
            ),
          ],
        );
      },
    );

    setState(() {
      _settings = _settings.copyWith(
        maxCapacity: result,
        clearMaxCapacity: result == null,
      );
    });
  }

  Widget _section({required String title, required Widget child}) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE3DED4)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: Color(0xFF1A1A1A),
              ),
            ),
            const SizedBox(height: 8),
            child,
          ],
        ),
      ),
    );
  }

  Widget _row(String title, {String? subtitle, Widget? trailing}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF222222),
                  ),
                ),
                if (subtitle != null)
                  Text(
                    subtitle,
                    style: const TextStyle(color: Color(0xFF4F4B45)),
                  ),
              ],
            ),
          ),
          if (trailing != null) trailing,
        ],
      ),
    );
  }

  Widget _toggle(String title, bool value, {required ValueChanged<bool> onChanged}) {
    return _row(
      title,
      trailing: Switch.adaptive(value: value, onChanged: onChanged),
    );
  }
}
