import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:animate_do/animate_do.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:image_picker/image_picker.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:smartfujairah/core/config/app_config.dart';
import 'package:smartfujairah/core/constants/colors.dart';

import 'package:smartfujairah/models/user_model.dart';
import 'package:smartfujairah/models/waste_type.dart';
import 'package:smartfujairah/network/apis_services.dart';

import 'package:smartfujairah/core/utils/dialogs.dart';
import 'package:smartfujairah/core/utils/get_device_id.dart';
import 'package:smartfujairah/providers/language_provider.dart';
import 'package:smartfujairah/widgets/thinkgreen/thinkgreen_screen_style.dart';
import 'package:smartfujairah/widgets/executive_header.dart';

class ReportIncident_Thinkgreen extends ConsumerStatefulWidget {
  final VoidCallback? onBack;
  final String username;
  final String userType;
  final String userMobile;
  final String userId;

  const ReportIncident_Thinkgreen({
    super.key,
    this.onBack,
    required this.username,
    required this.userType,
    required this.userMobile,
    required this.userId,
  });

  @override
  ConsumerState<ReportIncident_Thinkgreen> createState() =>
      ReportIncident_Thinkgreen_State();
}

class ReportIncident_Thinkgreen_State
    extends ConsumerState<ReportIncident_Thinkgreen>
    with TickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _commentController = TextEditingController();
  final ImagePicker _imagePicker = ImagePicker();

  // Animation controllers
  late AnimationController _rotateController;

  // State variables
  bool _isSubmitting = false;
  bool _isLoadingLocation = false;
  bool _isUploadingImage = false;
  bool _showMap = false;
  Position? _currentPosition;
  LatLng? _selectedLocation;
  GoogleMapController? _mapController;
  File? _selectedImage;
  String? _uploadedImagePath;
  String? _selectedWasteType;
  List<WasteTypeModel> _wasteTypes = [];
  bool _isLoadingWasteTypes = false;
  User? user;

  @override
  void initState() {
    super.initState();
    _rotateController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat();

    _getCurrentLocation();
    _loadWasteTypes();
  }

  @override
  void dispose() {
    _commentController.dispose();
    _mapController?.dispose();
    _rotateController.dispose();
    super.dispose();
  }

  Future<void> _loadWasteTypes() async {
    setState(() => _isLoadingWasteTypes = true);

    try {
      final response = await Apis.getWasteTypesApi();
      debugPrint("✅ Waste types response: $response");

      if (response != null && response['IsSucsess'] == true) {
        final List<dynamic> data = response['TypeList'] ?? [];

        final wasteTypes = data.map((e) => WasteTypeModel.fromJson(e)).toList();

        setState(() {
          _wasteTypes = wasteTypes;
          _isLoadingWasteTypes = false;
        });

        debugPrint("✅ Waste types loaded: ${_wasteTypes.length}");
      } else {
        setState(() => _isLoadingWasteTypes = false);
        _showErrorSnackbar("Failed to load waste types");
      }
    } catch (e) {
      setState(() => _isLoadingWasteTypes = false);
      debugPrint("❌ Error loading waste types: $e");
      _showErrorSnackbar("Error loading waste types");
    }
  }

  Future<void> _handleImagePick(ImageSource source) async {
    try {
      final permission = source == ImageSource.camera
          ? await Permission.camera.request()
          : await Permission.photos.request();

      if (!permission.isGranted && !permission.isLimited) {
        _showErrorSnackbar(
          source == ImageSource.camera
              ? 'Camera permission denied'
              : 'Gallery permission denied',
        );
        return;
      }

      final XFile? image = await _imagePicker.pickImage(
        source: source,
        imageQuality: 80,
        maxWidth: 1920,
        maxHeight: 1080,
      );

      if (image == null) return;

      final imageFile = File(image.path);

      if (!mounted) return;
      setState(() => _isUploadingImage = true);

      final uploadedPath = await Apis.uploadImageToServer(imageFile);

      if (!mounted) return;
      setState(() => _isUploadingImage = false);

      if (uploadedPath != null) {
        setState(() {
          _selectedImage = imageFile; // preview
          _uploadedImagePath = uploadedPath; // server path
        });

        debugPrint("✅ Uploaded Path: $uploadedPath");
      } else {
        _showErrorSnackbar("Image upload failed");
      }
    } catch (e) {
      debugPrint("❌ Image pick error: $e");
      _showErrorSnackbar("Failed to process image");
    }
  }

  Future<bool> _showConfirmDialog({required String message}) async {
    final language = ref.read(languageProvider);
    final isArabic = language.isRTL;
    return await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Smart Fujairah'),
            content: Text(message),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: Text(
                  ref.read(languageProvider.notifier).t('common.cancel'),
                ),
              ),
              ElevatedButton(
                onPressed: () => Navigator.pop(context, true),
                style: ElevatedButton.styleFrom(backgroundColor: headerPrimary),
                child: Text(
                  ref.read(languageProvider.notifier).t('common.confirm'),
                ),
              ),
            ],
          ),
        ) ??
        false;
  }

  // ==================== LOCATION METHODS ====================

  Future<void> _getCurrentLocation() async {
    setState(() {
      _isLoadingLocation = true;
    });

    try {
      // 1️⃣ Check if location services are enabled
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        _showErrorSnackbar('Please enable location services');
        return;
      }

      // 2️⃣ Check current permission
      LocationPermission permission = await Geolocator.checkPermission();
      debugPrint("📍 Permission before: $permission");

      // 3️⃣ Request if denied
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        debugPrint("📍 Permission after request: $permission");
      }

      // 4️⃣ Handle denied cases
      if (permission == LocationPermission.denied) {
        _showErrorSnackbar('Location permission denied');
        return;
      }

      if (permission == LocationPermission.deniedForever) {
        _showErrorSnackbar('Enable location permission from settings');
        await Geolocator.openAppSettings(); // 🔥 key fix
        return;
      }

      // 5️⃣ Get location
      Position position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      );

      setState(() {
        _currentPosition = position;
        _selectedLocation = LatLng(position.latitude, position.longitude);
      });

      debugPrint(
        "📍 Current Location: ${position.latitude}, ${position.longitude}",
      );
    } catch (e) {
      debugPrint("❌ Error getting location: $e");
      _showErrorSnackbar('Failed to get location');
    } finally {
      setState(() {
        _isLoadingLocation = false;
      });
    }
  }

  void _onMapCreated(GoogleMapController controller) {
    _mapController = controller;
    if (_selectedLocation != null) {
      _mapController?.animateCamera(
        CameraUpdate.newLatLngZoom(_selectedLocation!, 15),
      );
    }
  }

  void _onMapTapped(LatLng location) {
    setState(() {
      _selectedLocation = location;
    });
    debugPrint(
      "📍 Selected Location: ${location.latitude}, ${location.longitude}",
    );
  }

  // ==================== IMAGE PICKER METHODS ====================

  Future<void> _pickImageFromCamera() async {
    await _handleImagePick(ImageSource.camera);
  }

  Future<void> _pickImageFromGallery() async {
    await _handleImagePick(ImageSource.gallery);
  }

  void _showImagePickerOptions(bool isArabic) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => SlideInUp(
        duration: const Duration(milliseconds: 300),
        child: Container(
          decoration: BoxDecoration(
            color: ThinkGreenScreenColors.cardSurface(context),
            borderRadius: BorderRadius.vertical(top: Radius.circular(25)),
          ),
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Handle bar
              Container(
                width: 45,
                height: 4,
                decoration: BoxDecoration(
                  color: ThinkGreenScreenColors.border(context),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 20),

              // Title with icon
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [headerDark, headerPrimary, headerSecondary],
                      ),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.add_photo_alternate,
                      color: Colors.white,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    ref
                        .read(languageProvider.notifier)
                        .t('incident.chooseSource'),
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                      color: ThinkGreenScreenColors.primaryText(context),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // Camera option
              _buildImageSourceOption(
                icon: Icons.camera_alt,
                title: ref.read(languageProvider.notifier).t('common.camera'),
                subtitle: ref
                    .read(languageProvider.notifier)
                    .t('incident.takePicture'),
                gradient: const LinearGradient(
                  colors: [Color(0xFF3B82F6), Color(0xFF2563EB)],
                ),
                onTap: () {
                  Navigator.pop(context);
                  _pickImageFromCamera();
                },
              ),
              const SizedBox(height: 10),

              // Gallery option
              _buildImageSourceOption(
                icon: Icons.photo_library,
                title: ref.read(languageProvider.notifier).t('common.gallery'),
                subtitle: ref
                    .read(languageProvider.notifier)
                    .t('incident.chooseGallery'),
                gradient: const LinearGradient(
                  colors: [Color(0xFF10B981), Color(0xFF059669)],
                ),
                onTap: () {
                  Navigator.pop(context);
                  _pickImageFromGallery();
                },
              ),
              const SizedBox(height: 10),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildImageSourceOption({
    required IconData icon,
    required String title,
    required String subtitle,
    required Gradient gradient,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          gradient: gradient,
          borderRadius: BorderRadius.circular(14),
          boxShadow: [
            BoxShadow(
              color: gradient.colors.first.withValues(alpha: 0.3),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: Colors.white, size: 24),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.white.withValues(alpha: 0.9),
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.arrow_forward_ios, color: Colors.white, size: 16),
          ],
        ),
      ),
    );
  }

  void _removeImage() {
    setState(() {
      _selectedImage = null;
    });
  }

  // ==================== SUBMIT METHOD ====================
  Future<void> _submitReport() async {
    final languageNotifier = ref.read(languageProvider);
    final isArabic = languageNotifier.isRTL;

    if (!_formKey.currentState!.validate()) return;

    // Validate location
    if (_selectedLocation == null) {
      _showErrorSnackbar(
        ref.read(languageProvider.notifier).t('incident.selectLocation'),
      );
      return;
    }

    // Validate waste type
    if (_selectedWasteType == null || _selectedWasteType!.isEmpty) {
      _showErrorSnackbar(
        ref.read(languageProvider.notifier).t('incident.selectWasteType'),
      );
      return;
    }

    // Validate image
    if (_uploadedImagePath == null) {
      _showErrorSnackbar(
        ref.read(languageProvider.notifier).t('incident.attachImage'),
      );
      return;
    }

    setState(() => _isSubmitting = true);

    try {
      final comment = _commentController.text.trim();

      debugPrint("Waste report submission started");

      final userName = isArabic ? user!.fullNameAr : user!.fullNameEn;
      final customerID = widget.userId;
      final customerMobile = user!.mobile;
      final deviceId = await getAppDeviceId();

      // --- CONFIRMATION ---
      final confirmed = await _showConfirmDialog(
        message: ref
            .read(languageProvider.notifier)
            .t('incident.confirmSubmit'),
      );
      if (!confirmed) {
        debugPrint("⚠️ Submission cancelled by user");
        setState(() => _isSubmitting = false);
        return;
      }

      // --- API CALL ---
      debugPrint("📡 Sending collection request...");
      final result = await Apis.submitCollectionRequest(
        deviceId: deviceId,
        locationX: _selectedLocation!.latitude.toString(),
        locationY: _selectedLocation!.longitude.toString(),
        quantity: comment,
        picturePath: _uploadedImagePath!,
        customerId: customerID,
        customerName: userName,
        customerMobile: customerMobile,
        customerType: widget.userType,
        wasteType: _selectedWasteType.toString(),
        requestId: REPORT_INCIDENT_REQTYPE,
      );

      debugPrint("📥 Report Incident Request Result: $result");
      setState(() => _isSubmitting = false);

      if (result == null) {
        debugPrint("❌ No response from server");
        await DialogUtils.showErrorDialog(
          message: ref
              .read(languageProvider.notifier)
              .t('incident.noServerResponse'),
          context: context,
          title: 'smartFUJAIRAH',
        );
        return;
      }

      final isSuccess = result['IsSucsess'] ?? false;
      final requestNumber = result['Result'];
      final errorMessage = result['ErrorMessage'];

      // --- SUCCESS / ERROR HANDLING ---
      if (isSuccess) {
        debugPrint(
          "✅ Report submitted successfully. Request ID: $requestNumber",
        );
        await DialogUtils.showSuccess(
          context,

          ref
              .read(languageProvider.notifier)
              .t('incident.submitSuccess')
              .replaceAll('{id}', requestNumber),
        );

        // Navigate back AFTER user closes the success dialog
        if (mounted) Navigator.pop(context);
      } else {
        debugPrint("❌ Report submission failed: $errorMessage");
        await DialogUtils.showErrorDialog(
          message:
              errorMessage ??
              ref.read(languageProvider.notifier).t('incident.submitFailed'),
          context: context,
          title: 'smartFUJAIRAH',
        );
      }
    } catch (e, stack) {
      debugPrint("❌ Exception during report submission: $e");
      debugPrint("📜 Stack trace:\n$stack");
      setState(() => _isSubmitting = false);
      _showErrorSnackbar('Failed to submit report: $e');
    }
  }
  // ==================== UI HELPER METHODS ====================

  void _showErrorSnackbar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.error_outline, color: Colors.white, size: 20),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                message,
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                ),
              ),
            ),
          ],
        ),
        backgroundColor: const Color(0xFFEF4444),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        margin: const EdgeInsets.all(14),
      ),
    );
  }

  // ==================== BUILD METHODS ====================

  @override
  Widget build(BuildContext context) {
    final languageState = ref.watch(languageProvider);

    final languageNotifier = ref.read(languageProvider.notifier);
    final isArabic = languageState.isRTL;

    return Directionality(
      textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        body: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [headerDark, headerPrimary, headerSecondary],
            ),
          ),
          child: SafeArea(
            child: Column(
              children: [
                _buildModernHeader(languageNotifier, isArabic),
                Expanded(
                  child: Container(
                    decoration: BoxDecoration(
                      color: ThinkGreenScreenColors.pageSurface(context),
                      borderRadius: BorderRadius.only(
                        topLeft: Radius.circular(18), // smaller radius
                        topRight: Radius.circular(18),
                      ),
                    ),
                    child: SingleChildScrollView(
                      physics: const BouncingScrollPhysics(),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 8,
                      ), // smaller padding
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildLocationSection(isArabic),
                          const SizedBox(height: 8), // smaller spacing
                          if (_showMap) _buildMapSection(isArabic),
                          _buildFormSection(isArabic),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildModernHeader(LanguageNotifier languageNotifier, bool isArabic) {
    return ExecutiveHeader(
      title: languageNotifier.t('common.newreport'),
      subtitle: languageNotifier.t('incident.reportDetails'),
      category: languageNotifier.t('thinkgreen.title'),
      icon: Icons.report_problem_rounded,
      isArabic: isArabic,
      useSafeArea: false,
      bottomWaveColor: Theme.of(context).colorScheme.surface,
      onBack: widget.onBack ?? () => Navigator.pop(context),
    );
  }

  Widget _buildLocationSection(bool isArabic) {
    return FadeInUp(
      duration: const Duration(milliseconds: 600),
      delay: const Duration(milliseconds: 100),
      child: Container(
        margin: const EdgeInsets.fromLTRB(14, 14, 14, 0),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [headerDark, headerPrimary, headerSecondary],
          ),
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: headerPrimary.withValues(alpha: 0.35),
              blurRadius: 20,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Stack(
          children: [
            // Decorative pattern
            Positioned(
              right: -15,
              top: -15,
              child: Container(
                width: 85,
                height: 85,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withValues(alpha: 0.05),
                ),
              ),
            ),

            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              Colors.white.withValues(alpha: 0.2),
                              Colors.white.withValues(alpha: 0.1),
                            ],
                          ),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.3),
                            width: 1.5,
                          ),
                        ),
                        child: const Icon(
                          Icons.my_location,
                          color: Colors.white,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          ref
                              .read(languageProvider.notifier)
                              .t('incident.currentLocation'),
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w900,
                            color: Colors.white,
                          ),
                        ),
                      ),
                      // Map Toggle Button
                      Material(
                        color: Colors.transparent,
                        child: InkWell(
                          onTap: () {
                            setState(() {
                              _showMap = !_showMap;
                            });
                          },
                          borderRadius: BorderRadius.circular(10),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 300),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              gradient: _showMap
                                  ? const LinearGradient(
                                      colors: [
                                        Color(0xFF10B981),
                                        Color(0xFF059669),
                                      ],
                                    )
                                  : null,
                              color: _showMap
                                  ? null
                                  : Colors.white.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: _showMap
                                    ? const Color(0xFF10B981)
                                    : Colors.white.withValues(alpha: 0.3),
                                width: 1.5,
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  _showMap ? Icons.map : Icons.map_outlined,
                                  color: Colors.white,
                                  size: 16,
                                ),
                                const SizedBox(width: 5),
                                Text(
                                  ref
                                      .read(languageProvider.notifier)
                                      .t('common.map'),
                                  style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.white,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Location Coordinates
                  if (_isLoadingLocation)
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.2),
                          width: 1,
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.5,
                              valueColor: const AlwaysStoppedAnimation<Color>(
                                Colors.white,
                              ),
                            ),
                          ),
                          const SizedBox(width: 14),
                          Text(
                            ref
                                .read(languageProvider.notifier)
                                .t('incident.gettingLocation'),
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    )
                  else if (_selectedLocation != null)
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            Colors.white.withValues(alpha: 0.15),
                            Colors.white.withValues(alpha: 0.1),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.3),
                          width: 1.5,
                        ),
                      ),
                      child: Column(
                        children: [
                          // Latitude
                          _buildLocationRow(
                            icon: Icons.explore,
                            label: ref
                                .read(languageProvider.notifier)
                                .t('map.latitude'),
                            value: _selectedLocation!.latitude.toStringAsFixed(
                              6,
                            ),
                          ),
                          const SizedBox(height: 12),
                          // Divider
                          Container(
                            height: 1,
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [
                                  Colors.white.withValues(alpha: 0),
                                  Colors.white.withValues(alpha: 0.3),
                                  Colors.white.withValues(alpha: 0),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          // Longitude
                          _buildLocationRow(
                            icon: Icons.place,
                            label: ref
                                .read(languageProvider.notifier)
                                .t('map.longitude'),
                            value: _selectedLocation!.longitude.toStringAsFixed(
                              6,
                            ),
                          ),
                        ],
                      ),
                    )
                  else
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: headerPrimary.withValues(alpha: 0.5),
                          width: 1.5,
                        ),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.error_outline,
                            color: Color(0xFFEF4444),
                            size: 20,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              ref
                                  .read(languageProvider.notifier)
                                  .t('incident.locationUnavailable'),
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                  const SizedBox(height: 14),

                  // Refresh Location Button
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: _isLoadingLocation
                          ? null
                          : _getCurrentLocation,
                      icon: AnimatedBuilder(
                        animation: _rotateController,
                        builder: (context, child) {
                          return Transform.rotate(
                            angle: _isLoadingLocation
                                ? _rotateController.value * 6.28
                                : 0,
                            child: const Icon(Icons.refresh, size: 18),
                          );
                        },
                      ),
                      label: Text(
                        ref
                            .read(languageProvider.notifier)
                            .t('incident.refreshLocation'),
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: ThinkGreenScreenColors.cardSurface(
                          context,
                        ),
                        foregroundColor: ThinkGreenScreenColors.primaryText(
                          context,
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                        elevation: 0,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLocationRow({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(7),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.2),
            borderRadius: BorderRadius.circular(7),
          ),
          child: Icon(icon, color: Colors.white, size: 16),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: Colors.white.withValues(alpha: 0.8),
                ),
              ),
              const SizedBox(height: 3),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w900,
                  color: Colors.white,
                  letterSpacing: 0.4,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildMapSection(bool isArabic) {
    if (_selectedLocation == null) {
      return const SizedBox.shrink();
    }

    return FadeInUp(
      duration: const Duration(milliseconds: 600),
      child: Container(
        height: 280,
        margin: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.15),
              blurRadius: 20,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Stack(
          children: [
            // Map
            ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: GoogleMap(
                initialCameraPosition: CameraPosition(
                  target: _selectedLocation!,
                  zoom: 15,
                ),
                onMapCreated: _onMapCreated,
                onTap: _onMapTapped,
                markers: {
                  Marker(
                    markerId: const MarkerId('selected_location'),
                    position: _selectedLocation!,
                    icon: BitmapDescriptor.defaultMarkerWithHue(
                      BitmapDescriptor.hueRed,
                    ),
                    infoWindow: InfoWindow(
                      title: ref
                          .read(languageProvider.notifier)
                          .t('incident.selectedLocation'),
                      snippet:
                          '${_selectedLocation!.latitude.toStringAsFixed(4)}, ${_selectedLocation!.longitude.toStringAsFixed(4)}',
                    ),
                  ),
                },
                myLocationEnabled: true,
                myLocationButtonEnabled: false,
                zoomControlsEnabled: false,
                mapType: MapType.normal,
              ),
            ),

            // Custom zoom controls
            Positioned(
              right: 14,
              bottom: 14,
              child: Column(
                children: [
                  _buildMapButton(
                    icon: Icons.add,
                    onPressed: () {
                      _mapController?.animateCamera(CameraUpdate.zoomIn());
                    },
                  ),
                  const SizedBox(height: 6),
                  _buildMapButton(
                    icon: Icons.remove,
                    onPressed: () {
                      _mapController?.animateCamera(CameraUpdate.zoomOut());
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMapButton({
    required IconData icon,
    required VoidCallback onPressed,
  }) {
    return Material(
      color: ThinkGreenScreenColors.cardSurface(context),
      borderRadius: BorderRadius.circular(10),
      elevation: 3,
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: const EdgeInsets.all(10),
          child: Icon(icon, color: headerPrimary, size: 20),
        ),
      ),
    );
  }

  Widget _buildFormSection(bool isArabic) {
    return FadeInUp(
      duration: const Duration(milliseconds: 600),
      delay: const Duration(milliseconds: 200),
      child: Container(
        margin: const EdgeInsets.all(10), // smaller margin
        padding: const EdgeInsets.all(12), // smaller padding
        decoration: BoxDecoration(
          color: ThinkGreenScreenColors.cardSurface(context),
          borderRadius: BorderRadius.circular(15), // smaller radius
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.06),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Section header
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(6), // smaller padding
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [headerDark, headerPrimary, headerSecondary],
                      ),
                      borderRadius: BorderRadius.circular(8), // smaller radius
                    ),
                    child: const Icon(
                      Icons.description,
                      color: Colors.white,
                      size: 16, // smaller icon
                    ),
                  ),
                  const SizedBox(width: 8), // smaller spacing
                  Text(
                    ref
                        .read(languageProvider.notifier)
                        .t('incident.reportDetails'),
                    style: TextStyle(
                      fontSize: 16, // smaller font
                      fontWeight: FontWeight.w800,
                      color: ThinkGreenScreenColors.primaryText(context),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12), // reduced spacing
              // Waste Type Dropdown
              _buildWasteTypeDropdown(isArabic),
              const SizedBox(height: 12), // reduced spacing
              // Comment Field
              _buildCommentField(isArabic),
              const SizedBox(height: 12), // reduced spacing
              // Image Attachment
              _buildImageAttachment(isArabic),
              const SizedBox(height: 16), // reduced spacing
              // Submit Button
              _buildSubmitButton(isArabic),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildWasteTypeDropdown(bool isArabic) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.all(7),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [headerDark, headerPrimary, headerSecondary],
                ),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(Icons.category, color: Colors.white, size: 18),
            ),
            const SizedBox(width: 8),
            Text(
              ref.read(languageProvider.notifier).t('incident.wasteType'),
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: ThinkGreenScreenColors.primaryText(context),
              ),
            ),
            const SizedBox(width: 3),
            const Text(' *', style: TextStyle(color: Colors.red, fontSize: 15)),
          ],
        ),
        const SizedBox(height: 12),
        Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.05),
                blurRadius: 10,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: DropdownButtonFormField<String>(
            initialValue: _selectedWasteType, // no preset logic
            decoration: InputDecoration(
              hintText: ref
                  .read(languageProvider.notifier)
                  .t('incident.selectWasteHint'),
              hintStyle: const TextStyle(
                fontSize: 14,
                color: Color(0xFF9CA3AF),
              ),
              filled: true,
              fillColor: ThinkGreenScreenColors.inputSurface(context),
              prefixIcon: const Icon(
                Icons.delete_outline,
                color: headerPrimary,
                size: 20,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(
                  color: ThinkGreenScreenColors.border(context),
                  width: 1.5,
                ),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(
                  color: ThinkGreenScreenColors.border(context),
                  width: 1.5,
                ),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: kBrand, width: 2),
              ),
              errorBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: Colors.red, width: 1.5),
              ),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 14,
              ),
            ),
            items: _wasteTypes.map((type) {
              return DropdownMenuItem<String>(
                value: type.id.toString(),
                child: Text(
                  isArabic ? type.nameAr : type.nameEn,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              );
            }).toList(),
            onChanged: (value) {
              setState(() {
                _selectedWasteType = value;
              });
              debugPrint("📦 Selected Waste Type: $value");
            },
            validator: (value) {
              if (value == null || value.isEmpty) {
                return ref
                    .read(languageProvider.notifier)
                    .t('incident.selectWasteType');
              }
              return null;
            },
          ),
        ),
      ],
    );
  }

  Widget _buildCommentField(bool isArabic) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.all(7),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [headerDark, headerPrimary, headerSecondary],
                ),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(
                Icons.comment_outlined,
                color: Colors.white,
                size: 18,
              ),
            ),
            const SizedBox(width: 8),
            Text(
              ref.read(languageProvider.notifier).t('incident.comment'),
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: ThinkGreenScreenColors.primaryText(context),
              ),
            ),
            const SizedBox(width: 3),
            const Text(' *', style: TextStyle(color: Colors.red, fontSize: 15)),
          ],
        ),
        const SizedBox(height: 12),
        Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.05),
                blurRadius: 10,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: TextFormField(
            controller: _commentController,
            maxLines: 4,
            textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
            decoration: InputDecoration(
              hintText: ref
                  .read(languageProvider.notifier)
                  .t('incident.commentHint'),
              hintStyle: const TextStyle(
                fontSize: 14,
                color: Color(0xFF9CA3AF),
              ),
              filled: true,
              fillColor: ThinkGreenScreenColors.inputSurface(context),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(
                  color: ThinkGreenScreenColors.border(context),
                  width: 1.5,
                ),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(
                  color: ThinkGreenScreenColors.border(context),
                  width: 1.5,
                ),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: kBrand, width: 2),
              ),
              errorBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: Colors.red, width: 1.5),
              ),
              contentPadding: const EdgeInsets.all(14),
            ),
            validator: (value) {
              if (value == null || value.trim().isEmpty) {
                return ref
                    .read(languageProvider.notifier)
                    .t('incident.addComment');
              }
              if (value.trim().length < 10) {
                return ref
                    .read(languageProvider.notifier)
                    .t('incident.commentMinLength');
              }
              return null;
            },
          ),
        ),
      ],
    );
  }

  Widget _buildImageAttachment(bool isArabic) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.all(7),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [headerDark, headerPrimary, headerSecondary],
                ),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(
                Icons.image_outlined,
                color: Colors.white,
                size: 18,
              ),
            ),
            const SizedBox(width: 8),
            Text(
              ref.read(languageProvider.notifier).t('incident.wasteImage'),
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: ThinkGreenScreenColors.primaryText(context),
              ),
            ),
            const Spacer(),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: const Color(0xFF10B981).withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(5),
              ),
              child: Text(
                ref.read(languageProvider.notifier).t('common.optional'),
                style: const TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF10B981),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),

        if (_selectedImage == null)
          // Image Picker Button
          InkWell(
            onTap: () => _showImagePickerOptions(isArabic),
            borderRadius: BorderRadius.circular(14),
            child: Container(
              height: 160,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    ThinkGreenScreenColors.inputSurface(context),
                    ThinkGreenScreenColors.cardSurface(context),
                  ],
                ),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: ThinkGreenScreenColors.border(context),
                  width: 1.5,
                  style: BorderStyle.solid,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.05),
                    blurRadius: 10,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          headerPrimary.withValues(alpha: 0.1),
                          headerDark.withValues(alpha: 0.05),
                        ],
                      ),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: headerPrimary.withValues(alpha: 0.2),
                        width: 1.5,
                      ),
                    ),
                    child: const Icon(
                      Icons.add_photo_alternate,
                      color: headerPrimary,
                      size: 40,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    ref
                        .read(languageProvider.notifier)
                        .t('incident.tapToAddImage'),
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: ThinkGreenScreenColors.primaryText(context),
                    ),
                  ),
                  const SizedBox(height: 5),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.camera_alt,
                        size: 14,
                        color: ThinkGreenScreenColors.secondaryText(context),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        ref
                            .read(languageProvider.notifier)
                            .t('incident.cameraOrGallery'),
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: ThinkGreenScreenColors.secondaryText(context),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          )
        else
          // Image Preview
          Stack(
            children: [
              Container(
                height: 200,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.15),
                      blurRadius: 16,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      Image.file(_selectedImage!, fit: BoxFit.cover),
                      // Dark overlay
                      Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Colors.black.withValues(alpha: 0),
                              Colors.black.withValues(alpha: 0.3),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // Remove button
              Positioned(
                top: 10,
                right: 10,
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: _removeImage,
                    borderRadius: BorderRadius.circular(20),
                    child: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [headerDark, headerPrimary, headerSecondary],
                        ),
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: headerDark.withValues(alpha: 0.4),
                            blurRadius: 10,
                            offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                      child: const Icon(
                        Icons.close,
                        color: Colors.white,
                        size: 18,
                      ),
                    ),
                  ),
                ),
              ),

              // Image info badge
              Positioned(
                bottom: 10,
                left: 10,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.6),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.2),
                      width: 1,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.check_circle,
                        color: Color(0xFF10B981),
                        size: 14,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        ref
                            .read(languageProvider.notifier)
                            .t('incident.imageAdded'),
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
      ],
    );
  }

  Widget _buildSubmitButton(bool isArabic) {
    return SizedBox(
      width: double.infinity,
      height: 50,
      child: ElevatedButton(
        onPressed: _isSubmitting ? null : _submitReport,
        style: ElevatedButton.styleFrom(
          backgroundColor: headerPrimary,
          disabledBackgroundColor: headerDark.withValues(alpha: 0.5),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          elevation: 0,
        ),
        child: _isSubmitting
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                ),
              )
            : Container(
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [headerDark, headerPrimary, headerSecondary],
                  ),
                  borderRadius: BorderRadius.circular(12),
                ),
                alignment: Alignment.center,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.send_rounded,
                      color: Colors.white,
                      size: 20,
                    ),
                    const SizedBox(width: 10),
                    Text(
                      ref
                          .read(languageProvider.notifier)
                          .t('incident.submitReport'),
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                        letterSpacing: 0.4,
                      ),
                    ),
                  ],
                ),
              ),
      ),
    );
  }
}
