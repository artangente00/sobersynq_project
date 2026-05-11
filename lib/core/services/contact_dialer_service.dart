import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_contacts/flutter_contacts.dart';
import 'package:flutter_phone_direct_caller/flutter_phone_direct_caller.dart';
import 'package:url_launcher/url_launcher.dart';

class ContactDialerService {
  /// Regex patterns that signal a messaging/chat intent.
  static final _messagePatterns = [
    // "send a message to Jim", "message Jim", "text Jim", "chat with Jim"
    RegExp(
      r'\b(?:send\s+(?:a\s+)?(?:message|msg|text)\s+to|message|text|chat\s+with)\s+(.+)',
      caseSensitive: false,
    ),
    // "say hello to Jim", "say hi to Jim", "say something to Jim"
    RegExp(
      r'\bsay\s+\S+\s+to\s+(.+)',
      caseSensitive: false,
    ),
    // "tell Jim ...", "write to Jim", "write Jim"
    RegExp(
      r'\b(?:tell|write\s+(?:to\s+)?)\s+(.+?)(?:\s+(?:that|about|to)\b.*)?$',
      caseSensitive: false,
    ),
    // "open chat with Jim", "open a chat with Jim"
    RegExp(
      r'\bopen\s+(?:a\s+)?chat\s+with\s+(.+)',
      caseSensitive: false,
    ),
  ];

  /// Extract a name from the user message if it contains a messaging intent.
  /// Returns null if no messaging intent is detected.
  static String? extractMessageTarget(String message) {
    final cleaned = message.trim().replaceAll(RegExp(r'[?.!]$'), '');
    for (final pattern in _messagePatterns) {
      final match = pattern.firstMatch(cleaned);
      if (match != null) {
        var name = match
            .group(1)!
            .trim()
            .replaceAll(
              RegExp(
                r'^(please|can you|for me|my)\s+',
                caseSensitive: false,
              ),
              '',
            )
            .trim();
        // Trim trailing clause words (that, about, to, and, saying, ...)
        name = name
            .replaceAll(
              RegExp(
                r'\s+(?:that|about|to|and|saying|to\s+say)\b.*$',
                caseSensitive: false,
              ),
              '',
            )
            .trim();
        // Cap at 3 words max — contact names are not full sentences.
        final words = name.split(RegExp(r'\s+'));
        if (words.length > 3) name = words.take(3).join(' ');
        if (name.isNotEmpty) return name;
      }
    }
    return null;
  }

  /// Regex patterns that signal a call intent.
  static final _callPatterns = [
    RegExp(r'\bcall\s+(.+)', caseSensitive: false),
    RegExp(r'\bdial\s+(.+)', caseSensitive: false),
    RegExp(r'\bphone\s+(.+)', caseSensitive: false),
    RegExp(r'\bring\s+(.+)', caseSensitive: false),
  ];

  /// Extract a name from the user message if it contains a call intent.
  /// Returns null if no call intent is detected.
  static String? extractCallTarget(String message) {
    final cleaned = message.trim().replaceAll(RegExp(r'[?.!]$'), '');
    for (final pattern in _callPatterns) {
      final match = pattern.firstMatch(cleaned);
      if (match != null) {
        final raw = match.group(1)!.trim();
        // Strip leading filler words.
        final name = raw
            .replaceAll(
              RegExp(
                r'^(please|can you|for me|my|him|her|them)\s+',
                caseSensitive: false,
              ),
              '',
            )
            .trim();
        if (name.isNotEmpty) return name;
      }
    }
    return null;
  }

  /// Search device contacts for [name]. Returns the best match or null.
  /// Requests read-only contacts permission if not already granted.
  static Future<Contact?> findContact(String name) async {
    try {
      final granted = await FlutterContacts.requestPermission(readonly: true);
      if (!granted) return null;

      final contacts = await FlutterContacts.getContacts(
        withProperties: true,
        withPhoto: false,
      );

      final query = name.toLowerCase();
      Contact? bestMatch;
      int bestScore = 0;

      for (final contact in contacts) {
        if (contact.phones.isEmpty) continue;
        final displayName = contact.displayName.toLowerCase();

        // Exact match wins immediately.
        if (displayName == query) return contact;

        int score = 0;
        if (displayName.startsWith(query)) {
          score = 2;
        } else if (displayName.contains(query)) {
          score = 1;
        }

        if (score > bestScore) {
          bestScore = score;
          bestMatch = contact;
        }
      }
      return bestMatch;
    } catch (e) {
      debugPrint('[ContactDialer] search error: $e');
      return null;
    }
  }

  static const _dialerChannel = MethodChannel('celion/dialer');

  /// Initiates a phone call to [phoneNumber].
  ///
  /// On Android: uses FlutterPhoneDirectCaller (ACTION_CALL + CALL_PHONE
  /// permission) — calls directly with no dialer UI. Falls back to the
  /// TelecomManager MethodChannel (ACTION_DIAL, no chooser) if the direct
  /// call fails.
  /// On iOS: opens Phone.app via tel: URI — system shows a one-tap "Call?" sheet.
  static Future<bool> dial(String phoneNumber) async {
    if (!kIsWeb && Platform.isAndroid) {
      try {
        final ok = await FlutterPhoneDirectCaller.callNumber(phoneNumber);
        return ok ?? false;
      } catch (e) {
        debugPrint('[ContactDialer] direct call error: $e — falling back to dialer');
      }
      // Fallback: open default dialer without chooser.
      try {
        final ok = await _dialerChannel.invokeMethod<bool>(
          'dial',
          {'number': phoneNumber},
        );
        return ok ?? false;
      } catch (e) {
        debugPrint('[ContactDialer] MethodChannel dial error: $e');
      }
    }
    // iOS (and web/desktop fallback).
    final uri = Uri(scheme: 'tel', path: phoneNumber);
    try {
      return await launchUrl(uri);
    } catch (e) {
      debugPrint('[ContactDialer] url_launcher dial error: $e');
      return false;
    }
  }

  /// Returns the primary number: first mobile number, or first number if none.
  static String primaryNumber(Contact contact) {
    final mobile = contact.phones.firstWhere(
      (p) => p.label == PhoneLabel.mobile,
      orElse: () => contact.phones.first,
    );
    return mobile.number;
  }
}
