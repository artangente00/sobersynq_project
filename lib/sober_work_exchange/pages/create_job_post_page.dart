import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../providers/work_exchange_provider.dart';
import '../models/work_exchange_model.dart';
import '../services/geo_filter_service.dart';

/// Form for creating or editing a job post
/// Comprehensive input with validation and location services
class CreateJobPostPage extends StatefulWidget {
  final WorkExchangePost? existingPost;

  const CreateJobPostPage({
    Key? key,
    this.existingPost,
  }) : super(key: key);

  @override
  State<CreateJobPostPage> createState() => _CreateJobPostPageState();
}

class _CreateJobPostPageState extends State<CreateJobPostPage> {
  final _formKey = GlobalKey<FormState>();
  final _descriptionController = TextEditingController();
  final _addressController = TextEditingController();
  final _payAmountController = TextEditingController();
  final GeoFilterService _geoFilterService = GeoFilterService();

  User? get _currentUser => FirebaseAuth.instance.currentUser;

  String get _currentUserName {
    final user = _currentUser;
    final displayName = user?.displayName?.trim();
    if (displayName != null && displayName.isNotEmpty) {
      return displayName;
    }
    final email = user?.email;
    if (email != null && email.contains('@')) {
      return email.split('@').first;
    }
    return 'SoberSynq Member';
  }

  String? get _currentUserPhoto => _currentUser?.photoURL;

