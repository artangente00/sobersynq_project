import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/custom_background.dart';
import '../../../../core/models/emergency_contact.dart';
import '../../../../core/utils/ui_scale.dart';
import '../controllers/emergency_controller.dart';

class ContactSelectionPage extends StatelessWidget {
  final EmergencyController controller;

  const ContactSelectionPage({
    super.key,
    required this.controller,
  });

  Future<void> _closePage(BuildContext context) async {
    FocusManager.instance.primaryFocus?.unfocus();
    final popped = await Navigator.of(context).maybePop();
    if (popped) return;

    final nav = Get.key.currentState;
    if (nav != null && nav.canPop()) {
      nav.pop();
    }
  }

  bool _isSelected(EmergencyContact contact) {
    return controller.selectedContacts.any(
      (c) => c.id == contact.id || c.phoneNumber == contact.phoneNumber,
    );
  }

  Future<void> _handleContactToggle(
    BuildContext context,
    EmergencyContact contact,
  ) async {
    final isSelected = _isSelected(contact);
    if (isSelected) {
      controller.toggleContactSelection(contact);
      return;
    }

    controller.toggleContactSelection(contact);
    await _openLabelEditor(
      context: context,
      contact: contact,
      title: 'Add Contact Label',
    );
  }

  Future<void> _openLabelEditor({
    required BuildContext context,
    required EmergencyContact contact,
    String title = 'Edit Contact Label',
  }) async {
    EmergencyContact? selected;
    for (final c in controller.selectedContacts) {
      if (c.id == contact.id || c.phoneNumber == contact.phoneNumber) {
        selected = c;
        break;
      }
    }
    if (selected == null) return;
    final selectedContact = selected;

    final textController = TextEditingController(
      text: selectedContact.customLabel,
    );
    final result = await showDialog<String>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: AppTheme.cardColor,
          title: Text(
            title,
            style: AppTheme.headingMedium.copyWith(fontSize: 20),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                selectedContact.name,
                style: AppTheme.bodyMedium.copyWith(
                  color: AppTheme.textPrimary.withOpacity(0.8),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: textController,
                autofocus: true,
                style: AppTheme.bodyMedium.copyWith(color: AppTheme.textPrimary),
                decoration: InputDecoration(
                  hintText: 'e.g. Sponsor, Therapist, Sister',
                  hintStyle: AppTheme.bodyMedium.copyWith(
                    color: AppTheme.textPrimary.withOpacity(0.5),
                  ),
                  filled: true,
                  fillColor: AppTheme.surfaceColor,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: const BorderSide(color: Color(0xFF463C25)),
                  ),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(null),
              child: const Text('Skip'),
            ),
            ElevatedButton(
              onPressed: () =>
                  Navigator.of(dialogContext).pop(textController.text.trim()),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.accentPurple,
                foregroundColor: Colors.white,
              ),
              child: const Text('Save'),
            ),
          ],
        );
      },
    );

    if (result == null) return;
    await controller.updateContactLabel(
      contact: selectedContact,
      customLabel: result,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      body: CustomBackground(
        child: SafeArea(
          child: Column(
            children: [
              // Header
              _buildHeader(context),
              
              // Content
              Expanded(
                child: Align(
                  alignment: Alignment.topCenter,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 520),
                    child: _buildContent(context),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: UiScale.s(20),
        vertical: UiScale.s(16),
      ),
      child: Row(
        children: [
          // Back button
          GestureDetector(
            behavior: HitTestBehavior.translucent,
            onTap: () async => _closePage(context),
            child: Container(
              width: UiScale.s(40),
              height: UiScale.s(40),
              decoration: BoxDecoration(
                color: AppTheme.surfaceColor,
                borderRadius: BorderRadius.circular(UiScale.s(20)),
                border: Border.all(
                  color: const Color(0xFF463C25),
                  width: 1,
                ),
              ),
              child: Center(
                child: Icon(
                  Icons.arrow_back,
                  color: AppTheme.textPrimary,
                  size: UiScale.s(20),
                ),
              ),
            ),
          ),

          SizedBox(width: UiScale.s(16)),

          // Title
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Emergency Contacts',
                  style: AppTheme.headingMedium.copyWith(
                    fontSize: UiScale.s(20),
                    fontWeight: FontWeight.bold,
                  ),
                ),
                SizedBox(height: UiScale.s(2)),
                Obx(() => Text(
                  '${controller.selectedContacts.length}/5 selected',
                  style: AppTheme.bodyMedium.copyWith(
                    color: AppTheme.textPrimary,
                    fontSize: UiScale.s(12),
                  ),
                )),
              ],
            ),
          ),

          // Done button
          Obx(
            () => SizedBox(
              height: UiScale.s(40),
              child: TextButton(
                onPressed: () async => _closePage(context),
                style: TextButton.styleFrom(
                  minimumSize: Size(UiScale.s(76), UiScale.s(40)),
                  padding: EdgeInsets.symmetric(
                    horizontal: UiScale.s(16),
                    vertical: UiScale.s(8),
                  ),
                  tapTargetSize: MaterialTapTargetSize.padded,
                  backgroundColor: controller.selectedContacts.isNotEmpty
                      ? AppTheme.accentPurple
                      : AppTheme.textPrimary.withOpacity(0.3),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(UiScale.s(20)),
                  ),
                ),
                child: Text(
                  'Done',
                  style: AppTheme.bodyMedium.copyWith(
                    color: controller.selectedContacts.isNotEmpty
                        ? Colors.white
                        : AppTheme.textPrimary.withOpacity(0.5),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildContent(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: UiScale.s(20)),
      child: Column(
        children: [
          SizedBox(height: UiScale.s(20)),
          
          // Permission check
          Obx(() {
            if (!controller.hasContactPermission.value) {
              return _buildPermissionRequest();
            }
            
            if (controller.isLoadingContacts.value) {
              return _buildLoadingState();
            }
            
            if (controller.availableContacts.isEmpty) {
              return _buildNoContacts();
            }
            
            return _buildContactsList(context);
          }),
        ],
      ),
    );
  }

  Widget _buildPermissionRequest() {
    return Expanded(
      child: Center(
        child: Container(
          padding: const EdgeInsets.all(30),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 80,
                height: 80,
                decoration: BoxDecoration(
                  color: AppTheme.accentPurple.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(40),
                ),
                child: const Icon(
                  Icons.security,
                  color: AppTheme.accentPurple,
                  size: 40,
                ),
              ),
              const SizedBox(height: 24),
              Text(
                'Permission Required',
                style: AppTheme.headingMedium.copyWith(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              Text(
                'We need access to your contacts to set up emergency contacts for immediate help and support.',
                style: AppTheme.bodyMedium.copyWith(
                  color: AppTheme.textPrimary,
                  fontSize: 16,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 32),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: controller.requestContactPermissionAndLoad,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.accentPurple,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text(
                    'Continue',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 16,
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

  Widget _buildLoadingState() {
    return const Expanded(
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(
              color: AppTheme.accentPurple,
            ),
            SizedBox(height: 16),
            Text(
              'Loading contacts...',
              style: TextStyle(
                color: AppTheme.textPrimary,
                fontSize: 16,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNoContacts() {
    return Expanded(
      child: Center(
        child: Container(
          padding: const EdgeInsets.all(30),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 80,
                height: 80,
                decoration: BoxDecoration(
                  color: AppTheme.textPrimary.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(40),
                ),
                child: const Icon(
                  Icons.contacts_outlined,
                  color: AppTheme.textPrimary,
                  size: 40,
                ),
              ),
              const SizedBox(height: 24),
              Text(
                'No Contacts Found',
                style: AppTheme.headingMedium.copyWith(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              Text(
                'No contacts with phone numbers were found on your device.',
                style: AppTheme.bodyMedium.copyWith(
                  color: AppTheme.textPrimary,
                  fontSize: 16,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildContactsList(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          // Emergency active banner: tap any contact to send now
          Obx(() {
            if (!controller.isEmergencyActive.value) {
              return const SizedBox.shrink();
            }

            return Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              margin: const EdgeInsets.only(bottom: 16),
              decoration: BoxDecoration(
                color: Colors.red.withOpacity(0.12),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.red.withOpacity(0.35)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.warning_amber_rounded, color: Colors.red),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Emergency is active — tap a contact to send your alert now.',
                      style: AppTheme.bodyMedium.copyWith(
                        color: AppTheme.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            );
          }),

          // Selected contacts summary
          Obx(() {
            if (controller.selectedContacts.isEmpty) {
              return const SizedBox.shrink();
            }
            
            return Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              margin: const EdgeInsets.only(bottom: 20),
              decoration: BoxDecoration(
                color: AppTheme.accentPurple.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: AppTheme.accentPurple.withOpacity(0.3),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.check_circle,
                        color: AppTheme.accentPurple,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Selected Emergency Contacts:',
                        style: AppTheme.bodyMedium.copyWith(
                          fontWeight: FontWeight.w600,
                          color: AppTheme.accentPurple,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  ...controller.selectedContacts.map((contact) => Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.person,
                          size: 16,
                          color: AppTheme.accentPurple,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                contact.name,
                                style: AppTheme.bodyMedium.copyWith(
                                  fontSize: 14,
                                  color: AppTheme.textPrimary,
                                ),
                              ),
                              if (contact.customLabel.trim().isNotEmpty)
                                Padding(
                                  padding: const EdgeInsets.only(top: 2),
                                  child: Text(
                                    contact.customLabel.trim(),
                                    style: AppTheme.bodyMedium.copyWith(
                                      fontSize: 12,
                                      color: AppTheme.accentPurple,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                Text(
                                  contact.phoneNumber,
                                  style: AppTheme.bodyMedium.copyWith(
                                    fontSize: 12,
                                    color: AppTheme.textPrimary.withOpacity(0.7),
                                  ),
                                ),
                                const SizedBox(width: 6),
                                IconButton(
                                  onPressed: () => _openLabelEditor(
                                    context: Get.context ?? context,
                                    contact: contact,
                                  ),
                                  icon: const Icon(
                                    Icons.edit_outlined,
                                    size: 18,
                                    color: AppTheme.accentPurple,
                                  ),
                                  padding: EdgeInsets.zero,
                                  constraints: const BoxConstraints(
                                    minWidth: 20,
                                    minHeight: 20,
                                  ),
                                  visualDensity: VisualDensity.compact,
                                  tooltip: 'Edit label',
                                ),
                              ],
                            ),
                            if (contact.email.isNotEmpty)
                              Text(
                                contact.email,
                                style: AppTheme.bodyMedium.copyWith(
                                  fontSize: 11,
                                  color: AppTheme.textPrimary.withOpacity(0.6),
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                  )),
                ],
              ),
            );
          }),
          
          // Search bar
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: AppTheme.surfaceColor,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: const Color(0xFF463C25),
                width: 1,
              ),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.search,
                  color: AppTheme.textPrimary,
                  size: 20,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextField(
                    style: AppTheme.bodyMedium.copyWith(
                      color: AppTheme.textPrimary,
                    ),
                    decoration: InputDecoration(
                      hintText: 'Search contacts...',
                      hintStyle: AppTheme.bodyMedium.copyWith(
                        color: AppTheme.textPrimary.withOpacity(0.5),
                      ),
                      border: InputBorder.none,
                    ),
                    onChanged: (value) {
                      // TODO: Implement search functionality
                    },
                  ),
                ),
              ],
            ),
          ),
          
          const SizedBox(height: 16),
          
          // Contacts list
          Expanded(
            child: ListView.builder(
              itemCount: controller.availableContacts.length,
              itemBuilder: (context, index) {
                final contact = controller.availableContacts[index];
                return _buildContactTile(context, contact);
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildContactTile(BuildContext context, EmergencyContact contact) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: contact.isSelected 
            ? AppTheme.accentPurple.withOpacity(0.1)
            : AppTheme.surfaceColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: contact.isSelected 
              ? AppTheme.accentPurple
              : const Color(0xFF463C25),
          width: 1,
        ),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: CircleAvatar(
          radius: 24,
          backgroundColor: contact.isSelected 
              ? AppTheme.accentPurple
              : AppTheme.textPrimary.withOpacity(0.1),
          child: Text(
            contact.name.isNotEmpty ? contact.name[0].toUpperCase() : '?',
            style: TextStyle(
              color: contact.isSelected 
                  ? Colors.white
                  : AppTheme.textPrimary,
              fontWeight: FontWeight.bold,
              fontSize: 18,
            ),
          ),
        ),
        title: Text(
          contact.name,
          style: AppTheme.bodyMedium.copyWith(
            fontWeight: FontWeight.w600,
            color: contact.isSelected 
                ? AppTheme.accentPurple
                : AppTheme.textPrimary,
          ),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              contact.phoneNumber,
              style: AppTheme.bodyMedium.copyWith(
                fontSize: 12,
                color: AppTheme.textPrimary.withOpacity(0.7),
              ),
            ),
            if (contact.email.isNotEmpty)
              Text(
                contact.email,
                style: AppTheme.bodyMedium.copyWith(
                  fontSize: 11,
                  color: AppTheme.textPrimary.withOpacity(0.6),
                ),
              ),
            if (contact.customLabel.trim().isNotEmpty)
              Text(
                'Label: ${contact.customLabel.trim()}',
                style: AppTheme.bodyMedium.copyWith(
                  fontSize: 11,
                  color: AppTheme.accentPurple,
                  fontWeight: FontWeight.w600,
                ),
              ),
          ],
        ),
        trailing: Obx(() {
          final isSelected = _isSelected(contact);
          return Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (isSelected)
                IconButton(
                  onPressed: () => _openLabelEditor(
                    context: Get.context ?? Get.overlayContext ?? context,
                    contact: contact,
                  ),
                  icon: const Icon(
                    Icons.edit_outlined,
                    color: AppTheme.accentPurple,
                    size: 20,
                  ),
                  tooltip: 'Edit label',
                ),
              Checkbox(
                value: isSelected,
                onChanged: (value) async {
                  await _handleContactToggle(
                    Get.context ?? Get.overlayContext ?? context,
                    contact,
                  );
                },
                activeColor: AppTheme.accentPurple,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ],
          );
        }),
        onTap: () async {
          if (controller.isEmergencyActive.value) {
            await controller.sendEmergencyMessageToContact(contact);
            return;
          }

          await _handleContactToggle(
            Get.context ?? Get.overlayContext ?? context,
            contact,
          );
        },
        onLongPress: () {
          _openLabelEditor(
            context: Get.context ?? Get.overlayContext ?? context,
            contact: contact,
          );
        },
      ),
    );
  }
}
