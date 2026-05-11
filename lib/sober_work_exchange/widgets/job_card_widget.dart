import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/work_exchange_model.dart';

/// Card widget for displaying job post summary in feed
/// Follows SOBERSYNQ dark theme design patterns
class JobCardWidget extends StatelessWidget {
  final WorkExchangePost post;
  final String? distance;
  final VoidCallback onTap;

  const JobCardWidget({
    Key? key,
    required this.post,
    this.distance,
    required this.onTap,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      color: const Color(0xFF2D2D44),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      elevation: 2,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header: User info and post type
              Row(
                children: [
                  // User avatar
                  CircleAvatar(
                    radius: 20,
                    backgroundColor: const Color(0xFF4CAF50),
                    backgroundImage: post.userPhotoUrl != null
                        ? NetworkImage(post.userPhotoUrl!)
                        : null,
                    child: post.userPhotoUrl == null
                        ? Text(
                            post.userName.isNotEmpty
                                ? post.userName[0].toUpperCase()
                                : 'U',
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                            ),
                          )
                        : null,
                  ),
                  const SizedBox(width: 12),
                  // User name and post type
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          post.userName,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          post.postType.displayName,
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  // Pay type badge
                  _buildPayTypeBadge(),
                ],
              ),
              const SizedBox(height: 12),
              
              // Category and job type
              Row(
                children: [
                  _buildChip(
                    post.category.displayName,
                    Icons.category,
                    const Color(0xFF4CAF50),
                  ),
                  const SizedBox(width: 8),
                  _buildChip(
                    post.jobType.displayName,
                    Icons.access_time,
                    Colors.blueAccent,
                  ),
                ],
              ),
              const SizedBox(height: 12),
              
              // Description
              Text(
                post.description,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 14,
                  height: 1.4,
                ),
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 12),
              
              // Footer: Location, date, and pay
              Row(
                children: [
                  // Location/distance
                  if (distance != null) ...[
                    const Icon(
                      Icons.location_on,
                      color: Colors.white54,
                      size: 14,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      distance!,
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(width: 12),
                  ],
                  
                  // Start date
                  const Icon(
                    Icons.calendar_today,
                    color: Colors.white54,
                    size: 14,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    _formatDate(post.startDate),
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 12,
                    ),
                  ),
                  
                  const Spacer(),
                  
                  // Pay amount
                  if (post.payType == PayType.paid && post.payAmount != null)
                    Text(
                      '\$${post.payAmount!.toStringAsFixed(0)}${post.payRate == PayRate.hourly ? '/hr' : ''}',
                      style: const TextStyle(
                        color: Color(0xFF4CAF50),
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                ],
              ),
              
              // Transportation indicator
              if (post.transportationAvailable || post.transportationRequired)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Row(
                    children: [
                      Icon(
                        Icons.directions_car,
                        color: post.transportationAvailable
                            ? const Color(0xFF4CAF50)
                            : Colors.orangeAccent,
                        size: 14,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        post.transportationAvailable
                            ? 'Transportation available'
                            : 'Transportation required',
                        style: TextStyle(
                          color: post.transportationAvailable
                              ? const Color(0xFF4CAF50)
                              : Colors.orangeAccent,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  /// Build pay type badge
  Widget _buildPayTypeBadge() {
    final isPaid = post.payType == PayType.paid;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: isPaid
            ? const Color(0xFF4CAF50).withOpacity(0.2)
            : Colors.purpleAccent.withOpacity(0.2),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isPaid ? const Color(0xFF4CAF50) : Colors.purpleAccent,
          width: 1,
        ),
      ),
      child: Text(
        post.payType.displayName.toUpperCase(),
        style: TextStyle(
          color: isPaid ? const Color(0xFF4CAF50) : Colors.purpleAccent,
          fontSize: 10,
          fontWeight: FontWeight.bold,
          letterSpacing: 0.5,
        ),
      ),
    );
  }

  /// Build chip widget
  Widget _buildChip(String label, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.15),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 12),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 11,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  /// Format date for display
  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final postDate = DateTime(date.year, date.month, date.day);
    
    final difference = postDate.difference(today).inDays;
    
    if (difference == 0) {
      return 'Today ${DateFormat.jm().format(date)}';
    } else if (difference == 1) {
      return 'Tomorrow ${DateFormat.jm().format(date)}';
    } else if (difference < 7) {
      return DateFormat('EEE, MMM d').format(date);
    } else {
      return DateFormat('MMM d, yyyy').format(date);
    }
  }
}
