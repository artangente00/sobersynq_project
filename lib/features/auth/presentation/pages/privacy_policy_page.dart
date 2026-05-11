import 'package:flutter/material.dart';
import 'package:get/get.dart';

class PrivacyPolicyPage extends StatelessWidget {
  const PrivacyPolicyPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A0E1A),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0A0E1A),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: const Text(
          'Privacy Policy',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
        ),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: const Color(0xFF1A2332).withOpacity(0.6),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: const Color(0xFF00E5FF).withOpacity(0.25),
              ),
            ),
            child: SingleChildScrollView(
              child: Text(
                _privacyPolicyText,
                style: TextStyle(
                  color: Colors.white.withOpacity(0.88),
                  fontSize: 13.5,
                  height: 1.6,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

const String _privacyPolicyText = """
Privacy Policy
SOBERSYNQ

Effective Date: August 2025  
Last Updated: May 9, 2026

1. Introduction
Welcome to SOBERSYNQ. This website, located at www.sobersynq.org ("Site"), mobile applications ("App"), and any and all corresponding services (collectively referred to as the "Services") are operated by Wyoming SOBERSYNQ LLC ("we," "our," or "us").

We value our users and respect your privacy. We collect information about you through the Services in an effort to improve your experience and to communicate with you about our products, services, and offerings. Neither your name nor anything personal about you is sold or shared with any non-affiliated company or agency, except as described in this Privacy Policy.

By accessing and/or using the Services, you acknowledge this Privacy Policy and agree to be bound by the terms hereof and the Terms of Service.

2. Information We Collect

2.1 Personal Information
We may collect personally identifiable information ("Personal Information") that you voluntarily provide to us when you:
• Register for an account  
• Use the App's or Site's features  
• Contact us for support  
• Participate in surveys or promotions  
• AI Interaction Data: When you interact with our AI-powered features, we collect the text, prompts, and context you provide to generate responses.
• Derived Health Metrics: We do not directly collect or store raw health data from Apple Watch, Fitbit, or Oura Ring. Instead, with your permission, our App analyzes specific activity and wellness data on your device to generate internal "Wellness Scores" (rated 1-10). Only these generated scores are processed by our Services.

This information may include:
• Name  
• Email address  
• Phone number  
• Date of birth  
• Username  
• Profile information  
• User-generated content  
• Payment information  

2.2 Health and Wellness Information
The App may collect information related to your sobriety journey, including:
• Sobriety milestones and tracking data  
• Sponsor information  
• Support network contacts  
• Emergency contacts  
• Meeting attendance records  
• Step work progress and journal entries  
• Personal goals and progress tracking  
• Check-in data and status updates  
• Relapse prevention plans  
• Mood and wellness tracking  
• Crisis indicators and relapse warning signs  
• Voice recordings and communications (when using relapse intervention features)  
• Call logs and communication records  

2.3 Contact Information for Your Support Network
We collect contact information you provide for your support network only with your explicit consent.

2.4 Automatically Collected Information
• Device information  
• IP address  
• App usage statistics  
• Crash reports  

2.5 Communication and Call Data
When you use the App’s communication features, we may collect call logs, voice recordings, message data, and communication timestamps.

3. Use of Your Personal Information
We use Personal Information to:
• Provide and maintain Services  
• Facilitate support communications  
• Provide relapse intervention services (with your consent)  
• Enable crisis response  
• Personalize your experience  
• Send notifications and reminders  
• Improve our Services (using aggregated data)  
• Ensure security  
• Comply with legal obligations (HIPAA & 42 CFR Part 2)

4. How We Share Your Information
We do not sell your Personal Information.

We may share information:
• With your explicit consent (support network)  
• For automated communications you configure  
• With Service Providers (hosting, analytics, payment processors)  
• For legal requirements and emergency situations  
• During business transfers  

4.1 AI Data Practices — Grok AI (xAI)

SOBERSYNQ uses Grok AI, a service provided by xAI (x.ai), to power the Celion AI companion feature.

DATA COLLECTED FOR AI FEATURES
When you use the Celion AI chat feature, the following data is transmitted to xAI’s servers:
• Your text messages and prompts entered in the chat
• Your sobriety milestone context (e.g., days sober, current goals)
• Internal Wellness Scores (a 1–10 scale derived on-device from activity data)
• General profile context such as your first name and sobriety start date (if provided)

The following data is NEVER sent to xAI:
• Your email address, phone number, or legal last name
• Raw health or biometric data from wearable devices
• Financial or payment information
• Your support network contacts

HOW IT IS USED
Data sent to Grok AI is used solely to generate personalized AI responses within the Celion chat feature. It is not used for any other purpose by SOBERSYNQ or xAI.

THIRD-PARTY SHARING
Your data is shared with xAI only to fulfill your AI chat request. xAI processes this data under their own privacy policy (x.ai/privacy). Your data is not sold to third parties. xAI does not use your data to train foundational AI models without your explicit consent.

AI INVOLVEMENT
The Celion feature is AI-powered. Every response you receive is generated by Grok AI, an artificial intelligence model. AI-generated responses are for informational and emotional support purposes only and do not constitute medical, psychological, or legal advice.

USER CONTROL AND CONSENT
• You will be asked for your explicit consent before your data is first shared with Grok AI.
• Consent can be withdrawn at any time in Settings → Reset Grok Consent. After resetting, you will be prompted again on your next visit to Celion.
• If you do not consent, the Celion AI feature will not be available.

5. Sensitive Information and Special Protections
Recovery-related data is encrypted and protected under HIPAA and 42 CFR Part 2 regulations.

6. Deletion of Personal Information
You may delete your account via the Settings page. If you need assistance, email support@sobersynq.org.

7. Mobile Device Features
Location data and push notifications are only used with your permission.

8. Cookies & Analytics
We use cookies and analytics tools to improve Services. These do not contain Personal Information.

9. Data Security
We use encryption, access controls, and secure servers. No system is 100% secure.

10. Data Retention
We retain data as long as necessary to provide Services and comply with laws.

11. Your Privacy Rights
You may request access, correction, deletion, or restriction of your Personal Information.

12. Third-Party Links
We are not responsible for third-party websites’ privacy practices.

13. Spoofing and Phishing
We will never ask for sensitive info via email.

14. Children’s Privacy
Services are not intended for children under 13.

15. Legal Disclosures
We may disclose information when required by law.

16. Non-Confidential Information
Ideas or feedback submitted may be used without compensation.

17. International Transfers
Your data may be processed in the United States.

18. State Privacy Rights
California, Nevada, Wyoming, and other residents may have additional rights.

19. Assignment
We may assign this Privacy Policy as part of business operations.

20. Consent
By using SOBERSYNQ, you agree to this Privacy Policy.

21. Contact Information
Wyoming SOBERSYNQ LLC  
1621 Central Ave  
Cheyenne, WY 82001  
United States  

General Support: support@sobersynq.org  
Privacy Inquiries: privacy@sobersynq.org  
Phone: (570) 609-3717  
Website: www.sobersynq.org  

Date Last Modified: May 9, 2026  
© 2025–2026 Wyoming SOBERSYNQ LLC. All Rights Reserved.

Your privacy matters to us. Thank you for trusting SOBERSYNQ on your journey.
""";
