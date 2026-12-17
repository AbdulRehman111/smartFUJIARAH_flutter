import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:smartfujairah/core/config/app_config.dart';
import 'package:smartfujairah/core/constants/colors.dart';
import 'package:smartfujairah/models/waste_type.dart';
import 'package:smartfujairah/network/apis_services.dart';
import 'package:smartfujairah/core/utils/dialogs.dart';
import 'package:smartfujairah/core/utils/get_device_id.dart';
import 'package:smartfujairah/providers/language_provider.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:smartfujairah/widgets/executive_header.dart';

class DonateFoodScreen extends ConsumerStatefulWidget {
  final VoidCallback? onBack;
  final String username;
  final String userMobile;
  final String userId;
  final String userType;

  const DonateFoodScreen({
    super.key,
    this.onBack,
    required this.username,
    required this.userMobile,
    required this.userId,
    required this.userType,
  });

  @override
  ConsumerState<DonateFoodScreen> createState() => _DonateFoodScreenState();
}

class _DonateFoodScreenState extends ConsumerState<DonateFoodScreen> {
  final _formKey = GlobalKey<FormState>();
  final _contactController = TextEditingController();
  final _commentsController = TextEditingController();
  final ImagePicker _imagePicker = ImagePicker();

  bool get isDark => Theme.of(context).brightness == Brightness.dark;

  String _t(String key) => ref.read(languageProvider.notifier).t(key);

  bool _isUploadingImage = false;
  bool _isSubmitting = false;
  bool _collectNow = false;
  File? _selectedImage;
  String? _uploadedImagePath;
  String? _selectedFoodType;
  String? _selectedQuantity;
  DateTime? _selectedDate;
  TimeOfDay? _selectedTime;
  bool _isLoadingFoodTypes = false;
  String? _errorMessage;

  List<WasteTypeModel> _foodTypes = [];

  bool _hasInternet = true;
  late StreamSubscription<List<ConnectivityResult>> _connectivitySubscription;
  final Connectivity _connectivity = Connectivity();

  bool _isLoadingLocation = false;
  bool _useMapLocation = false;
  Position? _currentPosition;
  LatLng? _selectedLocation;
  GoogleMapController? _mapController;
  Set<Marker> _markers = {};
  String _locationAddress = '';

  final List<Map<String, dynamic>> _quantities = [
    {'id': '1', 'key': 'donate.qty1', 'icon': Icons.person_rounded},
    {'id': '2', 'key': 'donate.qty2', 'icon': Icons.people_rounded},
    {'id': '3', 'key': 'donate.qty3', 'icon': Icons.groups_rounded},
  ];

  @override
  void initState() {
    super.initState();
    _contactController.text = widget.userMobile;
    _initializeConnectivity();
    _getCurrentLocation();
    _loadFoodTypes();
  }

  @override
  void dispose() {
    _connectivitySubscription.cancel();
    _contactController.dispose();
    _commentsController.dispose();
    _mapController?.dispose();
    super.dispose();
  }

  Future<void> _getCurrentLocation() async {
    setState(() => _isLoadingLocation = true);
    try {
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          if (mounted) {
            setState(() => _isLoadingLocation = false);
            _showSnack(_t('donate.locationDenied'), error: true);
          }
          return;
        }
      }
      if (permission == LocationPermission.deniedForever) {
        if (mounted) {
          setState(() => _isLoadingLocation = false);
          _showSnack(_t('donate.locationDeniedForever'), error: true);
        }
        return;
      }

