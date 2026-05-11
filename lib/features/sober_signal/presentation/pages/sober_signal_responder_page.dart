import 'dart:async';

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:get/get.dart';

import '../controllers/sober_signal_controller.dart';
import '../../../../core/utils/ui_scale.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:google_fonts/google_fonts.dart';

class SoberSignalResponderPage extends StatefulWidget {
  final String signalId;

  const SoberSignalResponderPage({super.key, required this.signalId});

  @override
  State<SoberSignalResponderPage> createState() =>
      _SoberSignalResponderPageState();
}

class _SoberSignalResponderPageState extends State<SoberSignalResponderPage> {
  static const Color _bg = Color(0xFF0D0C0B);
  static const Color _bg2 = Color(0xFF141311);
  static const Color _bg3 = Color(0xFF1C1A17);
  static const Color _border = Color(0x12FFFFFF);
  static const Color _borderMd = Color(0x1FFFFFFF);
  static const Color _signal = Color(0xFFFF5C1A);
  static const Color _text = Color(0xFFF2EFE8);
  static const Color _text2 = Color(0xFFA8A49C);
  static const Color _text3 = Color(0xFF5E5B55);
  static const Color _green = Color(0xFF2ECC8A);
  static const Color _greenText = Color(0xFF1AA86E);
  static const Color _blue = Color(0xFF4A9EFF);
  static const String _starSvg = r'''
<svg width="28" height="28" viewBox="0 0 28 28" fill="none" xmlns="http://www.w3.org/2000/svg">
  <path d="M14 3L17.5 12H26L19.5 17.5L22.5 26L14 21L5.5 26L8.5 17.5L2 12H10.5Z" fill="white"/>
</svg>
''';

  static const String _compassSvg = r'''
<svg width="56" height="56" viewBox="0 0 56 56" xmlns="http://www.w3.org/2000/svg">
  <circle cx="28" cy="28" r="26" fill="none" stroke="rgba(255,255,255,0.07)" stroke-width="0.5"/>
  <text x="28" y="11" text-anchor="middle" font-size="7" fill="#5E5B55" font-family="DM Mono">N</text>
  <text x="28" y="52" text-anchor="middle" font-size="7" fill="#5E5B55" font-family="DM Mono">S</text>
  <text x="51" y="31" text-anchor="middle" font-size="7" fill="#5E5B55" font-family="DM Mono">E</text>
  <text x="5" y="31" text-anchor="middle" font-size="7" fill="#5E5B55" font-family="DM Mono">W</text>
  <polygon points="28,8 31,28 28,26 25,28" fill="#FF5C1A"/>
  <polygon points="28,48 31,28 28,30 25,28" fill="rgba(255,255,255,0.12)"/>
</svg>
''';

  static const String _successSvg = r'''
<svg width="32" height="32" viewBox="0 0 32 32" fill="none" xmlns="http://www.w3.org/2000/svg">
  <path d="M6 17L13 24L26 10" stroke="#2ECC8A" stroke-width="2.5" stroke-linecap="round" stroke-linejoin="round"/>
</svg>
''';

  int _step = 1;
  int _distanceFeet = 40;
  Timer? _distanceTimer;

  @override
  void dispose() {
    _distanceTimer?.cancel();
    super.dispose();
  }

