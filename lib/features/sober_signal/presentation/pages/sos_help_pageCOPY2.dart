// lib/features/sober_signal/presentation/pages/sos_help_page.dart

import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:geolocator/geolocator.dart' as geo;

class SosHelpPage extends StatefulWidget {
  final String eventId;
  final String signalId; // SOS document id
  final double lat; // SOS sender latitude
  final double lng; // SOS sender longitude

  const SosHelpPage({
    super.key,
    required this.eventId,
    required this.signalId,
    required this.lat,
    required this.lng,
  });

  @override
  State<SosHelpPage> createState() => _SosHelpPageState();
}

class _SosHelpPageState extends State<SosHelpPage> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  GoogleMapController? _mapController;

  // Made this mutable so we *can* change the SOS pin later if needed.
  late LatLng _sosPosition; // user 1 (SOS sender)
  LatLng? _helperPosition; // user 2 (this device)

  StreamSubscription<geo.Position>? _positionSub;

  BitmapDescriptor? _sosIcon;
  BitmapDescriptor? _helperIcon;

  @override
  void initState() {
    super.initState();
    _sosPosition = LatLng(widget.lat, widget.lng);

    // Debug log
    // ignore: avoid_print
    print(
      'SOS Help PAGE init – sosLat=${widget.lat}, sosLng=${widget.lng}, '
      'eventId=${widget.eventId}, signalId=${widget.signalId}',
    );

    _loadMarkerIcons();
    _startLocationTracking();
  }

  @override
  void dispose() {
    _positionSub?.cancel();
    _mapController?.dispose();
    super.dispose();
  }

  // ────────────────────────────────────────────
  // MARKER ICONS WITH LABELS
  // ────────────────────────────────────────────

  Future<void> _loadMarkerIcons() async {
    final sos = await _createLabelMarker('SOS', Colors.red);
    final helper = await _createLabelMarker('YOU', Colors.blue);

    if (!mounted) return;
    setState(() {
      _sosIcon = sos;
      _helperIcon = helper;
    });
  }

  Future<BitmapDescriptor> _createLabelMarker(String label, Color color) async {
    const double size = 100; // canvas size
    const double radius = 35;

    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    const center = Offset(size / 2, size / 2);

    // Background circle
    final paint = Paint()..color = color;
    canvas.drawCircle(center, radius, paint);

    // Text
    final textPainter = TextPainter(
      textDirection: TextDirection.ltr,
      textAlign: TextAlign.center,
      text: TextSpan(
        text: label,
        style: const TextStyle(
          fontSize: 22,
          fontWeight: FontWeight.bold,
          color: Colors.white,
        ),
      ),
    );

    textPainter.layout(minWidth: 0, maxWidth: size);
    final offset = Offset(
      center.dx - textPainter.width / 2,
      center.dy - textPainter.height / 2,
    );
    textPainter.paint(canvas, offset);

    final picture = recorder.endRecording();
    final img = await picture.toImage(size.toInt(), size.toInt());
    final bytes = await img.toByteData(format: ui.ImageByteFormat.png);

    return BitmapDescriptor.fromBytes(bytes!.buffer.asUint8List());
  }

  // ────────────────────────────────────────────
  // LIVE LOCATION TRACKING FOR HELPER (USER 2)
  // ────────────────────────────────────────────

  Future<void> _startLocationTracking() async {
    try {
      final serviceEnabled = await geo.Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        // ignore: avoid_print
        print('SOS Help: location services disabled');
        return;
      }

      geo.LocationPermission permission =
          await geo.Geolocator.checkPermission();
      if (permission == geo.LocationPermission.denied) {
        permission = await geo.Geolocator.requestPermission();
      }
      if (permission == geo.LocationPermission.denied ||
          permission == geo.LocationPermission.deniedForever) {
        // ignore: avoid_print
        print('SOS Help: location permission denied');
        return;
      }

      // Start listening for position updates
      _positionSub =
          geo.Geolocator.getPositionStream(
            locationSettings: const geo.LocationSettings(
              accuracy: geo.LocationAccuracy.high,
              distanceFilter: 5, // meters before another update
            ),
          ).listen((pos) {
            final helper = LatLng(pos.latitude, pos.longitude);

            // ignore: avoid_print
            print('SOS Help: helper position update = $helper');

            setState(() {
              _helperPosition = helper;
            });

            _fitMapToBothMarkers();
          });
    } catch (e) {
      // ignore: avoid_print
      print('SOS Help: error starting location tracking: $e');
    }
  }

  /// Adjust camera so both SOS + helper markers are visible.
  /// (Always fits both, even if they are very far apart.)
  Future<void> _fitMapToBothMarkers() async {
    if (_mapController == null || _helperPosition == null) return;

    final h = _helperPosition!;
    final s = _sosPosition;

    // Compute bounds that include both SOS + helper
    final southWest = LatLng(
      math.min(h.latitude, s.latitude),
      math.min(h.longitude, s.longitude),
    );
    final northEast = LatLng(
      math.max(h.latitude, s.latitude),
      math.max(h.longitude, s.longitude),
    );

    final bounds = LatLngBounds(southwest: southWest, northeast: northEast);

    // Debug log
    // ignore: avoid_print
    print('SOS Help: fitting map to both markers: helper=$h, sos=$s');

    await _mapController!.animateCamera(
      CameraUpdate.newLatLngBounds(bounds, 80),
    );
  }

  Set<Marker> _buildMarkers() {
    final markers = <Marker>{
      Marker(
        markerId: const MarkerId('sos'),
        position: _sosPosition,
        infoWindow: const InfoWindow(title: 'SOS location'),
        icon:
            _sosIcon ??
            BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueRed),
      ),
    };

    if (_helperPosition != null) {
      markers.add(
        Marker(
          markerId: const MarkerId('me'),
          position: _helperPosition!,
          infoWindow: const InfoWindow(title: 'Your location'),
          icon:
              _helperIcon ??
              BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueAzure),
        ),
      );
    }

    return markers;
  }

  @override
  Widget build(BuildContext context) {
    final CollectionReference messagesRef = _firestore
        .collection('sober_events')
        .doc(widget.eventId)
        .collection('sos_signals')
        .doc(widget.signalId)
        .collection('messages');

    final Query messagesQuery = messagesRef.orderBy(
      'createdAt',
      descending: true,
    );

    return Scaffold(
      appBar: AppBar(title: const Text('SOS Help')),
      body: Column(
        children: [
          // ────────────── MAP ──────────────
          Expanded(
            flex: 2,
            child: GoogleMap(
              mapType: MapType.normal,
              initialCameraPosition: CameraPosition(
                target: _sosPosition,
                zoom: 17,
              ),
              markers: _buildMarkers(),
              myLocationButtonEnabled: false,
              zoomControlsEnabled: true,
              onMapCreated: (controller) async {
                _mapController = controller;

                await controller.animateCamera(
                  CameraUpdate.newLatLngZoom(_sosPosition, 17),
                );

                // ignore: avoid_print
                print(
                  'GoogleMap onMapCreated – camera moved to $_sosPosition (SOS)',
                );

                _fitMapToBothMarkers();
              },
            ),
          ),

          // ────────────── CHAT ──────────────
          Expanded(
            flex: 3,
            child: Container(
              padding: const EdgeInsets.all(12),
              color: Colors.black.withOpacity(0.4),
              child: _ChatSection(
                firestore: _firestore,
                auth: _auth,
                messagesRef: messagesRef,
                messagesQuery: messagesQuery,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ────────────────────────────────────────────
// CHAT SECTION
// ────────────────────────────────────────────

class _ChatSection extends StatefulWidget {
  final FirebaseFirestore firestore;
  final FirebaseAuth auth;
  final CollectionReference messagesRef;
  final Query messagesQuery;

  const _ChatSection({
    required this.firestore,
    required this.auth,
    required this.messagesRef,
    required this.messagesQuery,
  });

  @override
  State<_ChatSection> createState() => _ChatSectionState();
}

class _ChatSectionState extends State<_ChatSection> {
  final TextEditingController _textCtrl = TextEditingController();

  @override
  void dispose() {
    _textCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Chat with your sober ally',
          style: TextStyle(
            color: Colors.white,
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 8),

        Expanded(
          child: StreamBuilder<QuerySnapshot>(
            stream: widget.messagesQuery.snapshots(),
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return const Center(
                  child: Text(
                    'Can’t load messages (permissions).',
                    style: TextStyle(color: Colors.white),
                  ),
                );
              }

              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }

              final docs = snapshot.data?.docs ?? [];

              if (docs.isEmpty) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16.0),
                    child: Text(
                      'Start the conversation so they know you’re on your way or available.',
                      style: TextStyle(color: Colors.white.withOpacity(0.8)),
                      textAlign: TextAlign.center,
                    ),
                  ),
                );
              }

              return ListView.builder(
                reverse: true,
                itemCount: docs.length,
                itemBuilder: (context, index) {
                  final data = docs[index].data() as Map<String, dynamic>;
                  final fromName = data['fromName'] ?? 'Ally';
                  final text = data['text'] ?? '';
                  final fromUid = data['fromUid'] ?? '';
                  final isMe = widget.auth.currentUser?.uid == fromUid;

                  return Align(
                    alignment: isMe
                        ? Alignment.centerRight
                        : Alignment.centerLeft,
                    child: Container(
                      margin: const EdgeInsets.symmetric(
                        vertical: 4,
                        horizontal: 4,
                      ),
                      padding: const EdgeInsets.symmetric(
                        vertical: 8,
                        horizontal: 12,
                      ),
                      decoration: BoxDecoration(
                        color: isMe ? Colors.deepPurpleAccent : Colors.white10,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (!isMe)
                            Text(
                              fromName,
                              style: TextStyle(
                                color: Colors.white.withOpacity(0.7),
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          if (!isMe) const SizedBox(height: 2),
                          Text(
                            text,
                            style: const TextStyle(color: Colors.white),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ),

        const SizedBox(height: 8),

        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _textCtrl,
                minLines: 1,
                maxLines: 3,
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  hintText: 'Send a supportive message…',
                  hintStyle: TextStyle(color: Colors.white.withOpacity(0.6)),
                  filled: true,
                  fillColor: Colors.black.withOpacity(0.3),
                  border: const OutlineInputBorder(),
                  enabledBorder: const OutlineInputBorder(
                    borderSide: BorderSide(color: Colors.white24),
                  ),
                  focusedBorder: const OutlineInputBorder(
                    borderSide: BorderSide(color: Colors.white70),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            IconButton(
              icon: const Icon(Icons.send, color: Colors.white),
              onPressed: _sendMessage,
            ),
          ],
        ),
      ],
    );
  }

  Future<void> _sendMessage() async {
    final text = _textCtrl.text.trim();
    if (text.isEmpty) return;

    final user = widget.auth.currentUser;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('You must be logged in to chat.')),
      );
      return;
    }

    String fromName = 'You';
    try {
      final userDoc = await widget.firestore
          .collection('users')
          .doc(user.uid)
          .get();
      if (userDoc.exists) {
        final data = userDoc.data() as Map<String, dynamic>;
        fromName = data['displayName'] ?? fromName;
      }
    } catch (_) {
      // ignore lookup failure
    }

    await widget.messagesRef.add({
      'fromUid': user.uid,
      'fromName': fromName,
      'text': text,
      'createdAt': FieldValue.serverTimestamp(),
    });

    _textCtrl.clear();
  }
}
