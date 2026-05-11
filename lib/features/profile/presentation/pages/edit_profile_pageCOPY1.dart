import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/custom_background.dart';
import '../controllers/profile_controller.dart';
import 'package:image_picker/image_picker.dart';

class EditProfilePage extends StatefulWidget {
  const EditProfilePage({super.key});

  @override
  State<EditProfilePage> createState() => _EditProfilePageState();
}

class _EditProfilePageState extends State<EditProfilePage> {
  final ProfileController controller = Get.isRegistered<ProfileController>()
      ? Get.find<ProfileController>()
      : Get.put(ProfileController());
  final List<Worker> _workers = [];
  final TextEditingController nameController = TextEditingController();
  final TextEditingController bioController = TextEditingController();
  final TextEditingController cityController = TextEditingController();
  final TextEditingController workplaceController = TextEditingController();
  final TextEditingController educationController = TextEditingController();
  final TextEditingController homeTownController = TextEditingController();
  final TextEditingController relationshipController = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  @override
  void initState() {
    super.initState();
    // Initialize controllers with current values
    nameController.text = controller.userName.value;
    bioController.text = controller.userBio.value;
    cityController.text = controller.currentCity.value;
    workplaceController.text = controller.workplace.value;
    educationController.text = controller.education.value;
    homeTownController.text = controller.homeTown.value;
    relationshipController.text = controller.relationshipStatus.value;

    // Keep text fields in sync if controller changes later
    _workers.add(ever(controller.userName, (val) {
      if (nameController.text != val) nameController.text = val;
    }));
    _workers.add(ever(controller.userBio, (val) {
      if (bioController.text != val) bioController.text = val;
    }));
    _workers.add(ever(controller.currentCity, (val) {
      if (cityController.text != val) cityController.text = val;
    }));
    _workers.add(ever(controller.workplace, (val) {
      if (workplaceController.text != val) workplaceController.text = val;
    }));
    _workers.add(ever(controller.education, (val) {
      if (educationController.text != val) educationController.text = val;
    }));
    _workers.add(ever(controller.homeTown, (val) {
      if (homeTownController.text != val) homeTownController.text = val;
    }));
    _workers.add(ever(controller.relationshipStatus, (val) {
      if (relationshipController.text != val) {
        relationshipController.text = val;
      }
    }));
  }

  @override
  void dispose() {
    for (final w in _workers) {
      w.dispose();
    }
    nameController.dispose();
    bioController.dispose();
    cityController.dispose();
    workplaceController.dispose();
    educationController.dispose();
    homeTownController.dispose();
    relationshipController.dispose();
    super.dispose();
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
              _buildHeader(),

              // Form Content
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 20),

                        _buildCoverSection(),
                        const SizedBox(height: 24),

                        // Profile Picture Section
                        _buildProfilePictureSection(),

                        const SizedBox(height: 32),

                        // Name Field
                        _buildNameField(),

                        const SizedBox(height: 24),

                        // Bio Field
                        _buildBioField(),

                        const SizedBox(height: 24),

                        _buildDetailsFields(),

                        const SizedBox(height: 40),

