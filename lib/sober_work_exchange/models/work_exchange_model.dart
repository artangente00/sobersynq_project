import 'package:cloud_firestore/cloud_firestore.dart';

/// Represents a work or service exchange post in the SOBERSYNQ community
/// Supports both job seeking and job offering with comprehensive filtering
class WorkExchangePost {
  final String id;
  final String userId;
  final String userName;
  final String? userPhotoUrl;
  
  // Post Type
  final PostType postType; // Seeking work OR Offering work
  
  // Job Details
  final JobType jobType;
  final JobCategory category;
  final String description;
  
  // Compensation
  final PayType payType;
  final double? payAmount; // null if volunteer
  final PayRate? payRate; // hourly or flat (null if volunteer)
  
  // Location
  final GeoPoint location; // Lat/Long for geo-filtering
  final String address;
  
  // Logistics
  final bool transportationAvailable;
  final bool transportationRequired;
  final DateTime startDate;
  final Duration? estimatedDuration;
  
  // Metadata
  final DateTime createdAt;
  final DateTime updatedAt;
  final bool isActive;
  final int viewCount;
  final List<String> interestedUserIds;

  WorkExchangePost({
    required this.id,
    required this.userId,
    required this.userName,
    this.userPhotoUrl,
    required this.postType,
    required this.jobType,
    required this.category,
    required this.description,
    required this.payType,
    this.payAmount,
    this.payRate,
    required this.location,
    required this.address,
    required this.transportationAvailable,
    required this.transportationRequired,
    required this.startDate,
    this.estimatedDuration,
    required this.createdAt,
    required this.updatedAt,
    this.isActive = true,
    this.viewCount = 0,
    this.interestedUserIds = const [],
  });

  /// Convert Firestore document to WorkExchangePost
  factory WorkExchangePost.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    
    return WorkExchangePost(
      id: doc.id,
      userId: data['userId'] ?? '',
      userName: data['userName'] ?? 'Anonymous',
      userPhotoUrl: data['userPhotoUrl'],
      postType: PostType.values.firstWhere(
        (e) => e.toString() == 'PostType.${data['postType']}',
        orElse: () => PostType.seekingWork,
      ),
      jobType: JobType.values.firstWhere(
        (e) => e.toString() == 'JobType.${data['jobType']}',
        orElse: () => JobType.dayLabor,
      ),
      category: JobCategory.values.firstWhere(
        (e) => e.toString() == 'JobCategory.${data['category']}',
        orElse: () => JobCategory.general,
      ),
      description: data['description'] ?? '',
      payType: PayType.values.firstWhere(
        (e) => e.toString() == 'PayType.${data['payType']}',
        orElse: () => PayType.volunteer,
      ),
      payAmount: data['payAmount']?.toDouble(),
      payRate: data['payRate'] != null
          ? PayRate.values.firstWhere(
              (e) => e.toString() == 'PayRate.${data['payRate']}',
            )
          : null,
      location: data['location'] as GeoPoint,
      address: data['address'] ?? '',
      transportationAvailable: data['transportationAvailable'] ?? false,
      transportationRequired: data['transportationRequired'] ?? false,
      startDate: (data['startDate'] as Timestamp).toDate(),
      estimatedDuration: data['estimatedDurationMinutes'] != null
          ? Duration(minutes: data['estimatedDurationMinutes'])
          : null,
      createdAt: (data['createdAt'] as Timestamp).toDate(),
      updatedAt: (data['updatedAt'] as Timestamp).toDate(),
      isActive: data['isActive'] ?? true,
      viewCount: data['viewCount'] ?? 0,
      interestedUserIds: List<String>.from(data['interestedUserIds'] ?? []),
    );
  }

  /// Convert WorkExchangePost to Firestore document
  Map<String, dynamic> toFirestore() {
    return {
      'userId': userId,
      'userName': userName,
      'userPhotoUrl': userPhotoUrl,
      'postType': postType.name,
      'jobType': jobType.name,
      'category': category.name,
      'description': description,
      'payType': payType.name,
      'payAmount': payAmount,
      'payRate': payRate?.name,
      'location': location,
      'address': address,
      'transportationAvailable': transportationAvailable,
      'transportationRequired': transportationRequired,
      'startDate': Timestamp.fromDate(startDate),
      'estimatedDurationMinutes': estimatedDuration?.inMinutes,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
      'isActive': isActive,
      'viewCount': viewCount,
      'interestedUserIds': interestedUserIds,
    };
  }

  /// Create a copy with updated fields
  WorkExchangePost copyWith({
    String? id,
    String? userId,
    String? userName,
    String? userPhotoUrl,
    PostType? postType,
    JobType? jobType,
    JobCategory? category,
    String? description,
    PayType? payType,
    double? payAmount,
    PayRate? payRate,
    GeoPoint? location,
    String? address,
    bool? transportationAvailable,
    bool? transportationRequired,
    DateTime? startDate,
    Duration? estimatedDuration,
    DateTime? createdAt,
    DateTime? updatedAt,
    bool? isActive,
    int? viewCount,
    List<String>? interestedUserIds,
  }) {
    return WorkExchangePost(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      userName: userName ?? this.userName,
      userPhotoUrl: userPhotoUrl ?? this.userPhotoUrl,
      postType: postType ?? this.postType,
      jobType: jobType ?? this.jobType,
      category: category ?? this.category,
      description: description ?? this.description,
      payType: payType ?? this.payType,
      payAmount: payAmount ?? this.payAmount,
      payRate: payRate ?? this.payRate,
      location: location ?? this.location,
      address: address ?? this.address,
      transportationAvailable: transportationAvailable ?? this.transportationAvailable,
      transportationRequired: transportationRequired ?? this.transportationRequired,
      startDate: startDate ?? this.startDate,
      estimatedDuration: estimatedDuration ?? this.estimatedDuration,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      isActive: isActive ?? this.isActive,
      viewCount: viewCount ?? this.viewCount,
      interestedUserIds: interestedUserIds ?? this.interestedUserIds,
    );
  }
}

