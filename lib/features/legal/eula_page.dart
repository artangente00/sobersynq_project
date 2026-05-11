import 'package:flutter/material.dart';

class EulaPage extends StatelessWidget {
  const EulaPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A0E1A),
      appBar: AppBar(
        title: const Text('End User License Agreement'),
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: const [
              _Title('END USER LICENSE AGREEMENT (EULA) & TERMS OF USE'),
              _SubTitle('Effective Date: August 2025'),
              _SubTitle('Last Updated: April 23, 2026'),
              SizedBox(height: 20),

              _Paragraph(
                'This End User License Agreement ("Agreement") is a binding legal contract between you and Wyoming SOBERSYNQ LLC ("Company," "we," or "us") regarding your use of the SOBERSYNQ mobile application.',
              ),

              _SectionTitle('1. ACKNOWLEDGMENT'),
              _Paragraph(
                'You acknowledge that this Agreement is between you and SOBERSYNQ LLC only, and not with Apple, Inc. SOBERSYNQ LLC is solely responsible for the App and its content.',
              ),

              _SectionTitle('2. USER-GENERATED CONTENT (UGC) & CONDUCT'),
              _Paragraph(
                'As a community-focused recovery app, users may post content. By using the App, you agree to the following:',
              ),
              _SubSectionTitle('Zero Tolerance Policy'),
              _Paragraph(
                'There is no tolerance for objectionable content or abusive users. You may not post content that is defamatory, harassing, threatening, bigoted, hateful, or pornographic.',
              ),
              _SubSectionTitle('Moderation'),
              _Paragraph(
                'We reserve the right to review, monitor, and remove any content that violates these terms.',
              ),
              _SubSectionTitle('Reporting'),
              _Paragraph(
                'Users can report any objectionable content or abusive behavior via the Report feature. We will take action on reports within 24 hours.',
              ),
              _SubSectionTitle('Suspension/Termination'),
              _Paragraph(
                'We reserve the right to immediately ban or terminate any account found in violation of these safety standards.',
              ),

              _SectionTitle('3. AI INTERACTION (GROK AI)'),
              _Paragraph(
                'The App utilizes Grok AI (xAI) for support insights.',
              ),
              _SubSectionTitle('No Medical Advice'),
              _Paragraph(
                'AI-generated content is for informational purposes only. It is not medical advice, diagnosis, or treatment. Always seek the advice of a physician or qualified health provider.',
              ),
              _SubSectionTitle('Scoring'),
              _Paragraph(
                'Internal "Wellness Scores" (1-10) are calculated from on-device activity data and shared with the AI to provide context.',
              ),

              _SectionTitle('4. HEALTH DATA (HEALTHKIT)'),
              _Paragraph(
                'The App integrates with Apple HealthKit. Your use of HealthKit data is subject to the SOBERSYNQ Privacy Policy. We do not use HealthKit data for marketing or advertising.',
              ),

              _SectionTitle('5. IN-APP PURCHASES'),
              _Paragraph(
                r'The $499 Lifetime Option and other purchases are subject to Apple standard payment terms. All sales are final and handled through the Apple App Store.',
              ),

              _SectionTitle('6. LIMITATION OF LIABILITY'),
              _Paragraph(
                'SOBERSYNQ LLC is not liable for any relapse, medical emergency, or health-related issue resulting from the use or misuse of the App.',
              ),

              SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
  }
}

class _Title extends StatelessWidget {
  final String text;
  const _Title(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 20,
        fontWeight: FontWeight.bold,
        color: Colors.white,
      ),
    );
  }
}

class _SubTitle extends StatelessWidget {
  final String text;
  const _SubTitle(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 14,
        color: Colors.white54,
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String text;
  const _SectionTitle(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 24, bottom: 8),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.bold,
          color: Colors.white,
        ),
      ),
    );
  }
}

class _SubSectionTitle extends StatelessWidget {
  final String text;
  const _SubSectionTitle(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 12, bottom: 4),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          color: Colors.white,
        ),
      ),
    );
  }
}

class _Paragraph extends StatelessWidget {
  final String text;
  const _Paragraph(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 14,
        color: Colors.white70,
        height: 1.5,
      ),
    );
  }
}