                        // Save Button
                        _buildSaveButton(),
                      ],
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

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      child: Row(
        children: [
          // Back Button
          GestureDetector(
            onTap: () => Get.back(),
            child: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppTheme.cardColor.withOpacity(0.8),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: AppTheme.buttonColor.withOpacity(0.2),
                  width: 1,
                ),
              ),
              child: Icon(
                Icons.arrow_back_ios_new,
                color: AppTheme.textPrimary,
                size: 20,
              ),
            ),
          ),

          const SizedBox(width: 16),

          // Title
          Expanded(
            child: Text(
              'Edit Profile',
              style: AppTheme.headingMedium.copyWith(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProfilePictureSection() {
    return Center(
      child: Column(
        children: [
          Obx(() {
            final imageBytes = controller.selectedProfileImageBytes.value;
            final photoUrl = controller.profilePhotoUrl.value;
            final hasPreview = imageBytes != null;
            final hasRemote = photoUrl != null && photoUrl.isNotEmpty;

            return Stack(
              alignment: Alignment.center,
              children: [
                Container(
                  width: 100,
                  height: 100,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        AppTheme.accentPurple.withOpacity(0.3),
                        AppTheme.accentPurple.withOpacity(0.1),
                      ],
                    ),
                    borderRadius: BorderRadius.circular(50),
                    border: Border.all(
                      color: AppTheme.buttonColor.withOpacity(0.3),
                      width: 2,
                    ),
                  ),
                  child: ClipOval(
                    child: hasPreview
                        ? Image.memory(
                            imageBytes,
                            fit: BoxFit.cover,
                            gaplessPlayback: true,
                          )
                        : hasRemote
                        ? Image.network(
                            photoUrl,
                            fit: BoxFit.cover,
                            loadingBuilder: (context, child, loadingProgress) {
                              if (loadingProgress == null) {
                                return child;
                              }
                              return const Center(
                                child: SizedBox(
                                  height: 24,
                                  width: 24,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                ),
                              );
                            },
                            errorBuilder: (_, __, ___) =>
                                _buildAvatarPlaceholder(),
                          )
                        : _buildAvatarPlaceholder(),
                  ),
                ),
                Positioned(
                  bottom: 4,
                  right: 4,
                  child: Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      color: AppTheme.accentPurple,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: AppTheme.backgroundColor,
                        width: 2,
                      ),
                    ),
                    child: const Icon(
                      Icons.camera_alt,
                      color: Colors.white,
                      size: 14,
                    ),
                  ),
                ),
              ],
            );
          }),

          const SizedBox(height: 16),

          Obx(() {
            final disabled = controller.isLoading.value;
            return TextButton(
              onPressed: disabled ? null : _showPhotoOptions,
              child: Text(
                'Change Photo',
                style: AppTheme.bodyMedium.copyWith(
                  color: disabled
                      ? AppTheme.textSecondary
                      : AppTheme.accentPurple,
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
            );
          }),

          const SizedBox(height: 4),

          Text(
            'JPG or PNG, max 5 MB',
            style: AppTheme.caption.copyWith(
              color: AppTheme.textSecondary,
              fontSize: 12,
            ),
          ),

          Obx(() {
            if (!controller.hasSelectedProfilePhoto) {
              return const SizedBox.shrink();
            }
            return Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                'New photo selected — save to apply',
                style: AppTheme.caption.copyWith(
                  color: AppTheme.accentPurple,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildCoverSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Cover photo',
          style: AppTheme.headingMedium.copyWith(
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 10),
        Obx(() {
          final coverBytes = controller.selectedCoverImageBytes.value;
          final coverUrl = controller.coverPhotoUrl.value;
          final hasPreview = coverBytes != null;
          final hasRemote = coverUrl != null && coverUrl.isNotEmpty;

          Widget content;
          if (hasPreview) {
            content = Image.memory(
              coverBytes,
              fit: BoxFit.cover,
              width: double.infinity,
              height: 160,
            );
          } else if (hasRemote) {
            content = Image.network(
              coverUrl,
              fit: BoxFit.cover,
              width: double.infinity,
              height: 160,
              errorBuilder: (_, __, ___) => _coverPlaceholder(),
              loadingBuilder: (context, child, progress) {
                if (progress == null) return child;
                return const SizedBox(
                  height: 160,
                  child: Center(
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                );
              },
            );
          } else {
            content = _coverPlaceholder();
          }

          return ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Container(
              height: 160,
              width: double.infinity,
              decoration: BoxDecoration(
                color: AppTheme.surfaceColor.withOpacity(0.8),
                border: Border.all(
                  color: AppTheme.buttonColor.withOpacity(0.2),
                ),
              ),
              child: Stack(
                children: [
                  Positioned.fill(child: content),
                  Positioned(
                    top: 8,
                    right: 8,
                    child: ElevatedButton.icon(
                      onPressed: controller.isLoading.value
                          ? null
                          : () => controller.pickCoverPhoto(ImageSource.gallery),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.white.withOpacity(0.9),
                        foregroundColor: Colors.black87,
                        padding: const EdgeInsets.symmetric(
                          vertical: 8,
                          horizontal: 10,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      icon: const Icon(Icons.photo_camera_outlined, size: 16),
                      label: Text(
                        hasRemote || hasPreview ? 'Change' : 'Add',
                        style: AppTheme.bodyMedium.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        }),
      ],
    );
  }

  Widget _coverPlaceholder() {
    return Container(
      color: Colors.black.withOpacity(0.08),
      child: const Center(
        child: Icon(
          Icons.image,
          size: 28,
          color: Colors.white70,
        ),
      ),
    );
  }

  void _showPhotoOptions() {
    Get.bottomSheet(
      Container(
        decoration: BoxDecoration(
          color: AppTheme.cardColor,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          border: Border.all(
            color: AppTheme.buttonColor.withOpacity(0.15),
            width: 1,
          ),
        ),
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: AppTheme.buttonColor.withOpacity(0.3),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              _buildPhotoAction(
                icon: Icons.photo_camera_outlined,
                label: 'Take Photo',
                onTap: () {
                  Get.back();
                  controller.pickProfilePhoto(ImageSource.camera);
                },
              ),
              const SizedBox(height: 12),
              _buildPhotoAction(
                icon: Icons.photo_outlined,
                label: 'Choose from Gallery',
                onTap: () {
                  Get.back();
                  controller.pickProfilePhoto(ImageSource.gallery);
                },
              ),
              Obx(() {
                if (!controller.hasSelectedProfilePhoto) {
                  return const SizedBox.shrink();
                }
                return Column(
                  children: [
                    const SizedBox(height: 12),
                    _buildPhotoAction(
                      icon: Icons.refresh,
                      label: 'Reset Selected Photo',
                      onTap: () {
                        Get.back();
                        controller.clearSelectedProfilePhoto();
                      },
                    ),
                  ],
                );
              }),
            ],
          ),
        ),
      ),
      backgroundColor: Colors.transparent,
    );
  }

  Widget _buildPhotoAction({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
        decoration: BoxDecoration(
          color: AppTheme.surfaceColor.withOpacity(0.6),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: AppTheme.buttonColor.withOpacity(0.2),
            width: 1,
          ),
        ),
        child: Row(
          children: [
            Icon(icon, color: AppTheme.accentPurple, size: 20),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                label,
                style: AppTheme.bodyMedium.copyWith(
                  color: AppTheme.textPrimary,
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const Icon(
              Icons.chevron_right,
              color: AppTheme.textSecondary,
              size: 18,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAvatarPlaceholder() {
    return Container(
      width: double.infinity,
      height: double.infinity,
      alignment: Alignment.center,
      color: Colors.transparent,
      child: Icon(
        Icons.person,
        size: 48,
        color: AppTheme.textPrimary.withOpacity(0.8),
      ),
    );
  }

  Widget _buildNameField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Full Name',
          style: AppTheme.bodyMedium.copyWith(
            color: AppTheme.textPrimary,
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: nameController,
          style: AppTheme.bodyMedium.copyWith(
            color: AppTheme.textPrimary,
            fontSize: 16,
          ),
          decoration: InputDecoration(
            hintText: 'Enter your full name',
            hintStyle: AppTheme.bodyMedium.copyWith(
              color: AppTheme.textSecondary,
              fontSize: 16,
            ),
            filled: true,
            fillColor: AppTheme.cardColor.withOpacity(0.8),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(
                color: AppTheme.buttonColor.withOpacity(0.2),
                width: 1,
              ),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(
                color: AppTheme.buttonColor.withOpacity(0.2),
                width: 1,
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: AppTheme.accentPurple, width: 2),
            ),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 16,
            ),
          ),
          validator: (value) {
            if (value == null || value.trim().isEmpty) {
              return 'Please enter your name';
            }
            return null;
          },
        ),
      ],
    );
  }

  Widget _buildBioField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Bio',
          style: AppTheme.bodyMedium.copyWith(
            color: AppTheme.textPrimary,
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: bioController,
          maxLines: 4,
          textInputAction: TextInputAction.done,
          style: AppTheme.bodyMedium.copyWith(
            color: AppTheme.textPrimary,
            fontSize: 16,
          ),
          decoration: InputDecoration(
            hintText: 'Tell us about yourself...',
            hintStyle: AppTheme.bodyMedium.copyWith(
              color: AppTheme.textSecondary,
              fontSize: 16,
            ),
            filled: true,
            fillColor: AppTheme.cardColor.withOpacity(0.8),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(
                color: AppTheme.buttonColor.withOpacity(0.2),
                width: 1,
              ),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(
                color: AppTheme.buttonColor.withOpacity(0.2),
                width: 1,
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: AppTheme.accentPurple, width: 2),
            ),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 16,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDetailsFields() {
    InputDecoration _dec(String label) => InputDecoration(
          labelText: label,
          labelStyle: AppTheme.bodyMedium.copyWith(
            color: AppTheme.textSecondary,
          ),
          filled: true,
          fillColor: AppTheme.surfaceColor.withOpacity(0.4),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(
              color: AppTheme.buttonColor.withOpacity(0.2),
            ),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(
              color: AppTheme.accentPurple.withOpacity(0.6),
            ),
          ),
        );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Details',
          style: AppTheme.headingMedium.copyWith(
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 12),
        TextFormField(
          controller: cityController,
          decoration: _dec('Current city'),
        ),
        const SizedBox(height: 12),
        TextFormField(
          controller: workplaceController,
          decoration: _dec('Workplace'),
        ),
        const SizedBox(height: 12),
        TextFormField(
          controller: educationController,
          decoration: _dec('Education'),
        ),
        const SizedBox(height: 12),
        TextFormField(
          controller: homeTownController,
          decoration: _dec('Home town'),
        ),
        const SizedBox(height: 12),
        TextFormField(
          controller: relationshipController,
          decoration: _dec('Relationship status'),
        ),
      ],
    );
  }

  Widget _buildSaveButton() {
    return Obx(
      () => SizedBox(
        width: double.infinity,
        child: ElevatedButton(
          onPressed: controller.isLoading.value ? null : _saveProfile,
          style: ElevatedButton.styleFrom(
            backgroundColor: AppTheme.accentPurple,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 16),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            elevation: 0,
          ),
          child: controller.isLoading.value
              ? const SizedBox(
                  height: 20,
                  width: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                  ),
                )
              : Text(
                  'Save Changes',
                  style: AppTheme.bodyMedium.copyWith(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
        ),
      ),
    );
  }

  void _saveProfile() async {
    if (_formKey.currentState!.validate()) {
      await controller.updateUserProfile(
        fullName: nameController.text.trim(),
        bio: bioController.text.trim(),
        currentCityValue: cityController.text.trim(),
        workplaceValue: workplaceController.text.trim(),
        educationValue: educationController.text.trim(),
        homeTownValue: homeTownController.text.trim(),
        relationshipStatusValue: relationshipController.text.trim(),
      );

      // Wait a moment for the success message to show, then navigate back
      Future.delayed(const Duration(milliseconds: 1500), () {
        if (!controller.isLoading.value) {
          Get.back();
        }
      });
    }
  }
}