/// User role: Looking for work or offering work
enum PostType {
  seekingWork,
  offeringWork;

  String get displayName {
    switch (this) {
      case PostType.seekingWork:
        return 'Looking for Work/To Volunteer';
      case PostType.offeringWork:
        return 'Looking to Hire/Find Volunteers';
    }
  }
}

/// Job duration and commitment level
enum JobType {
  dayLabor,
  shortTerm,
  partTime,
  fullTime,
  couldBecomeFull;

  String get displayName {
    switch (this) {
      case JobType.dayLabor:
        return 'Day Labor';
      case JobType.shortTerm:
        return 'Short-Term Project';
      case JobType.partTime:
        return 'Part-Time';
      case JobType.fullTime:
        return 'Full-Time';
      case JobType.couldBecomeFull:
        return 'Could Become Full-Time';
    }
  }
}

/// Service/work categories - comprehensive professional categories
enum JobCategory {
  accountingFinance,
  adminOffice,
  archEngineering,
  artMediaDesign,
  biotechScience,
  businessMgmt,
  customerService,
  education,
  etcMisc,
  general,
  foodBevHosp,
  generalLabor,
  government,
  humanResources,
  legalParalegal,
  manufacturing,
  marketingPrAd,
  medicalHealth,
  nonprofitSector,
  realEstate,
  retailWholesale,
  salesBizDev,
  salonSpaFitness,
  security,
  skilledTradeCraft,
  softwareQaDba,
  systemsNetwork,
  technicalSupport,
  transport,
  tvFilmVideo,
  webInfoDesign,
  writingEditing,
  // Recovery-specific categories
  soberCompanioning,
  recoverySupport;

  String get displayName {
    switch (this) {
      case JobCategory.accountingFinance:
        return 'Accounting + Finance';
      case JobCategory.adminOffice:
        return 'Admin / Office';
      case JobCategory.archEngineering:
        return 'Architecture / Engineering';
      case JobCategory.artMediaDesign:
        return 'Art / Media / Design';
      case JobCategory.biotechScience:
        return 'Biotech / Science';
      case JobCategory.businessMgmt:
        return 'Business / Management';
      case JobCategory.customerService:
        return 'Customer Service';
      case JobCategory.education:
        return 'Education';
      case JobCategory.etcMisc:
        return 'Other / Miscellaneous';
      case JobCategory.general:
        return 'General';
      case JobCategory.foodBevHosp:
        return 'Food / Beverage / Hospitality';
      case JobCategory.generalLabor:
        return 'General Labor';
      case JobCategory.government:
        return 'Government';
      case JobCategory.humanResources:
        return 'Human Resources';
      case JobCategory.legalParalegal:
        return 'Legal / Paralegal';
      case JobCategory.manufacturing:
        return 'Manufacturing';
      case JobCategory.marketingPrAd:
        return 'Marketing / PR / Advertising';
      case JobCategory.medicalHealth:
        return 'Medical / Health';
      case JobCategory.nonprofitSector:
        return 'Nonprofit Sector';
      case JobCategory.realEstate:
        return 'Real Estate';
      case JobCategory.retailWholesale:
        return 'Retail / Wholesale';
      case JobCategory.salesBizDev:
        return 'Sales / Business Development';
      case JobCategory.salonSpaFitness:
        return 'Salon / Spa / Fitness';
      case JobCategory.security:
        return 'Security';
      case JobCategory.skilledTradeCraft:
        return 'Skilled Trade / Craft';
      case JobCategory.softwareQaDba:
        return 'Software / QA / DBA';
      case JobCategory.systemsNetwork:
        return 'Systems / Network';
      case JobCategory.technicalSupport:
        return 'Technical Support';
      case JobCategory.transport:
        return 'Transportation';
      case JobCategory.tvFilmVideo:
        return 'TV / Film / Video';
      case JobCategory.webInfoDesign:
        return 'Web / Info Design';
      case JobCategory.writingEditing:
        return 'Writing / Editing';
      case JobCategory.soberCompanioning:
        return 'Sober Companioning';
      case JobCategory.recoverySupport:
        return 'Recovery Support';
    }
  }
}

/// Compensation type
enum PayType {
  volunteer,
  paid;

  String get displayName {
    switch (this) {
      case PayType.volunteer:
        return 'Volunteer';
      case PayType.paid:
        return 'Paid';
    }
  }
}

/// Pay calculation method
enum PayRate {
  hourly,
  flat;

  String get displayName {
    switch (this) {
      case PayRate.hourly:
        return 'Hourly';
      case PayRate.flat:
        return 'Flat Rate';
    }
  }
}
