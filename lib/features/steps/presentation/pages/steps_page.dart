import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/custom_card.dart';
import '../../../../core/widgets/custom_background.dart';
import '../../../../core/widgets/custom_text_field.dart';
import '../../../../core/widgets/glass_ring.dart';
import '../../../../core/utils/ui_scale.dart';
import '../controllers/steps_controller.dart';

class StepsPage extends StatelessWidget {
  const StepsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.put(StepsController());

    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      body: CustomBackground(
        child: SafeArea(
          child: Column(  
            children: [
              // Header Section
              _buildHeader(controller),
              
              // Main Content
              Expanded(
                child: Align(
                  alignment: Alignment.topCenter,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 520),
                    child: SingleChildScrollView(
                      padding: EdgeInsets.symmetric(
                        horizontal: UiScale.s(20),
                      ),
                      child: Column(
                        children: [
                          SizedBox(height: UiScale.s(20)),
                      
                      // Today's Steps Header
                      _buildStepsHeader(),
                      
                      SizedBox(height: UiScale.s(16)),
                      
                      // Steps List
                      _buildStepsList(controller),
                      
                      SizedBox(height: UiScale.s(24)),
                      
                      // Today's Reflection Prompt Card
                      _buildReflectionPromptCard(controller),
                      
                      SizedBox(height: UiScale.s(20)),
                      
                      // Your Sacred Space Card
                      _buildJournalCard(controller),
                      
                      SizedBox(height: UiScale.s(24)),
                      
                      // Action Buttons
                      _buildActionButtons(controller),
                      
                      SizedBox(height: UiScale.s(20)),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(StepsController controller) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: UiScale.s(20),
        vertical: UiScale.s(16),
      ),
      child: Row(
        children: [
          // Back button
          GestureDetector(
            onTap: controller.goBack,
            child: GlassRing(
              size: UiScale.s(40),
              stroke: 0.8,
              child: Center(
                child: Icon(
                  Icons.arrow_back,
                  color: AppTheme.textPrimary,
                  size: UiScale.s(20),
                ),
              ),
            ),
          ),
          
          const Spacer(),
          
          // Center title
          Column(
            children: [
              Text(
                '12-Step Alchemy',
                style: AppTheme.headingMedium.copyWith(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                'Transformational Recovery Journal',
                style: AppTheme.bodyMedium.copyWith(
                  color: AppTheme.textPrimary,
                  fontSize: 12,
                ),
              ),
            ],
          ),
          
          const Spacer(),
          
          // Download button
          GestureDetector(
            onTap: controller.downloadJournal,
            child: GlassRing(
              size: 40,
              stroke: 0.8,
              child: const Center(
                child: Icon(
                  Icons.download,
                  color: AppTheme.textPrimary,
                  size: 20,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStepsHeader() {
    return Row(
      children: [
        const Icon(
          Icons.menu,
          color: AppTheme.textPrimary,
          size: 20,
        ),
        const SizedBox(width: 8),
        Text(
          'Today\'s Steps',
          style: AppTheme.headingMedium.copyWith(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: AppTheme.textPrimary,
          ),
        ),
      ],
    );
  }

  Widget _buildStepsList(StepsController controller) {
    return Obx(() => Column(
      children: controller.steps.take(3).map((step) => _buildStepCard(step, controller)).toList(),
    ));
  }

  Widget _buildStepCard(RecoveryStep step, StepsController controller) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.surfaceColor.withOpacity(0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: const Color(0xFF463C25),
          width: 1,
        ),
      ),
      child: Row(
        children: [
          // Step Number
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: AppTheme.accentPurple.withOpacity(0.2),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Center(
              child: Text(
                '${step.number}',
                style: AppTheme.bodyMedium.copyWith(
                  color: AppTheme.accentPurple,
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
            ),
          ),
          
          const SizedBox(width: 16),
          
          // Step Text
          Expanded(
            child: Text(
              step.title,
              style: AppTheme.bodyMedium.copyWith(
                color: AppTheme.textPrimary,
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
          ),
          
          // Select Button
          GestureDetector(
            onTap: () => controller.selectStep(step.number),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: step.number == controller.currentStep.value 
                    ? AppTheme.accentPurple
                    : AppTheme.surfaceColor,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: step.number == controller.currentStep.value 
                      ? AppTheme.accentPurple
                      : const Color(0xFF463C25),
                  width: 1,
                ),
              ),
              child: Text(
                step.number == controller.currentStep.value ? 'Selected' : 'Select',
                style: AppTheme.bodyMedium.copyWith(
                  color: step.number == controller.currentStep.value 
                      ? Colors.white
                      : AppTheme.textPrimary,
                  fontWeight: FontWeight.w600,
                  fontSize: 12,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildChooseStepCard(StepsController controller) {
    return CustomCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header with icon
          Row(
            children: [
              GlassRing(
                size: 40,
                stroke: 0.8,
                child: const Icon(
                  Icons.waves,
                  color: AppTheme.textPrimary,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Choose Your Step',
                      style: AppTheme.headingMedium.copyWith(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      'Select which step you\'d like to work on today',
                      style: AppTheme.bodyMedium.copyWith(
                        color: AppTheme.textPrimary,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          
          const SizedBox(height: 20),
          
          // Step Dropdown
          Obx(() => GestureDetector(
            onTap: _showStepSelectionDialog,
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppTheme.buttonColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: const Color(0xFF463C25),
                  width: 1,
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Step ${controller.currentStep.value} - ${controller.getCurrentStep().title}: ${controller.getCurrentStep().subtitle}',
                      style: AppTheme.bodyMedium.copyWith(
                        color: AppTheme.textPrimary,
                        fontSize: 14,
                      ),
                    ),
                  ),
                  const Icon(
                    Icons.keyboard_arrow_down,
                    color: AppTheme.textPrimary,
                    size: 20,
                  ),
                ],
              ),
            ),
          )),
        ],
      ),
    );
  }

  Widget _buildReflectionPromptCard(StepsController controller) {
    return CustomCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header with icon
          Row(
            children: [
              GlassRing(
                size: 40,
                stroke: 0.8,
                child: const Icon(
                  Icons.lightbulb,
                  color: AppTheme.textPrimary,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Today\'s Reflection Prompt',
                      style: AppTheme.headingMedium.copyWith(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          
          const SizedBox(height: 16),
          
          // Reflection Text
          Obx(() => Text(
            controller.getCurrentStep().description,
            style: AppTheme.bodyMedium.copyWith(
              color: AppTheme.textPrimary,
              fontSize: 14,
              height: 1.5,
            ),
          )),
          
          const SizedBox(height: 16),
          
          // AI-Generated Guidance
          Row(
            children: [
              Text(
                'AI-Generated Guidance',
                style: AppTheme.caption.copyWith(
                  color: AppTheme.accentPurple,
                  fontSize: 12,
                ),
              ),
              const SizedBox(width: 4),
              const Icon(
                Icons.help_outline,
                color: AppTheme.accentPurple,
                size: 12,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildJournalCard(StepsController controller) {
    return CustomCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header with icon and auto-saving status
          Row(
            children: [
              GlassRing(
                size: 40,
                stroke: 0.8,
                child: const Icon(
                  Icons.edit,
                  color: AppTheme.textPrimary,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Your Sacred Space',
                      style: AppTheme.headingMedium.copyWith(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      'Write freely, without judgment',
                      style: AppTheme.bodyMedium.copyWith(
                        color: AppTheme.textPrimary,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),
              Obx(() => Text(
                controller.isAutoSaving.value ? 'Auto-saving' : 'Not saving',
                style: AppTheme.caption.copyWith(
                  color: AppTheme.textPrimary,
                  fontSize: 12,
                ),
              )),
            ],
          ),
          
          const SizedBox(height: 16),
          
          // Journal Input
          CustomTextField(
            controller: controller.journalController,
            hintText: 'Begin writing your thoughts, feelings, and reflections here. This is your safe space to explore Step 1 with complete honesty and self-compassion...',
            maxLines: 8,
            maxLength: 5000,
          ),
          
          const SizedBox(height: 16),
          
          // Divider
          Container(
            height: 1,
            color: AppTheme.surfaceColor,
          ),
          
          const SizedBox(height: 12),
          
          // Status Bar
          Row(
            children: [
              // Word and character count
              Obx(() => Text(
                '${controller.wordCount.value} words • ${controller.characterCount.value} characters',
                style: AppTheme.caption.copyWith(
                  color: AppTheme.textPrimary,
                  fontSize: 12,
                ),
              )),
              
              const Spacer(),
              
              // Voice input button
              GestureDetector(
                onTap: controller.startVoiceInput,
                child: GlassRing(
                  size: 32,
                  stroke: 0.8,
                  child: const Icon(
                    Icons.mic,
                    color: AppTheme.textPrimary,
                    size: 16,
                  ),
                ),
              ),
              
              const SizedBox(width: 8),
              
              // Keyboard toggle button
              GestureDetector(
                onTap: controller.toggleKeyboard,
                child: GlassRing(
                  size: 32,
                  stroke: 0.8,
                  child: const Icon(
                    Icons.edit,
                    color: AppTheme.textPrimary,
                    size: 16,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildActionButtons(StepsController controller) {
    return Column(
      children: [
        // Save Draft Button
        Obx(() => GestureDetector(
          onTap: controller.isLoading.value ? null : controller.saveDraft,
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 16),
            decoration: BoxDecoration(
              color: AppTheme.buttonColor.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: const Color(0xFF463C25),
                width: 1,
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (controller.isLoading.value)
                  const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation<Color>(AppTheme.textPrimary),
                    ),
                  )
                else ...[
                  const Icon(
                    Icons.save,
                    color: AppTheme.textPrimary,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Save Draft',
                    style: AppTheme.bodyMedium.copyWith(
                      color: AppTheme.textPrimary,
                      fontWeight: FontWeight.w600,
                      fontSize: 16,
                    ),
                  ),
                ],
              ],
            ),
          ),
        )),
        
        const SizedBox(height: 12),
        
        // Download PDF Button
        Obx(() => GestureDetector(
          onTap: controller.isLoading.value ? null : controller.downloadPDF,
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 16),
            decoration: BoxDecoration(
              color: AppTheme.buttonColor.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: const Color(0xFF463C25),
                width: 1,
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (controller.isLoading.value)
                  const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation<Color>(AppTheme.textPrimary),
                    ),
                  )
                else ...[
                  const Icon(
                    Icons.picture_as_pdf,
                    color: AppTheme.textPrimary,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Download PDF',
                    style: AppTheme.bodyMedium.copyWith(
                      color: AppTheme.textPrimary,
                      fontWeight: FontWeight.w600,
                      fontSize: 16,
                    ),
                  ),
                ],
              ],
            ),
          ),
        )),
        
        const SizedBox(height: 12),
        
        // Share with Sponsor Button
        Obx(() => GestureDetector(
          onTap: controller.isLoading.value ? null : controller.shareWithSponsor,
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 16),
            decoration: BoxDecoration(
              color: AppTheme.buttonColor.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: const Color(0xFF463C25),
                width: 1,
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (controller.isLoading.value)
                  const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation<Color>(AppTheme.textPrimary),
                    ),
                  )
                else ...[
                  const Icon(
                    Icons.share,
                    color: AppTheme.textPrimary,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Share with Sponsor',
                    style: AppTheme.bodyMedium.copyWith(
                      color: AppTheme.textPrimary,
                      fontWeight: FontWeight.w600,
                      fontSize: 16,
                    ),
                  ),
                ],
              ],
            ),
          ),
        )),
      ],
    );
  }

  void _showStepSelectionDialog() {
    final controller = Get.find<StepsController>();
    
    Get.bottomSheet(
      Container(
        decoration: BoxDecoration(
          color: AppTheme.cardColor,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Handle
            Container(
              margin: const EdgeInsets.only(top: 12),
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppTheme.textSecondary,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            
            const SizedBox(height: 20),
            
            // Title
            Text(
              'Choose Your Step',
              style: AppTheme.headingMedium.copyWith(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            
            const SizedBox(height: 20),
            
            // Steps List
            Flexible(
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: controller.steps.length,
                itemBuilder: (context, index) {
                  final step = controller.steps[index];
                  return Obx(() => GestureDetector(
                    onTap: () {
                      controller.setCurrentStep(step.number);
                      Get.back();
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                      decoration: BoxDecoration(
                        color: controller.currentStep.value == step.number
                            ? AppTheme.accentPurple.withOpacity(0.2)
                            : Colors.transparent,
                        border: Border(
                          bottom: BorderSide(
                            color: AppTheme.surfaceColor,
                            width: 1,
                          ),
                        ),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 32,
                            height: 32,
                            decoration: BoxDecoration(
                              color: controller.currentStep.value == step.number
                                  ? AppTheme.accentPurple
                                  : AppTheme.surfaceColor,
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Center(
                              child: Text(
                                '${step.number}',
                                style: AppTheme.bodyMedium.copyWith(
                                  color: controller.currentStep.value == step.number
                                      ? Colors.white
                                      : AppTheme.textPrimary,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  step.title,
                                  style: AppTheme.bodyMedium.copyWith(
                                    color: AppTheme.textPrimary,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                Text(
                                  step.subtitle,
                                  style: AppTheme.caption.copyWith(
                                    color: AppTheme.textPrimary,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (controller.currentStep.value == step.number)
                            const Icon(
                              Icons.check,
                              color: AppTheme.accentPurple,
                              size: 20,
                            ),
                        ],
                      ),
                    ),
                  ));
                },
              ),
            ),
            
            const SizedBox(height: 20),
          ],
        ),
      ),
      isScrollControlled: true,
    );
  }
}