  void _startDistanceCountdown() {
    _distanceTimer?.cancel();
    _distanceFeet = 40;
    _distanceTimer = Timer.periodic(const Duration(milliseconds: 600), (t) {
      setState(() {
        _distanceFeet = (_distanceFeet - 3).clamp(0, 40);
        if (_distanceFeet == 0) {
          t.cancel();
        }
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<SoberSignalController>();
    final signalRef =
        FirebaseFirestore.instance.collection('sober_signals').doc(widget.signalId);

    return Scaffold(
      backgroundColor: _bg,
      body: SafeArea(
        child: DefaultTextStyle(
          style: GoogleFonts.dmSans(color: _text),
          child: StreamBuilder<DocumentSnapshot>(
            stream: signalRef.snapshots(),
            builder: (context, snap) {
              final data = snap.data?.data() as Map<String, dynamic>? ?? {};
              final eventName = (data['eventName'] ?? 'Event').toString();
              final eventLocation = (data['eventLocation'] ?? '').toString();

              return Padding(
                padding: EdgeInsets.fromLTRB(
                  UiScale.s(20),
                  UiScale.s(12),
                  UiScale.s(20),
                  UiScale.s(24),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        InkWell(
                          onTap: () => Navigator.pop(context),
                          child: const Icon(Icons.arrow_back, color: _text),
                        ),
                        const SizedBox(width: 8),
                        const Text(
                          'Sober Signal',
                          style: TextStyle(
                            color: _text,
                            fontSize: 22,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    Expanded(
                      child: _buildStep(
                        controller: controller,
                        eventName: eventName,
                        eventLocation: eventLocation,
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildStep({
    required SoberSignalController controller,
    required String eventName,
    required String eventLocation,
  }) {
    switch (_step) {
      case 1:
        return _notificationScreen(eventName);
      case 2:
        return _alertDetail(eventName, controller);
      case 3:
        return _enRoute(eventName, eventLocation);
      case 4:
        return _withPerson();
      case 5:
        return _done();
      default:
        return _notificationScreen(eventName);
    }
  }

  Widget _notificationScreen(String eventName) {
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 30, 18, 16),
      decoration: const BoxDecoration(color: _bg),
      child: Column(
        children: [
          Text(
            _timeString(),
            style: const TextStyle(
              color: _text,
              fontSize: 52,
              fontWeight: FontWeight.w300,
              letterSpacing: -2,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            _dateString(),
            style: const TextStyle(color: _text3, fontSize: 13),
          ),
          const SizedBox(height: 24),
          _notificationCard(eventName),
          const Spacer(),
        ],
      ),
    );
  }

  Widget _notificationCard(String eventName) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _bg3,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _signal.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 20,
                height: 20,
                decoration: BoxDecoration(
                  color: _signal,
                  borderRadius: BorderRadius.circular(5),
                ),
                child: Center(
                  child: SvgPicture.string(
                    _starSvg,
                    width: 11,
                    height: 11,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              const Text(
                'SOBERSYNQ',
                style: TextStyle(color: _text2, fontSize: 11),
              ),
              const Spacer(),
              const Text('now', style: TextStyle(color: _text3, fontSize: 10)),
            ],
          ),
          const SizedBox(height: 10),
          const Text(
            'Sober Signal — someone needs support',
            style: TextStyle(
              color: _text,
              fontSize: 14,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Someone nearby at $eventName needs in-person support. Approx. 40 ft away. Anonymous.',
            style: const TextStyle(color: _text2, fontSize: 12, height: 1.5),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: ElevatedButton(
                  onPressed: () => setState(() => _step = 2),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _signal,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: const Text('Respond'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(context),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _bg2,
                    foregroundColor: _text2,
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: const Text('Dismiss'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _alertDetail(String eventName, SoberSignalController controller) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('SOBER SIGNAL ALERT',
            style: GoogleFonts.dmMono(
            color: _text3,
            letterSpacing: 1.4,
            fontSize: 11,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 10),
        _alertCard(eventName),
        const SizedBox(height: 12),
        _directionCard(eventName),
        const SizedBox(height: 12),
        _infoBlock(
          title: 'BEFORE YOU GO',
          lines: const [
            'You don\'t need to know this person',
            'A calm presence is enough',
            'You can leave if you feel unsafe',
          ],
        ),
        const Spacer(),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: () async {
              await controller.respondToSignal(widget.signalId);
              setState(() => _step = 3);
              _startDistanceCountdown();
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: _signal,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            child: const Text('I\'m heading over now'),
          ),
        ),
        const SizedBox(height: 8),
        TextButton(
          onPressed: () => setState(() => _step = 1),
          style: TextButton.styleFrom(foregroundColor: _text3),
          child: const Text('Not available right now'),
        ),
      ],
    );
  }

  Widget _enRoute(String eventName, String eventLocation) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _comingCard(
          title: 'Thank you for responding',
          subtitle: 'The person has been notified you\'re coming',
        ),
        const SizedBox(height: 12),
        _directionCard(eventName, distance: _distanceFeet),
        const SizedBox(height: 12),
        _infoBlock(
          title: 'WHEN YOU ARRIVE',
          numbered: true,
          lines: const [
            'Introduce yourself calmly',
            'Ask how you can help',
            'Stay with them if needed',
            'Call 911 if there\'s immediate danger',
          ],
        ),
        const Spacer(),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: () => setState(() => _step = 4),
            style: ElevatedButton.styleFrom(
              backgroundColor: _green.withValues(alpha: 0.2),
              foregroundColor: _green,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            child: const Text('I\'ve found them'),
          ),
        ),
        const SizedBox(height: 8),
        TextButton(
          onPressed: () => setState(() => _step = 1),
          style: TextButton.styleFrom(foregroundColor: _text3),
          child: const Text('Can\'t reach them'),
        ),
      ],
    );
  }

  Widget _withPerson() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _comingCard(
          title: 'You\'re with them now',
          subtitle: 'Signal stays active until they resolve it',
        ),
        const SizedBox(height: 12),
        _supportLineCard(),
        const SizedBox(height: 12),
        _emergencyCard(),
        const Spacer(),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: () => setState(() => _step = 5),
            style: ElevatedButton.styleFrom(
              backgroundColor: _bg3,
              foregroundColor: _text,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            child: const Text('They\'re okay — sign off'),
          ),
        ),
      ],
    );
  }

  Widget _done() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Center(
          child: Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              color: _green.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(36),
              border: Border.all(color: _green.withValues(alpha: 0.3)),
            ),
            child: Center(
              child: SvgPicture.string(
                _successSvg,
                width: 30,
                height: 30,
              ),
            ),
          ),
        ),
        const SizedBox(height: 16),
        const Text(
          'Thank you for showing up',
          style: TextStyle(
            color: _text,
            fontSize: 16,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 6),
        const Text(
          'Your response made a real difference. Interaction logged anonymously.',
          style: TextStyle(color: _text3, fontSize: 12, height: 1.6),
        ),
        const SizedBox(height: 16),
        _summaryCard(),
        const SizedBox(height: 16),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: () => Navigator.pop(context),
            style: ElevatedButton.styleFrom(
              backgroundColor: _blue.withValues(alpha: 0.2),
              foregroundColor: _blue,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            child: const Text('Back to event'),
          ),
        ),
      ],
    );
  }

  Widget _alertCard(String eventName) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _bg3,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _signal.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: _signal,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Center(
                  child: SvgPicture.string(
                    _starSvg,
                    width: 18,
                    height: 18,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: const [
                    Text(
                      'Someone needs in-person support',
                      style: TextStyle(
                        color: _text,
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Anonymous · just now',
                      style: TextStyle(color: _text3, fontSize: 11),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              _pill(eventName),
              _pill('~40 ft away'),
              _pill('Anonymous', neutral: true),
            ],
          ),
        ],
      ),
    );
  }

  Widget _directionCard(String eventName, {int? distance}) {
    final dist = distance ?? 40;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _bg3,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _border),
      ),
      child: Row(
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: _bg,
              borderRadius: BorderRadius.circular(32),
              border: Border.all(color: _borderMd),
            ),
            child: Center(
              child: SvgPicture.string(
                _compassSvg,
                width: 56,
                height: 56,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'NE · ~${dist} ft',
                  style: const TextStyle(
                    color: _text,
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 2),
                const Text(
                  'Near the main stage',
                  style: TextStyle(color: _text3, fontSize: 11),
                ),
                const SizedBox(height: 2),
                const Text(
                  'Look for a flashing screen',
                  style: TextStyle(color: _text3, fontSize: 11),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _supportLineCard() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _bg3,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'SOBERSYNQ AI SUPPORT LINE',
            style: GoogleFonts.dmMono(
              color: _text3,
              fontSize: 10,
              letterSpacing: 1.0,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'If they need to talk to someone, the AI support line is available 24/7.',
            style: TextStyle(color: _text2, fontSize: 12, height: 1.6),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: _bg,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: _border),
            ),
            child: Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: _blue.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: _blue.withValues(alpha: 0.25)),
                  ),
                  child: const Icon(Icons.phone, color: _blue, size: 16),
                ),
                const SizedBox(width: 10),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: const [
                    Text(
                      '(570) 600-6458',
                      style: TextStyle(
                        color: _text,
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'SOBERSYNQ AI support · 24/7',
                      style: TextStyle(color: _text3, fontSize: 11),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _emergencyCard() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _bg3,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'EMERGENCY RESOURCES',
            style: GoogleFonts.dmMono(
              color: _text3,
              fontSize: 10,
              letterSpacing: 1.0,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 8),
          _resourceRow('Suicide & Crisis Lifeline', '988', _signal),
          const SizedBox(height: 6),
          Divider(color: _border, height: 1),
          const SizedBox(height: 6),
          _resourceRow('Emergency services', '911', Colors.redAccent),
        ],
      ),
    );
  }

