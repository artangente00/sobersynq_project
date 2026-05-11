import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/ui_scale.dart';
import '../../models/verification_question.dart';

class QuestionWidget extends StatelessWidget {
  final VerificationQuestion question;
  final int? selectedIndex;
  final ValueChanged<int> onSelect;

  const QuestionWidget({
    super.key,
    required this.question,
    required this.selectedIndex,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(UiScale.s(16)),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(UiScale.s(16)),
        color: Colors.white.withOpacity(0.06),
        border: Border.all(color: Colors.white.withOpacity(0.12)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            question.prompt,
            style: AppTheme.bodyMedium.copyWith(
              fontWeight: FontWeight.w700,
              fontSize: UiScale.s(16),
            ),
          ),
          SizedBox(height: UiScale.s(10)),
          ...List.generate(question.options.length, (i) {
            final isSelected = selectedIndex == i;
            return InkWell(
              onTap: () => onSelect(i),
              borderRadius: BorderRadius.circular(UiScale.s(12)),
              child: Container(
                padding: EdgeInsets.symmetric(
                  horizontal: UiScale.s(12),
                  vertical: UiScale.s(10),
                ),
                margin: EdgeInsets.only(bottom: UiScale.s(8)),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(UiScale.s(12)),
                  color: isSelected
                      ? const Color(0xFF00E5FF).withOpacity(0.14)
                      : Colors.white.withOpacity(0.03),
                  border: Border.all(
                    color: isSelected
                        ? const Color(0xFF00E5FF).withOpacity(0.35)
                        : Colors.white.withOpacity(0.10),
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      width: UiScale.s(22),
                      height: UiScale.s(22),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: isSelected
                              ? const Color(0xFF00E5FF)
                              : Colors.white30,
                          width: UiScale.s(2),
                        ),
                      ),
                      child: isSelected
                          ? Center(
                              child: Container(
                                width: UiScale.s(10),
                                height: UiScale.s(10),
                                decoration: const BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: Color(0xFF00E5FF),
                                ),
                              ),
                            )
                          : null,
                    ),
                    SizedBox(width: UiScale.s(10)),
                    Expanded(
                      child: Text(
                        question.options[i],
                        style: AppTheme.bodyMedium.copyWith(
                          color: AppTheme.textPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          }),
        ],
      ),
    );
  }
}
