import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/work_exchange_model.dart';

/// Sample data generator for testing the Work Exchange feature
/// Run this once to populate your Firestore with test data
class SampleDataGenerator {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Generate and upload sample job posts
  Future<void> generateSampleData() async {
    final samplePosts = _createSamplePosts();
    
    for (final post in samplePosts) {
      try {
        await _firestore
            .collection('work_service_exchange')
            .add(post.toFirestore());
        print('Created sample post: ${post.description.substring(0, 30)}...');
      } catch (e) {
        print('Error creating sample post: $e');
      }
    }
    
    print('Sample data generation complete!');
  }

  /// Create sample posts with realistic data
  List<WorkExchangePost> _createSamplePosts() {
    final now = DateTime.now();
    
    return [
      // 1. Software/QA position (seeking work)
      WorkExchangePost(
        id: '',
        userId: 'user_001',
        userName: 'James M.',
        postType: PostType.seekingWork,
        jobType: JobType.fullTime,
        category: JobCategory.softwareQaDba,
        description: 'Full-stack developer with 5 years experience seeking recovery-friendly tech position. Proficient in React, Node.js, Python. Strong problem solver, team player, and committed to continuous learning. Available for remote or on-site work.',
        payType: PayType.paid,
        payAmount: 45.0,
        payRate: PayRate.hourly,
        location: const GeoPoint(33.8303, -116.5453), // Palm Springs
        address: 'Palm Springs, CA 92262',
        transportationAvailable: true,
        transportationRequired: false,
        startDate: now.add(const Duration(days: 7)),
        estimatedDuration: null,
        createdAt: now,
        updatedAt: now,
      ),

      // 2. Admin/Office support (seeking work)
      WorkExchangePost(
        id: '',
        userId: 'user_002',
        userName: 'Maria G.',
        postType: PostType.seekingWork,
        jobType: JobType.partTime,
        category: JobCategory.adminOffice,
        description: 'Experienced administrative professional seeking part-time office role. Proficient in Microsoft Office, scheduling, filing, and customer service. Detail-oriented, organized, and reliable. Recovery-friendly environment preferred.',
        payType: PayType.paid,
        payAmount: 18.0,
        payRate: PayRate.hourly,
        location: const GeoPoint(33.8700, -116.5400),
        address: 'Desert Hot Springs, CA 92240',
        transportationAvailable: false,
        transportationRequired: true,
        startDate: now.add(const Duration(days: 2)),
        createdAt: now.subtract(const Duration(hours: 3)),
        updatedAt: now.subtract(const Duration(hours: 3)),
      ),

      // 3. Marketing position offered (offering work)
      WorkExchangePost(
        id: '',
        userId: 'user_003',
        userName: 'Desert Digital Agency',
        postType: PostType.offeringWork,
        jobType: JobType.fullTime,
        category: JobCategory.marketingPrAd,
        description: 'Growing digital marketing agency seeking Social Media Manager. Create content, manage campaigns, analyze metrics. Experience with Instagram, Facebook, LinkedIn required. Recovery-friendly workplace with flexible hours.',
        payType: PayType.paid,
        payAmount: 50000.0,
        payRate: PayRate.flat,
        location: const GeoPoint(33.7801, -116.5017),
        address: '1234 Vista Drive, Palm Desert, CA 92260',
        transportationAvailable: false,
        transportationRequired: true,
        startDate: now.add(const Duration(days: 14)),
        estimatedDuration: null,
        createdAt: now.subtract(const Duration(hours: 12)),
        updatedAt: now.subtract(const Duration(hours: 12)),
      ),

      // 4. Sober companion (seeking work)
      WorkExchangePost(
        id: '',
        userId: 'user_004',
        userName: 'David S.',
        postType: PostType.seekingWork,
        jobType: JobType.couldBecomeFull,
        category: JobCategory.soberCompanioning,
        description: '3 years sober and looking to support others in early recovery. Available for sober companioning, accountability check-ins, and just being present. Can provide rides to meetings and appointments.',
        payType: PayType.paid,
        payAmount: 200.0,
        payRate: PayRate.flat,
        location: const GeoPoint(33.8251, -116.5390),
        address: 'Palm Springs, CA 92264',
        transportationAvailable: true,
        transportationRequired: false,
        startDate: now.add(const Duration(days: 1)),
        estimatedDuration: const Duration(hours: 8),
        createdAt: now.subtract(const Duration(days: 1)),
        updatedAt: now.subtract(const Duration(days: 1)),
      ),

      // 5. Food service opportunity (offering work)
      WorkExchangePost(
        id: '',
        userId: 'user_005',
        userName: 'Healthy Living Café',
        postType: PostType.offeringWork,
        jobType: JobType.partTime,
        category: JobCategory.foodBevHosp,
        description: 'Recovery-friendly café hiring part-time barista and food prep positions. Flexible scheduling, supportive environment. No experience required - will train. Great opportunity to learn culinary skills.',
        payType: PayType.paid,
        payAmount: 16.0,
        payRate: PayRate.hourly,
        location: const GeoPoint(33.8486, -116.5416),
        address: 'North Palm Springs, CA 92258',
        transportationAvailable: false,
        transportationRequired: true,
        startDate: now.add(const Duration(days: 5)),
        estimatedDuration: null,
        createdAt: now.subtract(const Duration(hours: 6)),
        updatedAt: now.subtract(const Duration(hours: 6)),
        viewCount: 12,
        interestedUserIds: ['user_001', 'user_006'],
      ),

      // 6. Skilled trade position (offering work)
      WorkExchangePost(
        id: '',
        userId: 'user_006',
        userName: 'Desert Construction LLC',
        postType: PostType.offeringWork,
        jobType: JobType.fullTime,
        category: JobCategory.skilledTradeCraft,
        description: 'Construction company hiring experienced carpenter or willing to train motivated individuals. Residential and commercial projects. Benefits after 90 days. Recovery-friendly workplace.',
        payType: PayType.paid,
        payAmount: 25.0,
        payRate: PayRate.hourly,
        location: const GeoPoint(33.8200, -116.5000),
        address: 'Palm Springs, CA 92262',
        transportationAvailable: false,
        transportationRequired: true,
        startDate: now.add(const Duration(days: 7)),
        createdAt: now.subtract(const Duration(days: 2)),
        updatedAt: now.subtract(const Duration(days: 2)),
        viewCount: 45,
        interestedUserIds: ['user_001', 'user_002', 'user_007', 'user_008'],
      ),

      // 7. Customer service (seeking work)
      WorkExchangePost(
        id: '',
        userId: 'user_007',
        userName: 'Emily R.',
        postType: PostType.seekingWork,
        jobType: JobType.fullTime,
        category: JobCategory.customerService,
        description: '8 years customer service experience in retail and call centers. Excellent communication skills, problem solver, patient and empathetic. Looking for stable position with growth opportunities.',
        payType: PayType.paid,
        payAmount: 17.0,
        payRate: PayRate.hourly,
        location: const GeoPoint(33.7900, -116.5200),
        address: 'Cathedral City, CA 92234',
        transportationAvailable: true,
        transportationRequired: false,
        startDate: now.add(const Duration(days: 3)),
        estimatedDuration: null,
        createdAt: now.subtract(const Duration(hours: 2)),
        updatedAt: now.subtract(const Duration(hours: 2)),
        viewCount: 23,
        interestedUserIds: ['user_001', 'user_004'],
      ),

      // 8. Nonprofit volunteer opportunity (offering work)
      WorkExchangePost(
        id: '',
        userId: 'user_008',
        userName: 'Recovery Center',
        postType: PostType.offeringWork,
        jobType: JobType.partTime,
        category: JobCategory.nonprofitSector,
        description: 'Looking for volunteers to help with our weekly recovery meetings. Setup chairs, greet attendees, make coffee, and cleanup. Every Thursday evening. Great way to give back and stay connected.',
        payType: PayType.volunteer,
        location: const GeoPoint(33.8350, -116.5420),
        address: '567 Recovery Way, Palm Springs, CA 92262',
        transportationAvailable: false,
        transportationRequired: true,
        startDate: now.add(const Duration(days: 4)),
        estimatedDuration: const Duration(hours: 2),
        createdAt: now.subtract(const Duration(days: 3)),
        updatedAt: now.subtract(const Duration(days: 3)),
        viewCount: 67,
        interestedUserIds: ['user_002', 'user_004', 'user_009', 'user_010', 'user_011'],
      ),

      // 9. Medical/Health position (seeking work)
      WorkExchangePost(
        id: '',
        userId: 'user_009',
        userName: 'Patricia H.',
        postType: PostType.seekingWork,
        jobType: JobType.fullTime,
        category: JobCategory.medicalHealth,
        description: 'Certified Medical Assistant seeking position in recovery-friendly healthcare setting. 3 years experience in primary care. CPR certified, excellent patient care skills. Passionate about helping others.',
        payType: PayType.paid,
        payAmount: 22.0,
        payRate: PayRate.hourly,
        location: const GeoPoint(33.8150, -116.5300),
        address: 'Palm Springs, CA 92262',
        transportationAvailable: true,
        transportationRequired: false,
        startDate: now.add(const Duration(days: 1)),
        estimatedDuration: null,
        createdAt: now.subtract(const Duration(hours: 18)),
        updatedAt: now.subtract(const Duration(hours: 18)),
        viewCount: 8,
        interestedUserIds: ['user_007'],
      ),

      // 10. Writing/Editing (offering work)
      WorkExchangePost(
        id: '',
        userId: 'user_010',
        userName: 'Recovery Publishing',
        postType: PostType.offeringWork,
        jobType: JobType.partTime,
        category: JobCategory.writingEditing,
        description: 'Publishing company focused on recovery literature seeking freelance editor. Review manuscripts, provide feedback, copy editing. Remote work available. Perfect for someone passionate about recovery and writing.',
        payType: PayType.paid,
        payAmount: 25.0,
        payRate: PayRate.hourly,
        location: const GeoPoint(33.8100, -116.5100),
        address: 'Rancho Mirage, CA 92270',
        transportationAvailable: false,
        transportationRequired: false,
        startDate: now.add(const Duration(days: 6)),
        estimatedDuration: null,
        createdAt: now.subtract(const Duration(hours: 48)),
        updatedAt: now.subtract(const Duration(hours: 48)),
        viewCount: 34,
        interestedUserIds: ['user_002', 'user_009'],
      ),
    ];
  }

  /// Clear all sample data (for testing)
  Future<void> clearSampleData() async {
    final snapshot = await _firestore
        .collection('work_service_exchange')
        .get();
    
    for (final doc in snapshot.docs) {
      await doc.reference.delete();
      print('Deleted post: ${doc.id}');
    }
    
    print('All sample data cleared!');
  }
}

/// Example usage:
/// 
/// ```dart
/// final generator = SampleDataGenerator();
/// await generator.generateSampleData();
/// 
/// // To clear:
/// // await generator.clearSampleData();
/// ```