  Widget _summaryCard() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _bg3,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'YOUR CONTRIBUTION',
            style: GoogleFonts.dmMono(
              color: _text3,
              letterSpacing: 1.0,
              fontSize: 10,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 8),
          _summaryRow('Response time', '~28 sec'),
          _summaryRow('Distance covered', '~40 ft'),
          _summaryRow('Outcome', 'Resolved', accent: _green),
          _summaryRow('Identity', 'Anonymous', accent: _green),
        ],
      ),
    );
  }

  Widget _summaryRow(String label, String value, {Color? accent}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(color: _text3, fontSize: 12),
            ),
          ),
          Text(
            value,
            style: TextStyle(
              color: accent ?? _text,
              fontWeight: FontWeight.w600,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  Widget _resourceRow(String label, String value, Color accent) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: const TextStyle(color: _text2, fontSize: 12)),
        Text(
          value,
          style: TextStyle(
            color: accent,
            fontWeight: FontWeight.w600,
            fontSize: 12,
          ),
        ),
      ],
    );
  }

  Widget _comingCard({required String title, required String subtitle}) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _green.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _green.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: _green,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: const TextStyle(color: _greenText, fontSize: 11),
          ),
        ],
      ),
    );
  }

  Widget _pill(String label, {bool neutral = false}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: neutral ? _bg3 : _signal.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: neutral ? _border : _signal.withValues(alpha: 0.35),
        ),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: neutral ? _text2 : _signal,
          fontSize: 11,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Widget _infoBlock({
    required String title,
    required List<String> lines,
    bool numbered = false,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _bg3,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: GoogleFonts.dmMono(
              color: _text3,
              fontSize: 10,
              letterSpacing: 1.0,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 8),
          for (var i = 0; i < lines.length; i++)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (numbered)
                    Text(
                      '${i + 1}',
                      style: const TextStyle(
                        color: _signal,
                        fontWeight: FontWeight.w600,
                      ),
                    )
                  else
                    const Text('·', style: TextStyle(color: _text3)),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      lines[i],
                      style: const TextStyle(color: _text2, fontSize: 12),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _compass() {
    return Container(
      width: 64,
      height: 64,
      decoration: BoxDecoration(
        color: _bg,
        borderRadius: BorderRadius.circular(32),
        border: Border.all(color: _borderMd),
      ),
      child: Stack(
        alignment: Alignment.center,
        children: const [
          Positioned(top: 6, child: Text('N', style: TextStyle(color: _text3, fontSize: 8))),
          Positioned(bottom: 6, child: Text('S', style: TextStyle(color: _text3, fontSize: 8))),
          Positioned(right: 6, child: Text('E', style: TextStyle(color: _text3, fontSize: 8))),
          Positioned(left: 6, child: Text('W', style: TextStyle(color: _text3, fontSize: 8))),
          Icon(Icons.navigation, color: _signal, size: 18),
        ],
      ),
    );
  }

  String _timeString() {
    final now = DateTime.now();
    final hour = now.hour % 12 == 0 ? 12 : now.hour % 12;
    final minute = now.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }

  String _dateString() {
    const days = ['Sunday','Monday','Tuesday','Wednesday','Thursday','Friday','Saturday'];
    const months = ['January','February','March','April','May','June','July','August','September','October','November','December'];
    final now = DateTime.now();
    return '${days[now.weekday % 7]}, ${months[now.month - 1]} ${now.day}';
  }
}















