import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import 'active_sober_dating/active_sober_dating_page.dart';
import 'onboarding/sober_dating_onboarding_page.dart';

/// Checks the `dating_waitlist_sober_dating` table for the current user.
/// If a record exists → [ActiveSoberDatingPage].
/// Otherwise → [SoberDatingOnboardingPage].
class SoberDatingRouter extends StatefulWidget {
  const SoberDatingRouter({super.key});

  @override
  State<SoberDatingRouter> createState() => _SoberDatingRouterState();
}

class _SoberDatingRouterState extends State<SoberDatingRouter> {
  late Future<bool> _waitlistCheck;

  @override
  void initState() {
    super.initState();
    _waitlistCheck = _checkDatingWaitlist();
  }

  Future<bool> _checkDatingWaitlist() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return false;

    final doc = await FirebaseFirestore.instance
        .collection('dating_waitlist_sober_dating')
        .doc(uid)
        .get();

    return doc.exists;
  }

  void _onOnboardingComplete() {
    setState(() {
      _waitlistCheck = Future<bool>.value(true);
    });
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<bool>(
      future: _waitlistCheck,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return Scaffold(
            backgroundColor: AppTheme.backgroundColor,
            body: const Center(
              child: CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation<Color>(Color(0xFFEC4899)),
              ),
            ),
          );
        }

        final hasRecord = snapshot.data ?? false;

        if (hasRecord) {
          return const ActiveSoberDatingPage();
        }

        return SoberDatingOnboardingPage(onComplete: _onOnboardingComplete);
      },
    );
  }
}
