import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/custom_card.dart';

class SobrietyProgressCard extends StatelessWidget {
  final String shieldStatus;
  final String shieldDescription;
  final bool isShieldActive;
  final String currentBadge;
  final String timeDisplay;

  const SobrietyProgressCard({
    super.key,
    required this.shieldStatus,
    required this.shieldDescription,
    required this.isShieldActive,
    required this.currentBadge,
    required this.timeDisplay,
  });

  @override
  Widget build(BuildContext context) {
    return CustomCard(
      child:  SizedBox(
        width: MediaQuery.sizeOf(context).width,
        child: Center(
          child: Container(
            width: 190,
            height: 190,
            decoration: BoxDecoration(
              color: AppTheme.buttonColor.withOpacity(0.1),
              borderRadius: BorderRadius.circular(100),
              border: Border.all(
                color:AppTheme.buttonColor.withOpacity(0.1),
                width: 5,
              ),
            ),
            child: Center(
              child: Container(
                width: 170,
                height: 170,
                decoration: BoxDecoration(
                  color: AppTheme.buttonColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(100),
                  border: Border.all(
                    color: const Color(0xFF8E5EB8).withOpacity(0.5),
                    width: 6,
                  ),
                ),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Container(
                      width: 140,
                      height: 140,
                      decoration: BoxDecoration(
                        color: AppTheme.buttonColor.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(100),
                        border: Border.all(
                          color: const Color(0xFF463C25),
                          width: 1,
                        ),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(100),
                        child: Image.asset(
                          'assets/images/$currentBadge.png',
                          width: 70,
                          height: 70,
                          fit: BoxFit.contain,
                          errorBuilder: (context, error, stackTrace) {
                            // Fallback to shield icon if image fails to load
                            return const Icon(
                              Icons.shield,
                              color: AppTheme.textPrimary,
                              size: 35,
                            );
                          },
                        ),
                      ),
                    ),
                    Align(
                      alignment: Alignment.bottomCenter,
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: 25.0),
                        child: Text(
                          timeDisplay,
                          style: AppTheme.bodyLarge.copyWith(
                            fontWeight: FontWeight.w700,
                            color: AppTheme.textPrimary,
                            fontSize: 20,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
      // child: Column(
      //   children: [
      //     // Custom Ring with Shield Icon
      //
      //     // const SizedBox(height: 6),
      //     // Time Display Text
      //     //
      //     // Center(
      //     //   child: CustomRingWidget(
      //     //     size: 230,
      //     //     outerRingColor: AppTheme.buttonColor.withOpacity(0.1),
      //     //     innerRingColor: const Color(0xFF8E5EB8).withOpacity(0.5),
      //     //     arcColor: Colors.white,
      //     //     outerRingWidth: 6,
      //     //     innerRingWidth: 8,
      //     //     arcWidth: 10,
      //     //     arcLength: 60,
      //     //     ringSpacing: 4, // Increased spacing between rings
      //     //     arcSpacing: 4, // Spacing between inner ring and arcs
      //     //     child: Stack(
      //     //       alignment: Alignment.center,
      //     //       // mainAxisSize: MainAxisSize.min,
      //     //       children: [
      //     //         // Badge Image
      //     //         Container(
      //     //           width: 150,
      //     //           height: 150,
      //     //           decoration: BoxDecoration(
      //     //             color: AppTheme.buttonColor.withOpacity(0.1),
      //     //             borderRadius: BorderRadius.circular(100),
      //     //             border: Border.all(
      //     //               color: const Color(0xFF463C25),
      //     //               width: 1,
      //     //             ),
      //     //           ),
      //     //           child: ClipRRect(
      //     //             borderRadius: BorderRadius.circular(100),
      //     //             child: Image.asset(
      //     //               'assets/images/$currentBadge.png',
      //     //               width: 70,
      //     //               height: 70,
      //     //               fit: BoxFit.contain,
      //     //               errorBuilder: (context, error, stackTrace) {
      //     //                 // Fallback to shield icon if image fails to load
      //     //                 return const Icon(
      //     //                   Icons.shield,
      //     //                   color: AppTheme.textPrimary,
      //     //                   size: 35,
      //     //                 );
      //     //               },
      //     //             ),
      //     //           ),
      //     //         ),
      //     //         // const SizedBox(height: 6),
      //     //         // Time Display Text
      //     //         Align(
      //     //           alignment: Alignment.bottomCenter,
      //     //           child: Padding(
      //     //             padding: const EdgeInsets.only(bottom: 58.0),
      //     //             child: Text(
      //     //               timeDisplay,
      //     //               style: AppTheme.bodyLarge.copyWith(
      //     //                 fontWeight: FontWeight.w700,
      //     //                 color: AppTheme.textPrimary,
      //     //                 fontSize: 20,
      //     //               ),
      //     //               textAlign: TextAlign.center,
      //     //             ),
      //     //           ),
      //     //         ),
      //     //         // const SizedBox(height: 12),
      //     //
      //     //         // // Shield Description
      //     //         // Text(
      //     //         //   shieldDescription,
      //     //         //   style: AppTheme.bodyMedium.copyWith(
      //     //         //     fontWeight: FontWeight.w500,
      //     //         //     color: AppTheme.textPrimary,
      //     //         //     fontSize: 12,
      //     //         //   ),
      //     //         //   textAlign: TextAlign.center,
      //     //         // ),
      //     //       ],
      //     //     ),
      //     //   ),
      //     // ),
      //   ],
      // ),
    );
  }
}
