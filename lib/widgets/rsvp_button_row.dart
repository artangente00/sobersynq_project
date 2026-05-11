import 'package:flutter/material.dart';

import '../models/rsvp_model.dart';

class RsvpButtonRow extends StatefulWidget {
  final String eventId;
  final String userId;
  final String userName;
  final Future<void> Function(RsvpStatus) onRsvp;
  final bool allowMaybe;
  final bool useIcons;

  const RsvpButtonRow({
    super.key,
    required this.eventId,
    required this.userId,
    required this.userName,
    required this.onRsvp,
    this.allowMaybe = true,
    this.useIcons = true,
  });

  @override
  State<RsvpButtonRow> createState() => _RsvpButtonRowState();
}

class _RsvpButtonRowState extends State<RsvpButtonRow> {
  RsvpStatus? _current;
  bool _saving = false;

  Future<void> _tap(RsvpStatus s) async {
    setState(() => _saving = true);
    try {
      await widget.onRsvp(s);
      setState(() => _current = s);
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final children = <Widget>[
      _btn('Going', RsvpStatus.going, const Color(0xFF2A7D4F), '✅'),
      const SizedBox(width: 8),
      if (widget.allowMaybe) ...[
        _btn('Maybe', RsvpStatus.maybe, const Color(0xFF9A6A1E), '❔'),
        const SizedBox(width: 8),
      ],
      _btn('No', RsvpStatus.notGoing, const Color(0xFF9D2D2D), '✖'),
    ];

    return Row(children: children);
  }

  Widget _btn(String label, RsvpStatus s, Color col, String icon) {
    final selected = _current == s;
    return Expanded(
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 160),
        opacity: _saving ? 0.75 : 1,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(999),
            onTap: _saving ? null : () => _tap(s),
            child: Ink(
              padding: const EdgeInsets.symmetric(vertical: 11),
              decoration: BoxDecoration(
                color: selected ? col : const Color(0xFFF4EFE5),
                borderRadius: BorderRadius.circular(999),
                border: Border.all(
                  color: selected ? col : const Color(0xFFE1D8CA),
                ),
              ),
              child: Center(
                child: Text(
                  _saving && selected
                      ? 'Saving...'
                      : widget.useIcons
                          ? '$icon $label'
                          : label,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: selected ? Colors.white : const Color(0xFF3A3A3A),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
