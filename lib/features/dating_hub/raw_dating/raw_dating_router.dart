import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import 'active_raw_dating/active_raw_dating_page.dart';
import 'onboarding/raw_dating_onboarding_page.dart';

class RawDatingRouter extends StatefulWidget {
  const RawDatingRouter({super.key});

  @override
  State<RawDatingRouter> createState() => _RawDatingRouterState();
}

class _RawDatingRouterState extends State<RawDatingRouter> {
  late final Future<bool> _waitlistCheck;

  @override
  void initState() {
    super.initState();
    _waitlistCheck = _checkWaitlist();
  }

  Future<bool> _checkWaitlist() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) {
      return false;
    }

    final snapshot = await FirebaseFirestore.instance
        .collection('dating_waitlist_raw_dating')
        .doc(uid)
        .get();
    return snapshot.exists;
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
                valueColor: AlwaysStoppedAnimation<Color>(Color(0xFFDC2626)),
              ),
            ),
          );
        }

        if (snapshot.data == true) {
          return const ActiveRawDatingPage();
        }

        return const RawDatingOnboardingPage();
      },
    );
  }
}