      Position position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      );

      if (mounted) {
        setState(() {
          _currentPosition = position;
          _selectedLocation = LatLng(position.latitude, position.longitude);
          _isLoadingLocation = false;
          _locationAddress =
              '${position.latitude.toStringAsFixed(6)}, ${position.longitude.toStringAsFixed(6)}';
        });
      }
    } catch (e) {
      debugPrint('Error getting location: $e');
      if (mounted) {
        setState(() => _isLoadingLocation = false);
        _showSnack(
          ref.read(languageProvider.notifier).t('donate.locationFailed'),
          error: true,
        );
      }
    }
  }

  void _onMapTap(LatLng location) {
    setState(() {
      _selectedLocation = location;
      _locationAddress =
          '${location.latitude.toStringAsFixed(6)}, ${location.longitude.toStringAsFixed(6)}';
      _markers = {
        Marker(
          markerId: const MarkerId('selected_location'),
          position: location,
          icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueRed),
          infoWindow: InfoWindow(
            title: ref
                .read(languageProvider.notifier)
                .t('donate.donationLocation'),
            snippet: _locationAddress,
          ),
        ),
      };
    });
  }

  void _showSnack(String msg, {bool error = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(
              error
                  ? Icons.error_outline_rounded
                  : Icons.check_circle_outline_rounded,
              color: Colors.white,
              size: 17,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                msg,
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                ),
              ),
            ),
          ],
        ),
        backgroundColor: error
            ? const Color(0xFFDC2626)
            : const Color(0xFF16A34A),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(16),
        duration: const Duration(seconds: 3),
      ),
    );
  }

  Future<void> _loadFoodTypes() async {
    if (!_hasInternet) {
      setState(() {
        _isLoadingFoodTypes = false;
        _errorMessage = ref
            .read(languageProvider.notifier)
            .t('donate.noInternet');
      });
      return;
    }

    setState(() {
      _isLoadingFoodTypes = true;
      _errorMessage = null;
    });

    try {
      final response = await Apis.getFoodTypesApi();
      if (response != null && response['IsSucsess'] == true) {
        final List<dynamic> data = response['TypeList'] ?? [];
        final foodTypes = data.map((e) => WasteTypeModel.fromJson(e)).toList();
        if (mounted) {
          setState(() {
            _foodTypes = foodTypes;
            _isLoadingFoodTypes = false;
          });
        }
      } else {
        if (mounted) {
          setState(() {
            _isLoadingFoodTypes = false;
            _errorMessage = ref
                .read(languageProvider.notifier)
                .t('donate.loadFoodTypesFailed');
          });
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoadingFoodTypes = false;
          _errorMessage = ref
              .read(languageProvider.notifier)
              .t('donate.loadFoodTypesError');
        });
      }
    }
  }

  Future<void> _initializeConnectivity() async {
    await _checkConnectivity();
    _connectivitySubscription = _connectivity.onConnectivityChanged.listen((
      results,
    ) {
      _handleConnectivityChange(results);
    });
  }

  Future<void> _checkConnectivity() async {
    try {
      final results = await _connectivity.checkConnectivity();
      _handleConnectivityChange(results);
    } catch (e) {
      if (mounted) setState(() => _hasInternet = false);
    }
  }

  void _handleConnectivityChange(List<ConnectivityResult> results) {
    final bool wasConnected = _hasInternet;
    final bool isConnected =
        results.isNotEmpty &&
        (results.contains(ConnectivityResult.mobile) ||
            results.contains(ConnectivityResult.wifi) ||
            results.contains(ConnectivityResult.ethernet));

    if (mounted) setState(() => _hasInternet = isConnected);
    if (!mounted) return;

    if (!wasConnected && isConnected) {
      if (_foodTypes.isEmpty && _errorMessage != null) _loadFoodTypes();
    }
  }

  Future<void> _handleImagePick(ImageSource source) async {
    try {
      if (source == ImageSource.camera) {
        final cameraStatus = await Permission.camera.status;
        if (cameraStatus.isPermanentlyDenied) {
          openAppSettings();
          return;
        }
        if (!cameraStatus.isGranted) {
          final result = await Permission.camera.request();
          if (!result.isGranted) {
            _showSnack(
              ref.read(languageProvider.notifier).t('donate.cameraDenied'),
              error: true,
            );
            return;
          }
        }
      } else {
        final photoStatus = await Permission.photos.status;
        if (photoStatus.isPermanentlyDenied) {
          openAppSettings();
          return;
        }
        if (!photoStatus.isGranted && !photoStatus.isLimited) {
          final result = await Permission.photos.request();
          if (!result.isGranted && !result.isLimited) {
            _showSnack(
              ref.read(languageProvider.notifier).t('donate.galleryDenied'),
              error: true,
            );
            return;
          }
        }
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
          _selectedImage = imageFile;
          _uploadedImagePath = uploadedPath;
        });
      } else {
        _showSnack(
          ref.read(languageProvider.notifier).t('donate.imageUploadFailed'),
          error: true,
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isUploadingImage = false);
        _showSnack(
          ref.read(languageProvider.notifier).t('donate.imageProcessFailed'),
          error: true,
        );
      }
    }
  }

  void _showImageSourceDialog() {
    final isAr = ref.read(languageProvider).isRTL;
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF1A2235) : Colors.white,
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(24),
            topRight: Radius.circular(24),
          ),
        ),
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: isDark
                    ? Colors.white.withValues(alpha: 0.2)
                    : Colors.grey.shade300,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              _t('donate.addFoodImage'),
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: isDark ? Colors.white : const Color(0xFF111827),
              ),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: _imageSourceOption(
                    icon: Icons.camera_alt_rounded,
                    label: _t('common.camera'),
                    color: kGradMiddle,
                    onTap: () {
                      Navigator.pop(context);
                      _handleImagePick(ImageSource.camera);
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _imageSourceOption(
                    icon: Icons.photo_library_rounded,
                    label: _t('common.gallery'),
                    color: const Color(0xFF10B981),
                    onTap: () {
                      Navigator.pop(context);
                      _handleImagePick(ImageSource.gallery);
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
          ],
        ),
      ),
    );
  }

  Widget _imageSourceOption({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 20),
        decoration: BoxDecoration(
          color: color.withValues(alpha: isDark ? 0.15 : 0.08),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: color.withValues(alpha: 0.20), width: 1),
        ),
        child: Column(
          children: [
            Icon(icon, size: 32, color: color),
            const SizedBox(height: 8),
            Text(
              label,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _selectDate() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate ?? DateTime.now().add(const Duration(days: 1)),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 30)),
      builder: (context, child) {
        final theme = Theme.of(context);
        return Theme(
          data: theme.copyWith(
            colorScheme: theme.colorScheme.copyWith(primary: kGradMiddle),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) setState(() => _selectedDate = picked);
  }

  Future<void> _selectTime() async {
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: _selectedTime ?? TimeOfDay.now(),
      builder: (context, child) {
        final theme = Theme.of(context);
        return Theme(
          data: theme.copyWith(
            colorScheme: theme.colorScheme.copyWith(primary: kGradMiddle),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) setState(() => _selectedTime = picked);
  }

  Future<void> _submitDonation() async {
    final isAr = ref.read(languageProvider).isRTL;

    if (!_hasInternet) {
      _showSnack(_t('donate.noInternet'), error: true);
      return;
    }
    if (!_formKey.currentState!.validate()) return;

    if (_selectedImage == null || _uploadedImagePath == null) {
      DialogUtils.showError(context, _t('donate.addFoodImageRequired'));
      return;
    }
    if (_selectedFoodType == null) {
      DialogUtils.showError(context, _t('donate.selectFoodType'));
      return;
    }
    if (_selectedQuantity == null) {
      DialogUtils.showError(context, _t('donate.selectPersons'));
      return;
    }
    if (_selectedLocation == null) {
      DialogUtils.showError(context, _t('donate.selectLocation'));
      return;
    }
    if (!_collectNow && _selectedDate == null) {
      DialogUtils.showError(context, _t('donate.selectDate'));
      return;
    }
    if (!_collectNow && _selectedTime == null) {
      DialogUtils.showError(context, _t('donate.selectTime'));
      return;
    }

    final confirmed = await DialogUtils.showCustomConfirmDialog(
      message: _t('donate.confirmSubmit'),
      context: context,
      ref: ref,
    );
    if (confirmed != true) return;

    setState(() => _isSubmitting = true);

    try {
      DialogUtils.showLoading(context, message: _t('form.submitting'));

      final collectionDateTime = _collectNow
          ? "Collect Now"
          : "${_selectedDate?.toIso8601String()} ${_selectedTime?.format(context)}";

      final userDataJson = [
        {
          'mobile': _contactController.text,
          'collectionDateAndTime': collectionDateTime,
          'foodType': _selectedFoodType,
          'quantity': _selectedQuantity,
          'isUrgent': _collectNow,
          'comment': _commentsController.text,
        },
      ];

      final quantityJson = jsonEncode(userDataJson);
      final deviceId = await getAppDeviceId();

      final result = await Apis.submitCollectionRequest(
        deviceId: deviceId,
        locationX: _selectedLocation!.latitude.toString(),
        locationY: _selectedLocation!.longitude.toString(),
        quantity: quantityJson,
        picturePath: _uploadedImagePath!,
        customerId: widget.userId,
        customerName: widget.username,
        customerMobile: _contactController.text,
        customerType: widget.userType,
        wasteType: '20006',
        requestId: FOODDONATION_REQTYPE,
      );

      if (mounted) DialogUtils.hideLoading(context);

      if (mounted) {
        final isSuccess = result?['IsSucsess'] ?? false;
        final requestNumber = result?['Result'];

        if (isSuccess) {
          if (!_collectNow) {
            await DialogUtils.showSuccess(
              context,
              _t('donate.successSoon').replaceAll('{id}', '$requestNumber'),
            );
          } else {
            await DialogUtils.showSuccess(context, _t('donate.successNow'));
            final uri = Uri.parse('tel:8008899');
            if (await canLaunchUrl(uri)) await launchUrl(uri);
          }

          if (mounted && widget.onBack != null) {
            widget.onBack!();
          } else if (mounted) {
            Navigator.pop(context);
          }
        } else {
          DialogUtils.showError(context, _t('donate.submitFailed'));
        }
      }
    } catch (e) {
      debugPrint('Submit Error: $e');
      if (mounted) {
        DialogUtils.hideLoading(context);
        DialogUtils.showError(context, _t('donate.submitError'));
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  // ══════════════════════════════════════════════════════════════════════════
  // BUILD
  // ══════════════════════════════════════════════════════════════════════════
  @override
  Widget build(BuildContext context) {
    final languageState = ref.watch(languageProvider);
    final isAr = languageState.isRTL;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
      ),
      child: Directionality(
        textDirection: isAr ? TextDirection.rtl : TextDirection.ltr,
        child: Scaffold(
          backgroundColor: isDark
              ? const Color(0xFF090E1A)
              : const Color(0xFFF5F7FA),
          body: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(
              parent: BouncingScrollPhysics(),
            ),
            slivers: [
              _buildAppBar(isAr),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 40),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      children: [
                        if (!_hasInternet) _buildNoInternetBanner(isAr),
                        _buildLocationSection(isAr),
                        const SizedBox(height: 14),
                        _buildContactField(isAr),
                        const SizedBox(height: 14),
                        _buildFoodTypeDropdown(isAr),
                        const SizedBox(height: 14),
                        _buildQuantitySelector(isAr),
                        const SizedBox(height: 14),
                        _buildCollectNowToggle(isAr),
                        const SizedBox(height: 14),
                        if (!_collectNow) ...[
                          _buildDateTimePicker(isAr),
                          const SizedBox(height: 14),
                        ],
                        _buildImagePicker(isAr),
                        const SizedBox(height: 14),
                        _buildCommentsField(isAr),
                        const SizedBox(height: 24),
                        _buildSubmitButton(isAr),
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

  // ══════════════════════════════════════════════════════════════════════════
  // APP BAR
  // ══════════════════════════════════════════════════════════════════════════
  Widget _buildAppBar(bool isAr) {
    final language = ref.read(languageProvider.notifier);
    return SliverToBoxAdapter(
      child: ExecutiveHeader(
        title: language.t('thinkgreen.donateFood'),
        subtitle: language.t('fridge.thinkGreen'),
        category: language.t('thinkgreen.title'),
        icon: Icons.volunteer_activism_rounded,
        isArabic: isAr,
        bottomWaveColor: Theme.of(context).colorScheme.surface,
        onBack: widget.onBack ?? () => Navigator.pop(context),
        actions: [
          IconButton(
            tooltip: language.t('common.retry'),
            onPressed: () {
              _loadFoodTypes();
              _getCurrentLocation();
            },
            icon: const Icon(Icons.refresh_rounded, color: Colors.white),
          ),
        ],
      ),
    );
  }

  // ══════════════════════════════════════════════════════════════════════════
  // NO INTERNET BANNER
  // ══════════════════════════════════════════════════════════════════════════
  Widget _buildNoInternetBanner(bool isAr) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFFDC2626).withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: const Color(0xFFDC2626).withValues(alpha: 0.25),
          width: 1,
        ),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.wifi_off_rounded,
            color: Color(0xFFDC2626),
            size: 18,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              _t('donate.noInternet'),
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: Color(0xFFDC2626),
              ),
            ),
          ),
          GestureDetector(
            onTap: _checkConnectivity,
            child: const Icon(
              Icons.refresh_rounded,
              color: Color(0xFFDC2626),
              size: 18,
            ),
          ),
        ],
      ),
    );
  }

  // ══════════════════════════════════════════════════════════════════════════
  // FORM SECTION CARD WRAPPER
  // ══════════════════════════════════════════════════════════════════════════
  Widget _sectionCard({required List<Widget> children}) {
    return Container(
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1A2235) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark
              ? Colors.white.withValues(alpha: 0.07)
              : const Color(0xFFE8EDF5),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.20 : 0.04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: children,
      ),
    );
  }

  Widget _sectionHeader({
    required IconData icon,
    required String label,
    required Color color,
    bool required = true,
  }) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: color.withValues(alpha: isDark ? 0.20 : 0.09),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: color.withValues(alpha: 0.18), width: 1),
          ),
          child: Icon(icon, color: color, size: 16),
        ),
        const SizedBox(width: 10),
        Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w800,
            color: isDark ? Colors.white : const Color(0xFF111827),
          ),
        ),
        if (required)
          const Text(
            ' *',
            style: TextStyle(
              color: Color(0xFFEF4444),
              fontSize: 14,
              fontWeight: FontWeight.bold,
            ),
          ),
      ],
    );
  }

  // ══════════════════════════════════════════════════════════════════════════
  // LOCATION SECTION
  // ══════════════════════════════════════════════════════════════════════════
  Widget _buildLocationSection(bool isAr) {
    return _sectionCard(
      children: [
        _sectionHeader(
          icon: Icons.location_on_rounded,
          label: _t('donate.donationLocation'),
          color: kGradMiddle,
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _locationTab(
                _t('common.gps'),
                Icons.my_location_rounded,
                !_useMapLocation,
                () => setState(() => _useMapLocation = false),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _locationTab(
                _t('common.map'),
                Icons.map_rounded,
                _useMapLocation,
                () => setState(() => _useMapLocation = true),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        _isLoadingLocation
            ? Container(
                height: 80,
                decoration: BoxDecoration(
                  color: isDark
                      ? const Color(0xFF0F1629)
                      : const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Center(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.5,
                          color: kGradMiddle,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Text(
                        _t('donate.gettingLocation'),
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: isDark
                              ? const Color(0xFF9CA3AF)
                              : const Color(0xFF6B7280),
                        ),
                      ),
                    ],
                  ),
                ),
              )
            : _useMapLocation
            ? _buildMapView(isAr)
            : _buildLocationDisplay(isAr),
      ],
    );
  }

  Widget _locationTab(
    String label,
    IconData icon,
    bool selected,
    VoidCallback onTap,
  ) {
    final color = kGradMiddle;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: selected
              ? color.withValues(alpha: isDark ? 0.20 : 0.09)
              : (isDark ? const Color(0xFF0F1629) : const Color(0xFFF8FAFC)),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: selected
                ? color
                : (isDark
                      ? Colors.white.withValues(alpha: 0.07)
                      : const Color(0xFFE8EDF5)),
            width: selected ? 2 : 1,
          ),
        ),
        child: Column(
          children: [
            Icon(
              icon,
              color: selected
                  ? color
                  : (isDark
                        ? const Color(0xFF9CA3AF)
                        : const Color(0xFF6B7280)),
              size: 20,
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: selected
                    ? color
                    : (isDark
                          ? const Color(0xFF9CA3AF)
                          : const Color(0xFF6B7280)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLocationDisplay(bool isAr) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: kGradStart.withValues(alpha: isDark ? 0.15 : 0.05),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: kGradStart.withValues(alpha: 0.18), width: 1),
      ),
      child: _selectedLocation == null
          ? SizedBox(
              height: 60,
              child: Center(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: kGradMiddle,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      _t('donate.fetchingLocation'),
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: isDark
                            ? const Color(0xFF9CA3AF)
                            : const Color(0xFF6B7280),
                      ),
                    ),
                  ],
                ),
              ),
            )
          : Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [kGradStart, kGradMiddle],
                    ),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(
                    Icons.my_location_rounded,
                    color: Colors.white,
                    size: 18,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _t('donate.currentLocation'),
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: isDark
                              ? const Color(0xFF9CA3AF)
                              : const Color(0xFF6B7280),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        _locationAddress.isNotEmpty
                            ? _locationAddress
                            : _t('common.loading'),
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: isDark
                              ? Colors.white
                              : const Color(0xFF111827),
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                GestureDetector(
                  onTap: _getCurrentLocation,
                  child: const Icon(
                    Icons.refresh_rounded,
                    color: kGradMiddle,
                    size: 20,
                  ),
                ),
              ],
            ),
    );
  }

  Widget _buildMapView(bool isAr) {
    if (_selectedLocation == null) {
      return Container(
        height: 200,
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF0F1629) : const Color(0xFFF8FAFC),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.location_off_rounded,
                size: 40,
                color: isDark
                    ? const Color(0xFF6B7280)
                    : const Color(0xFF9CA3AF),
              ),
              const SizedBox(height: 8),
              Text(
                _t('donate.noLocation'),
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: isDark
                      ? const Color(0xFF9CA3AF)
                      : const Color(0xFF6B7280),
                ),
              ),
              const SizedBox(height: 12),
              GestureDetector(
                onTap: _getCurrentLocation,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [kGradStart, kGradMiddle],
                    ),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.my_location_rounded,
                        size: 14,
                        color: Colors.white,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        _t('donate.getLocation'),
                        style: const TextStyle(
                          fontSize: 12,
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (_markers.isEmpty) {
      _markers = {
        Marker(
          markerId: const MarkerId('selected_location'),
          position: _selectedLocation!,
          icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueRed),
          infoWindow: InfoWindow(
            title: _t('donate.donationLocation'),
            snippet: _locationAddress,
          ),
        ),
      };
    }

    return Container(
      height: 200,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: kGradMiddle.withValues(alpha: 0.30),
          width: 1,
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(11),
        child: Stack(
          children: [
            GoogleMap(
              initialCameraPosition: CameraPosition(
                target: _selectedLocation!,
                zoom: 15,
              ),
              markers: _markers,
              onTap: _onMapTap,
              onMapCreated: (controller) => _mapController = controller,
              myLocationEnabled: true,
              myLocationButtonEnabled: false,
              zoomControlsEnabled: false,
              mapToolbarEnabled: false,
            ),
            Positioned(
              bottom: 10,
              left: 10,
              right: 10,
              child: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF1A2235) : Colors.white,
                  borderRadius: BorderRadius.circular(8),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.1),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.touch_app_rounded,
                      color: kGradMiddle,
                      size: 14,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      _t('donate.tapSelectLocation'),
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        color: isDark
                            ? const Color(0xFF9CA3AF)
                            : const Color(0xFF6B7280),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ══════════════════════════════════════════════════════════════════════════
  // CONTACT FIELD
  // ══════════════════════════════════════════════════════════════════════════
  Widget _buildContactField(bool isAr) {
    return _sectionCard(
      children: [
        _sectionHeader(
          icon: Icons.phone_rounded,
          label: _t('donate.contactNumber'),
          color: kGradStart,
        ),
        const SizedBox(height: 12),
        TextFormField(
          controller: _contactController,
          keyboardType: TextInputType.phone,
          inputFormatters: [
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(15),
          ],
          style: TextStyle(
            fontSize: 13,
            color: isDark ? Colors.white : const Color(0xFF111827),
          ),
          decoration: InputDecoration(
            hintText: _t('donate.enterPhone'),
            hintStyle: TextStyle(
              color: isDark ? const Color(0xFF6B7280) : const Color(0xFF9CA3AF),
              fontSize: 12,
            ),
            prefixIcon: Icon(
              Icons.phone_android_rounded,
              color: isDark ? const Color(0xFF6B7280) : const Color(0xFF9CA3AF),
              size: 18,
            ),
            filled: true,
            fillColor: isDark
                ? const Color(0xFF0F1629)
                : const Color(0xFFF8FAFC),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide.none,
            ),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 14,
            ),
          ),
          validator: (value) {
            if (value == null || value.isEmpty) {
              return _t('common.requiredShort');
            }
            if (value.length < 7) {
              return _t('donate.invalidNumber');
            }
            return null;
          },
        ),
      ],
    );
  }

  // ══════════════════════════════════════════════════════════════════════════
  // FOOD TYPE DROPDOWN
  // ══════════════════════════════════════════════════════════════════════════
  Widget _buildFoodTypeDropdown(bool isAr) {
    return _sectionCard(
      children: [
        _sectionHeader(
          icon: Icons.restaurant_rounded,
          label: _t('donate.foodType'),
          color: const Color(0xFF10B981),
        ),
        const SizedBox(height: 12),
        _isLoadingFoodTypes
            ? const Center(
                child: Padding(
                  padding: EdgeInsets.all(16),
                  child: CircularProgressIndicator(
                    color: Color(0xFF10B981),
                    strokeWidth: 2.5,
                  ),
                ),
              )
            : _errorMessage != null
            ? Center(
                child: Column(
                  children: [
                    Icon(
                      Icons.error_outline_rounded,
                      color: Colors.orange.shade400,
                      size: 32,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _errorMessage!,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 12,
                        color: isDark
                            ? const Color(0xFF9CA3AF)
                            : const Color(0xFF6B7280),
                      ),
                    ),
                    const SizedBox(height: 12),
                    GestureDetector(
                      onTap: _loadFoodTypes,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFF10B981)
                              .withValues(alpha: 0.09),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: const Color(0xFF10B981)
                                .withValues(alpha: 0.25),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.refresh_rounded,
                              size: 14,
                              color: Color(0xFF10B981),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              _t('common.retry'),
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF10B981),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              )
            : DropdownButtonFormField<String>(
                initialValue: _selectedFoodType,
                dropdownColor: isDark ? const Color(0xFF1A2235) : Colors.white,
                style: TextStyle(
                  fontSize: 13,
                  color: isDark ? Colors.white : const Color(0xFF111827),
                ),
                decoration: InputDecoration(
                  hintText: _t('donate.selectFoodTypeHint'),
                  hintStyle: TextStyle(
                    color: isDark
                        ? const Color(0xFF6B7280)
                        : const Color(0xFF9CA3AF),
                    fontSize: 12,
                  ),
                  prefixIcon: Icon(
                    Icons.fastfood_rounded,
                    color: isDark
                        ? const Color(0xFF6B7280)
                        : const Color(0xFF9CA3AF),
                    size: 18,
                  ),
                  filled: true,
                  fillColor: isDark
                      ? const Color(0xFF0F1629)
                      : const Color(0xFFF8FAFC),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 14,
                  ),
                ),
                items: _foodTypes.map((food) {
                  return DropdownMenuItem<String>(
                    value: food.id.toString(),
                    child: Text(
                      isAr ? (food.nameAr ?? '') : (food.nameEn ?? ''),
                      style: const TextStyle(fontSize: 12),
                    ),
                  );
                }).toList(),
                onChanged: (value) => setState(() => _selectedFoodType = value),
              ),
      ],
    );
  }

  // ══════════════════════════════════════════════════════════════════════════
  // QUANTITY SELECTOR
  // ══════════════════════════════════════════════════════════════════════════
  Widget _buildQuantitySelector(bool isAr) {
    return _sectionCard(
      children: [
        _sectionHeader(
          icon: Icons.people_rounded,
          label: _t('donate.numberOfPersons'),
          color: const Color(0xFFF59E0B),
        ),
        const SizedBox(height: 12),
        ..._quantities.map((qty) {
          final isSelected = _selectedQuantity == qty['id'];
          final selColor = const Color(0xFFF59E0B);
          return Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: GestureDetector(
              onTap: () => setState(() => _selectedQuantity = qty['id']),
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: isSelected
                      ? selColor.withValues(alpha: isDark ? 0.15 : 0.08)
                      : (isDark
                            ? const Color(0xFF0F1629)
                            : const Color(0xFFF8FAFC)),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: isSelected
                        ? selColor
                        : (isDark
                              ? Colors.white.withValues(alpha: 0.07)
                              : const Color(0xFFE8EDF5)),
                    width: isSelected ? 2 : 1,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      qty['icon'] as IconData,
                      color: isSelected
                          ? selColor
                          : (isDark
                                ? const Color(0xFF9CA3AF)
                                : const Color(0xFF6B7280)),
                      size: 22,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        _t(qty['key'] as String),
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: isSelected
                              ? (isDark
                                    ? Colors.white
                                    : const Color(0xFF111827))
                              : (isDark
                                    ? const Color(0xFF9CA3AF)
                                    : const Color(0xFF6B7280)),
                        ),
                      ),
                    ),
                    if (isSelected)
                      Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: selColor,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.check_rounded,
                          color: Colors.white,
                          size: 14,
                        ),
                      ),
                  ],
                ),
              ),
            ),
          );
        }),
      ],
    );
  }

  // ══════════════════════════════════════════════════════════════════════════
  // COLLECT NOW TOGGLE
  // ══════════════════════════════════════════════════════════════════════════
  Widget _buildCollectNowToggle(bool isAr) {
    return GestureDetector(
      onTap: () => setState(() {
        _collectNow = !_collectNow;
        if (_collectNow) {
          _selectedDate = null;
          _selectedTime = null;
        }
      }),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF1A2235) : Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: _collectNow
                ? kGradMiddle
                : (isDark
                      ? Colors.white.withValues(alpha: 0.07)
                      : const Color(0xFFE8EDF5)),
            width: _collectNow ? 2 : 1,
          ),
          boxShadow: _collectNow
              ? [
                  BoxShadow(
                    color: kGradStart.withValues(alpha: 0.15),
                    blurRadius: 10,
                    offset: const Offset(0, 3),
                  ),
                ]
              : [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: isDark ? 0.20 : 0.04),
                    blurRadius: 10,
                    offset: const Offset(0, 3),
                  ),
                ],
        ),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 26,
              decoration: BoxDecoration(
                gradient: _collectNow
                    ? const LinearGradient(colors: [kGradStart, kGradMiddle])
                    : null,
                color: _collectNow
                    ? null
                    : (isDark
                          ? const Color(0xFF374151)
                          : const Color(0xFFD1D5DB)),
                borderRadius: BorderRadius.circular(15),
              ),
              child: AnimatedAlign(
                duration: const Duration(milliseconds: 200),
                alignment: _collectNow
                    ? Alignment.centerRight
                    : Alignment.centerLeft,
                child: Container(
                  width: 22,
                  height: 22,
                  margin: const EdgeInsets.symmetric(horizontal: 2),
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    _collectNow ? Icons.check_rounded : Icons.close_rounded,
                    size: 14,
                    color: _collectNow
                        ? kGradMiddle
                        : (isDark
                              ? const Color(0xFF9CA3AF)
                              : const Color(0xFF6B7280)),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _t('donate.collectNow'),
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: _collectNow
                          ? kGradMiddle
                          : (isDark ? Colors.white : const Color(0xFF111827)),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    _t('donate.collectAsap'),
                    style: TextStyle(
                      fontSize: 11,
                      color: isDark
                          ? const Color(0xFF9CA3AF)
                          : const Color(0xFF6B7280),
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.schedule_rounded,
              color: _collectNow
                  ? kGradMiddle
                  : (isDark
                        ? const Color(0xFF6B7280)
                        : const Color(0xFF9CA3AF)),
              size: 22,
            ),
          ],
        ),
      ),
    );
  }

  // ══════════════════════════════════════════════════════════════════════════
  // DATE TIME PICKER
  // ══════════════════════════════════════════════════════════════════════════
  Widget _buildDateTimePicker(bool isAr) {
    return Row(
      children: [
        Expanded(
          child: _dateTimeCard(
            icon: Icons.calendar_today_rounded,
            label: _t('donate.date'),
            value: _selectedDate != null
                ? '${_selectedDate!.day}/${_selectedDate!.month}/${_selectedDate!.year}'
                : null,
            color: const Color(0xFF3B82F6),
            onTap: _selectDate,
            isAr: isAr,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _dateTimeCard(
            icon: Icons.access_time_rounded,
            label: _t('donate.time'),
            value: _selectedTime?.format(context),
            color: const Color(0xFF8B5CF6),
            onTap: _selectTime,
            isAr: isAr,
          ),
        ),
      ],
    );
  }

  Widget _dateTimeCard({
    required IconData icon,
    required String label,
    String? value,
    required Color color,
    required VoidCallback onTap,
    required bool isAr,
  }) {
    final hasValue = value != null;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF1A2235) : Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: hasValue
                ? color
                : (isDark
                      ? Colors.white.withValues(alpha: 0.07)
                      : const Color(0xFFE8EDF5)),
            width: hasValue ? 2 : 1,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? 0.20 : 0.04),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: color.withValues(alpha: isDark ? 0.20 : 0.09),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(icon, color: color, size: 16),
            ),
            const SizedBox(height: 8),
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: isDark
                    ? const Color(0xFF9CA3AF)
                    : const Color(0xFF6B7280),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              value ?? _t('common.select'),
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: hasValue
                    ? (isDark ? Colors.white : const Color(0xFF111827))
                    : (isDark
                          ? const Color(0xFF6B7280)
                          : const Color(0xFF9CA3AF)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ══════════════════════════════════════════════════════════════════════════
  // IMAGE PICKER
  // ══════════════════════════════════════════════════════════════════════════
  Widget _buildImagePicker(bool isAr) {
    return _sectionCard(
      children: [
        _sectionHeader(
          icon: Icons.image_rounded,
          label: _t('donate.foodImage'),
          color: headerPrimary,
        ),
        const SizedBox(height: 12),
        Center(
          child: _isUploadingImage
              ? Container(
                  height: 120,
                  width: 120,
                  decoration: BoxDecoration(
                    color: isDark
                        ? const Color(0xFF0F1629)
                        : const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        CircularProgressIndicator(
                          color: headerPrimary,
                          strokeWidth: 2.5,
                        ),
                        SizedBox(height: 8),
                        Text(
                          'Uploading...',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF6B7280),
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              : _selectedImage != null
              ? Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Image.file(
                        _selectedImage!,
                        height: 150,
                        width: 150,
                        fit: BoxFit.cover,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        GestureDetector(
                          onTap: _showImageSourceDialog,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: headerPrimary.withValues(alpha: 0.09),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: headerPrimary.withValues(alpha: 0.25),
                                width: 1,
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.edit_rounded,
                                  size: 14,
                                  color: headerPrimary,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  _t('common.change'),
                                  style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: headerPrimary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        GestureDetector(
                          onTap: () => setState(() {
                            _selectedImage = null;
                            _uploadedImagePath = null;
                          }),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFEF4444)
                                  .withValues(alpha: 0.09),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: const Color(0xFFEF4444)
                                    .withValues(alpha: 0.25),
                                width: 1,
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.delete_outline_rounded,
                                  size: 14,
                                  color: Color(0xFFEF4444),
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  _t('common.remove'),
                                  style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: Color(0xFFEF4444),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                )
              : GestureDetector(
                  onTap: _showImageSourceDialog,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: const Color(0xFF8B5CF6)
                              .withValues(alpha: isDark ? 0.20 : 0.09),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.add_photo_alternate_rounded,
                          color: Color(0xFF8B5CF6),
                          size: 32,
                        ),
                      ),
                      const SizedBox(height: 12),
                      const Text('', style: TextStyle(fontSize: 0)),
                      Text(
                        _t('donate.addImage'),
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF8B5CF6),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _t('donate.tapToSelect'),
                        style: TextStyle(
                          fontSize: 11,
                          color: isDark
                              ? const Color(0xFF9CA3AF)
                              : const Color(0xFF6B7280),
                        ),
                      ),
                    ],
                  ),
                ),
        ),
      ],
    );
  }

  // ══════════════════════════════════════════════════════════════════════════
  // COMMENTS FIELD
  // ══════════════════════════════════════════════════════════════════════════
  Widget _buildCommentsField(bool isAr) {
    return _sectionCard(
      children: [
        _sectionHeader(
          icon: Icons.comment_rounded,
          label: _t('donate.comments'),
          color: const Color(0xFF6B7280),
        ),
        const SizedBox(height: 12),
        TextFormField(
          controller: _commentsController,
          maxLines: 4,
          maxLength: 500,
          style: TextStyle(
            fontSize: 13,
            color: isDark ? Colors.white : const Color(0xFF111827),
          ),
          decoration: InputDecoration(
            hintText: _t('donate.commentsHint'),
            hintStyle: TextStyle(
              color: isDark ? const Color(0xFF6B7280) : const Color(0xFF9CA3AF),
              fontSize: 12,
            ),
            filled: true,
            fillColor: isDark
                ? const Color(0xFF0F1629)
                : const Color(0xFFF8FAFC),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide.none,
            ),
            contentPadding: const EdgeInsets.all(14),
            counterStyle: TextStyle(
              color: isDark ? const Color(0xFF6B7280) : const Color(0xFF9CA3AF),
            ),
          ),
          validator: (value) {
            if (value == null || value.trim().isEmpty) {
              return _t('common.requiredShort');
            }
            if (value.trim().length < 10) {
              return _t('donate.minChars');
            }
            return null;
          },
        ),
      ],
    );
  }

  // ══════════════════════════════════════════════════════════════════════════
  // SUBMIT BUTTON
  // ══════════════════════════════════════════════════════════════════════════
  Widget _buildSubmitButton(bool isAr) {
    final isEnabled = !_isSubmitting && _hasInternet;
    return SizedBox(
      width: double.infinity,
      height: 54,
      child: GestureDetector(
        onTap: isEnabled ? _submitDonation : null,
        child: Container(
          decoration: BoxDecoration(
            gradient: isEnabled
                ? const LinearGradient(colors: [kGradStart, kGradMiddle])
                : null,
            color: isEnabled
                ? null
                : (isDark ? const Color(0xFF374151) : const Color(0xFFD1D5DB)),
            borderRadius: BorderRadius.circular(14),
            boxShadow: isEnabled
                ? [
                    BoxShadow(
                      color: kGradStart.withValues(alpha: 0.35),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ]
                : null,
          ),
          child: Center(
            child: _isSubmitting
                ? const SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(
                      color: Colors.white,
                      strokeWidth: 2.5,
                    ),
                  )
                : Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        _hasInternet
                            ? Icons.send_rounded
                            : Icons.wifi_off_rounded,
                        color: isEnabled
                            ? Colors.white
                            : (isDark
                                  ? const Color(0xFF9CA3AF)
                                  : const Color(0xFF6B7280)),
                        size: 20,
                      ),
                      const SizedBox(width: 10),
                      Text(
                        ref
                            .read(languageProvider.notifier)
                            .t(
                              _hasInternet
                                  ? 'donate.submitDonation'
                                  : 'donate.noConnection',
                            ),
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          color: isEnabled
                              ? Colors.white
                              : (isDark
                                    ? const Color(0xFF9CA3AF)
                                    : const Color(0xFF6B7280)),
                          letterSpacing: 0.3,
                        ),
                      ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}
