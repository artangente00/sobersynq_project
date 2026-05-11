import 'package:flutter/material.dart';

class TermsOfServicePage extends StatelessWidget {
  const TermsOfServicePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A0E1A),
      appBar: AppBar(
        title: const Text('Terms of Service'),
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: const [
              _Title('SOBERSYNQ Terms of Service'),
              _SubTitle('Effective Date: February 11, 2026'),
              SizedBox(height: 20),

              _SectionTitle('1. Agreement to Terms'),
              _Paragraph(
                'Welcome to SOBERSYNQ. These Terms of Service ("Terms") govern your access to and use of SOBERSYNQ services. By using the app, you agree to these Terms.',
              ),

              _SectionTitle('2. Changes to Terms'),
              _Paragraph(
                'We may update these Terms at any time. Continued use of the app after changes means you accept the new Terms.',
              ),

              _SectionTitle('3. Eligibility'),
              _Paragraph('You must be at least 18 years old to use SOBERSYNQ.'),

              _SectionTitle('4. Description of Services'),
              _Paragraph(
                'SOBERSYNQ provides recovery support tools, content, and community features.',
              ),

              _ImportantText(
                'Important: SOBERSYNQ does NOT provide medical advice. Always consult a healthcare professional.',
              ),

              _SectionTitle('5. User Accounts'),
              _Bullet('You must provide accurate information'),
              _Bullet('Keep your login secure'),
              _Bullet('You are responsible for your account activity'),

              _SectionTitle('6. User Conduct'),
              _Bullet('No illegal or harmful behavior'),
              _Bullet('No harassment or abuse'),
              _Bullet('No scraping or automated bots'),

              _SectionTitle('7. User Content'),
              _Paragraph(
                'You retain ownership of content you share, but grant SOBERSYNQ permission to use it within the app.',
              ),

              _SectionTitle('8. Intellectual Property'),
              _Paragraph(
                'All SOBERSYNQ branding, content, and technology are protected by intellectual property laws.',
              ),

              _SectionTitle('9. Third-Party Links'),
              _Paragraph(
                'We are not responsible for third-party websites or services.',
              ),

              _SectionTitle('10. Privacy'),
              _Paragraph(
                'Your use of SOBERSYNQ is also governed by our Privacy Policy.',
              ),

              _SectionTitle('11. Disclaimer of Warranties'),
              _Paragraph(
                'SOBERSYNQ is provided "as is" without warranties of any kind.',
              ),

              _SectionTitle('12. Limitation of Liability'),
              _Paragraph(
                'SOBERSYNQ is not liable for indirect or consequential damages.',
              ),

              _SectionTitle('13. Indemnification'),
              _Paragraph(
                'You agree to indemnify SOBERSYNQ against claims resulting from your misuse.',
              ),

              _SectionTitle('14. Termination'),
              _Paragraph(
                'We may suspend or terminate accounts that violate these Terms.',
              ),

              _SectionTitle('15. Governing Law'),
              _Paragraph(
                'These Terms are governed by the laws of Wyoming, United States.',
              ),

              _SectionTitle('19. Contact Us'),
              _Paragraph('SOBERSYNQ\nCheyenne, WY, USA'),
              _Paragraph('support@sobersynq.org'),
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
  Widget build(BuildContext context) => Text(
    text,
    style: const TextStyle(
      fontSize: 24,
      fontWeight: FontWeight.bold,
      color: Colors.white,
    ),
  );
}

class _SubTitle extends StatelessWidget {
  final String text;
  const _SubTitle(this.text);
  @override
  Widget build(BuildContext context) =>
      Text(text, style: const TextStyle(fontSize: 14, color: Colors.white70));
}

class _SectionTitle extends StatelessWidget {
  final String text;
  const _SectionTitle(this.text);
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 18, bottom: 6),
    child: Text(
      text,
      style: const TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w700,
        color: Colors.white,
      ),
    ),
  );
}

class _Paragraph extends StatelessWidget {
  final String text;
  const _Paragraph(this.text);
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Text(
      text,
      style: const TextStyle(fontSize: 14, color: Colors.white70, height: 1.5),
    ),
  );
}

class _Bullet extends StatelessWidget {
  final String text;
  const _Bullet(this.text);
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('• ', style: TextStyle(color: Colors.white70)),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(
              fontSize: 14,
              color: Colors.white70,
              height: 1.5,
            ),
          ),
        ),
      ],
    ),
  );
}

class _ImportantText extends StatelessWidget {
  final String text;
  const _ImportantText(this.text);
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 10),
    child: Text(
      text,
      style: const TextStyle(
        fontSize: 14,
        color: Colors.redAccent,
        fontWeight: FontWeight.w600,
      ),
    ),
  );
}