  // Form state
  PostType _postType = PostType.seekingWork;
  JobType _jobType = JobType.dayLabor;
  JobCategory _category = JobCategory.general;
  PayType _payType = PayType.volunteer;
  PayRate? _payRate;
  bool _transportationAvailable = false;
  bool _transportationRequired = false;
  DateTime _startDate = DateTime.now();
  TimeOfDay _startTime = TimeOfDay.now();
  Duration? _estimatedDuration;
  Position? _selectedLocation;
  bool _isLoadingLocation = false;

  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    if (widget.existingPost != null) {
      _initializeFromExisting();
    }
  }

  void _initializeFromExisting() {
    final post = widget.existingPost!;
    _postType = post.postType;
    _jobType = post.jobType;
    _category = post.category;
    _payType = post.payType;
    _payRate = post.payRate;
    _descriptionController.text = post.description;
    _addressController.text = post.address;
    _payAmountController.text = post.payAmount?.toString() ?? '';
    _transportationAvailable = post.transportationAvailable;
    _transportationRequired = post.transportationRequired;
    _startDate = post.startDate;
    _startTime = TimeOfDay.fromDateTime(post.startDate);
    _estimatedDuration = post.estimatedDuration;
    _selectedLocation = Position(
      latitude: post.location.latitude,
      longitude: post.location.longitude,
      timestamp: DateTime.now(),
      accuracy: 0,
      altitude: 0,
      altitudeAccuracy: 0,
      heading: 0,
      headingAccuracy: 0,
      speed: 0,
      speedAccuracy: 0,
    );
  }

  @override
  void dispose() {
    _descriptionController.dispose();
    _addressController.dispose();
    _payAmountController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF1E1E2E),
      appBar: AppBar(
        backgroundColor: const Color(0xFF2D2D44),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.close, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          widget.existingPost != null ? 'Edit Post' : 'Create Post',
          style: const TextStyle(color: Colors.white),
        ),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            // Post Type
            _buildSectionTitle('I am...'),
            const SizedBox(height: 12),
            _buildPostTypeSelector(),
            const SizedBox(height: 24),

            // Job Type
            _buildSectionTitle('Job Type'),
            const SizedBox(height: 12),
            _buildJobTypeDropdown(),
            const SizedBox(height: 24),

            // Category
            _buildSectionTitle('Category'),
            const SizedBox(height: 12),
            _buildCategoryDropdown(),
            const SizedBox(height: 24),

            // Description
            _buildSectionTitle('Description'),
            const SizedBox(height: 12),
            _buildDescriptionField(),
            const SizedBox(height: 24),

            // Pay Type
            _buildSectionTitle('Compensation'),
            const SizedBox(height: 12),
            _buildPayTypeSelector(),
            if (_payType == PayType.paid) ...[
              const SizedBox(height: 16),
              _buildPayRateSelector(),
              const SizedBox(height: 16),
              _buildPayAmountField(),
            ],
            const SizedBox(height: 24),

            // Address
            _buildSectionTitle('Location'),
            const SizedBox(height: 12),
            _buildAddressField(),
            const SizedBox(height: 12),
            _buildLocationButton(),
            const SizedBox(height: 24),

            // Transportation
            _buildSectionTitle('Transportation'),
            const SizedBox(height: 12),
            _buildTransportationOptions(),
            const SizedBox(height: 24),

            // Start Date/Time
            _buildSectionTitle('Schedule'),
            const SizedBox(height: 12),
            _buildDateTimePickers(),
            const SizedBox(height: 16),
            _buildDurationSelector(),
            const SizedBox(height: 32),

            // Submit button
            _buildSubmitButton(),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(
        color: Colors.white,
        fontSize: 16,
        fontWeight: FontWeight.w600,
      ),
    );
  }

  Widget _buildPostTypeSelector() {
    return Row(
      children: PostType.values.map((type) {
        final isSelected = _postType == type;
        return Expanded(
          child: Padding(
            padding: const EdgeInsets.only(right: 8),
            child: GestureDetector(
              onTap: () => setState(() => _postType = type),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 16),
                decoration: BoxDecoration(
                  color: isSelected
                      ? const Color(0xFF4CAF50)
                      : const Color(0xFF2D2D44),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: isSelected
                        ? const Color(0xFF4CAF50)
                        : Colors.white12,
                  ),
                ),
                child: Text(
                  type.displayName,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: isSelected ? Colors.white : Colors.white70,
                    fontSize: 13,
                    fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                  ),
                ),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildJobTypeDropdown() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: const Color(0xFF2D2D44),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white12),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<JobType>(
          value: _jobType,
          isExpanded: true,
          dropdownColor: const Color(0xFF2D2D44),
          style: const TextStyle(color: Colors.white, fontSize: 14),
          icon: const Icon(Icons.arrow_drop_down, color: Colors.white54),
          items: JobType.values.map((type) {
            return DropdownMenuItem(
              value: type,
              child: Text(type.displayName),
            );
          }).toList(),
          onChanged: (value) {
            if (value != null) setState(() => _jobType = value);
          },
        ),
      ),
    );
  }

  Widget _buildCategoryDropdown() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: const Color(0xFF2D2D44),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white12),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<JobCategory>(
          value: _category,
          isExpanded: true,
          dropdownColor: const Color(0xFF2D2D44),
          style: const TextStyle(color: Colors.white, fontSize: 14),
          icon: const Icon(Icons.arrow_drop_down, color: Colors.white54),
          items: JobCategory.values.map((category) {
            return DropdownMenuItem(
              value: category,
              child: Text(category.displayName),
            );
          }).toList(),
          onChanged: (value) {
            if (value != null) setState(() => _category = value);
          },
        ),
      ),
    );
  }

  Widget _buildDescriptionField() {
    return TextFormField(
      controller: _descriptionController,
      maxLines: 5,
      maxLength: 500,
      style: const TextStyle(color: Colors.white),
      decoration: InputDecoration(
        hintText: 'Describe the work or service in detail...',
        hintStyle: const TextStyle(color: Colors.white38),
        filled: true,
        fillColor: const Color(0xFF2D2D44),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Colors.white12),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Colors.white12),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFF4CAF50)),
        ),
        counterStyle: const TextStyle(color: Colors.white54),
      ),
      validator: (value) {
        if (value == null || value.trim().isEmpty) {
          return 'Please provide a description';
        }
        if (value.trim().length < 20) {
          return 'Description must be at least 20 characters';
        }
        return null;
      },
    );
  }

  Widget _buildPayTypeSelector() {
    return Row(
      children: PayType.values.map((type) {
        final isSelected = _payType == type;
        return Expanded(
          child: Padding(
            padding: const EdgeInsets.only(right: 8),
            child: GestureDetector(
              onTap: () => setState(() {
                _payType = type;
                if (type == PayType.volunteer) {
                  _payRate = null;
                  _payAmountController.clear();
                }
              }),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 16),
                decoration: BoxDecoration(
                  color: isSelected
                      ? const Color(0xFF4CAF50)
                      : const Color(0xFF2D2D44),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: isSelected
                        ? const Color(0xFF4CAF50)
                        : Colors.white12,
                  ),
                ),
                child: Text(
                  type.displayName,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: isSelected ? Colors.white : Colors.white70,
                    fontSize: 14,
                    fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                  ),
                ),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildPayRateSelector() {
    return Row(
      children: PayRate.values.map((rate) {
        final isSelected = _payRate == rate;
        return Expanded(
          child: Padding(
            padding: const EdgeInsets.only(right: 8),
            child: GestureDetector(
              onTap: () => setState(() => _payRate = rate),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 12),
                decoration: BoxDecoration(
                  color: isSelected
                      ? const Color(0xFF4CAF50).withOpacity(0.2)
                      : const Color(0xFF2D2D44),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: isSelected
                        ? const Color(0xFF4CAF50)
                        : Colors.white12,
                  ),
                ),
                child: Text(
                  rate.displayName,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: isSelected ? const Color(0xFF4CAF50) : Colors.white70,
                    fontSize: 13,
                    fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                  ),
                ),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildPayAmountField() {
    return TextFormField(
      controller: _payAmountController,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      inputFormatters: [
        FilteringTextInputFormatter.allow(RegExp(r'^\d+\.?\d{0,2}')),
      ],
      style: const TextStyle(color: Colors.white),
      decoration: InputDecoration(
        prefixText: '\$ ',
        prefixStyle: const TextStyle(color: Colors.white),
        hintText: '0.00',
        hintStyle: const TextStyle(color: Colors.white38),
        filled: true,
        fillColor: const Color(0xFF2D2D44),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Colors.white12),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Colors.white12),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFF4CAF50)),
        ),
      ),
      validator: (value) {
        if (_payType == PayType.paid) {
          if (value == null || value.isEmpty) {
            return 'Please enter pay amount';
          }
          final amount = double.tryParse(value);
          if (amount == null || amount <= 0) {
            return 'Please enter valid amount';
          }
          if (_payRate == null) {
            return 'Please select hourly or flat rate';
          }
        }
        return null;
      },
    );
  }

  Widget _buildAddressField() {
    return TextFormField(
      controller: _addressController,
      style: const TextStyle(color: Colors.white),
      decoration: InputDecoration(
        hintText: '123 Main St, City, State ZIP',
        hintStyle: const TextStyle(color: Colors.white38),
        prefixIcon: const Icon(Icons.location_on, color: Colors.white54),
        filled: true,
        fillColor: const Color(0xFF2D2D44),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Colors.white12),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Colors.white12),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFF4CAF50)),
        ),
      ),
      validator: (value) {
        if (value == null || value.trim().isEmpty) {
          return 'Please enter address';
        }
        return null;
      },
    );
  }

  Widget _buildLocationButton() {
    return OutlinedButton.icon(
      onPressed: _isLoadingLocation ? null : _getCurrentLocation,
      icon: _isLoadingLocation
          ? const SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                valueColor: AlwaysStoppedAnimation<Color>(Colors.white54),
              ),
            )
          : const Icon(Icons.my_location),
      label: Text(_selectedLocation != null
          ? 'Location Set'
          : 'Use Current Location'),
      style: OutlinedButton.styleFrom(
        foregroundColor: _selectedLocation != null
            ? const Color(0xFF4CAF50)
            : Colors.white70,
        side: BorderSide(
          color: _selectedLocation != null
              ? const Color(0xFF4CAF50)
              : Colors.white24,
        ),
        padding: const EdgeInsets.symmetric(vertical: 12),
      ),
    );
  }

  Widget _buildTransportationOptions() {
    return Column(
      children: [
        CheckboxListTile(
          value: _transportationAvailable,
          onChanged: (value) {
            setState(() {
              _transportationAvailable = value ?? false;
              if (value == true) _transportationRequired = false;
            });
          },
          title: const Text(
            'Transportation Available',
            style: TextStyle(color: Colors.white),
          ),
          subtitle: const Text(
            'I can provide transportation',
            style: TextStyle(color: Colors.white54, fontSize: 12),
          ),
          activeColor: const Color(0xFF4CAF50),
          tileColor: const Color(0xFF2D2D44),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        const SizedBox(height: 12),
        CheckboxListTile(
          value: _transportationRequired,
          onChanged: (value) {
            setState(() {
              _transportationRequired = value ?? false;
              if (value == true) _transportationAvailable = false;
            });
          },
          title: const Text(
            'Transportation Required',
            style: TextStyle(color: Colors.white),
          ),
          subtitle: const Text(
            'Worker must have own transportation',
            style: TextStyle(color: Colors.white54, fontSize: 12),
          ),
          activeColor: Colors.orangeAccent,
          tileColor: const Color(0xFF2D2D44),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ],
    );
  }

  Widget _buildDateTimePickers() {
    return Row(
      children: [
        Expanded(
          child: GestureDetector(
            onTap: _pickDate,
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFF2D2D44),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.white12),
              ),
              child: Row(
                children: [
                  const Icon(Icons.calendar_today, color: Colors.white54, size: 20),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      '${_startDate.month}/${_startDate.day}/${_startDate.year}',
                      style: const TextStyle(color: Colors.white),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: GestureDetector(
            onTap: _pickTime,
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFF2D2D44),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.white12),
              ),
              child: Row(
                children: [
                  const Icon(Icons.access_time, color: Colors.white54, size: 20),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      _startTime.format(context),
                      style: const TextStyle(color: Colors.white),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDurationSelector() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: const Color(0xFF2D2D44),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white12),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<Duration?>(
          value: _estimatedDuration,
          isExpanded: true,
          hint: const Text(
            'Estimated Duration (Optional)',
            style: TextStyle(color: Colors.white54),
          ),
          dropdownColor: const Color(0xFF2D2D44),
          style: const TextStyle(color: Colors.white, fontSize: 14),
          icon: const Icon(Icons.arrow_drop_down, color: Colors.white54),
          items: [
            const DropdownMenuItem<Duration?>(
              value: null,
              child: Text('Not specified'),
            ),
            ...List.generate(8, (i) {
              final hours = i + 1;
              return DropdownMenuItem(
                value: Duration(hours: hours),
                child: Text('$hours hour${hours > 1 ? 's' : ''}'),
              );
            }),
          ],
          onChanged: (value) => setState(() => _estimatedDuration = value),
        ),
      ),
    );
  }

  Widget _buildSubmitButton() {
    return ElevatedButton(
      onPressed: _isSubmitting ? null : _submitForm,
      style: ElevatedButton.styleFrom(
        backgroundColor: const Color(0xFF4CAF50),
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(vertical: 16),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        disabledBackgroundColor: Colors.white24,
      ),
      child: _isSubmitting
          ? const SizedBox(
              height: 20,
              width: 20,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
              ),
            )
          : Text(
              widget.existingPost != null ? 'Update Post' : 'Create Post',
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
    );
  }

  Future<void> _getCurrentLocation() async {
    setState(() => _isLoadingLocation = true);

    try {
      final location = await _geoFilterService.getCurrentLocation();

      // Reverse-geocode to a readable address for the form
      final placemarks = await placemarkFromCoordinates(
        location.latitude,
        location.longitude,
      );

      final formattedAddress = _formatPlacemark(placemarks);

      setState(() {
        _selectedLocation = location;
        if (formattedAddress != null) {
          _addressController.text = formattedAddress;
        }
        _isLoadingLocation = false;
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              formattedAddress != null
                  ? 'Location set automatically'
                  : 'Location set (address unavailable)',
            ),
            backgroundColor: const Color(0xFF4CAF50),
          ),
        );
      }
    } catch (e) {
      setState(() => _isLoadingLocation = false);
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to get location: ${e.toString()}'),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    }
  }

  String? _formatPlacemark(List<Placemark> placemarks) {
    if (placemarks.isEmpty) return null;
    final p = placemarks.first;
    final parts = <String>[];
    void add(String? v) {
      if (v != null && v.trim().isNotEmpty) parts.add(v.trim());
    }

    add(p.name);
    add(p.subLocality);
    add(p.locality);
    add(p.administrativeArea);
    add(p.postalCode);
    return parts.isEmpty ? null : parts.join(', ');
  }

  Future<void> _pickDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _startDate,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      builder: (context, child) {
        return Theme(
          data: ThemeData.dark().copyWith(
            colorScheme: const ColorScheme.dark(
              primary: Color(0xFF4CAF50),
              surface: Color(0xFF2D2D44),
            ),
          ),
          child: child!,
        );
      },
    );

    if (date != null) {
      setState(() => _startDate = date);
    }
  }

  Future<void> _pickTime() async {
    final time = await showTimePicker(
      context: context,
      initialTime: _startTime,
      builder: (context, child) {
        return Theme(
          data: ThemeData.dark().copyWith(
            colorScheme: const ColorScheme.dark(
              primary: Color(0xFF4CAF50),
              surface: Color(0xFF2D2D44),
            ),
          ),
          child: child!,
        );
      },
    );

    if (time != null) {
      setState(() => _startTime = time);
    }
  }

  Future<void> _submitForm() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    if (_selectedLocation == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please set a location'),
          backgroundColor: Colors.orangeAccent,
        ),
      );
      return;
    }

    setState(() => _isSubmitting = true);

    try {
      final user = _currentUser;
      if (user == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Please sign in to create or edit posts.'),
            backgroundColor: Colors.redAccent,
          ),
        );
        return;
      }

      final userId = widget.existingPost?.userId ?? user.uid;
      final userName = widget.existingPost?.userName ?? _currentUserName;
      final userPhotoUrl =
          widget.existingPost?.userPhotoUrl ?? _currentUserPhoto;

      final startDateTime = DateTime(
        _startDate.year,
        _startDate.month,
        _startDate.day,
        _startTime.hour,
        _startTime.minute,
      );

      final post = WorkExchangePost(
        id: widget.existingPost?.id ?? '',
        userId: userId,
        userName: userName,
        userPhotoUrl: userPhotoUrl,
        postType: _postType,
        jobType: _jobType,
        category: _category,
        description: _descriptionController.text.trim(),
        payType: _payType,
        payAmount: _payType == PayType.paid
            ? double.tryParse(_payAmountController.text)
            : null,
        payRate: _payType == PayType.paid ? _payRate : null,
        location: GeoPoint(
          _selectedLocation!.latitude,
          _selectedLocation!.longitude,
        ),
        address: _addressController.text.trim(),
        transportationAvailable: _transportationAvailable,
        transportationRequired: _transportationRequired,
        startDate: startDateTime,
        estimatedDuration: _estimatedDuration,
        createdAt: widget.existingPost?.createdAt ?? DateTime.now(),
        updatedAt: DateTime.now(),
        isActive: widget.existingPost?.isActive ?? true,
        viewCount: widget.existingPost?.viewCount ?? 0,
        interestedUserIds:
            widget.existingPost?.interestedUserIds ?? const <String>[],
      );

      final provider = context.read<WorkExchangeProvider>();
      
      String? result;
      if (widget.existingPost != null) {
        final success = await provider.updatePost(post);
        if (success) result = 'success';
      } else {
        result = await provider.createPost(post);
      }

      if (result != null && mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              widget.existingPost != null
                  ? 'Post updated successfully'
                  : 'Post created successfully',
            ),
            backgroundColor: const Color(0xFF4CAF50),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: ${e.toString()}'),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }
}
