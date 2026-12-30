import 'dart:async';
import 'dart:math' as math;
import 'dart:ui';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:provider/provider.dart';
import '../constants/theme.dart';
import '../providers/job_provider.dart';
import '../services/maps_service.dart';

class LocationPickerScreen extends StatefulWidget {
  final String? initialAddress;
  final double? initialLat;
  final double? initialLng;
  final bool enableRadiusSelector;
  final double initialRadiusKm;
  final bool initialNationwide;

  const LocationPickerScreen({
    super.key,
    this.initialAddress,
    this.initialLat,
    this.initialLng,
    this.enableRadiusSelector = false,
    this.initialRadiusKm = 10.0,
    this.initialNationwide = false,
  });

  @override
  State<LocationPickerScreen> createState() => _LocationPickerScreenState();
}

class _LocationPickerScreenState extends State<LocationPickerScreen> {
  static const LatLng _defaultCenter = LatLng(12.9716, 77.5946); // Bengaluru
  static const List<double> _presetRadiiKm = [3, 5, 10, 25, 50];

  GoogleMapController? _mapController;
  final TextEditingController _searchController = TextEditingController();
  Timer? _debounce;

  late LatLng _selectedLatLng;
  late double _radiusKm;
  late bool _isNationwide;
  String _selectedAddress = '';
  bool _isResolvingAddress = false;
  bool _isSearching = false;
  bool _isLocatingUser = false;
  List<PlaceSuggestion> _suggestions = [];
  BitmapDescriptor? _customMarkerIcon;

  @override
  void initState() {
    super.initState();
    final user = Provider.of<JobProvider>(context, listen: false).currentUser;
    final hasExplicitCoords =
        widget.initialLat != null && widget.initialLng != null;
    final hasUserCoords = user.latitude != null && user.longitude != null;

    _selectedLatLng = hasExplicitCoords
        ? LatLng(widget.initialLat!, widget.initialLng!)
        : (hasUserCoords
            ? LatLng(user.latitude!, user.longitude!)
            : _defaultCenter);

    _radiusKm = widget.initialRadiusKm.clamp(1.0, 100.0);
    _isNationwide = widget.initialNationwide;
    _selectedAddress = widget.initialAddress?.trim().isNotEmpty == true
        ? widget.initialAddress!.trim()
        : (hasUserCoords && user.presentAddress.isNotEmpty
            ? user.presentAddress
            : 'Detecting your current location...');

    if (widget.initialAddress?.trim().isNotEmpty == true) {
      _searchController.text = widget.initialAddress!.trim();
    }

    _loadCustomMarker();

    if (!hasExplicitCoords) {
      // Automatically jump to the user's live GPS location on first open
      _useCurrentGpsLocation(silent: true);
    } else if (widget.initialAddress?.trim().isEmpty ?? true) {
      _reverseGeocode(_selectedLatLng);
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    _mapController?.dispose();
    super.dispose();
  }

  double _zoomForRadius(double km) {
    if (!widget.enableRadiusSelector) return 15.5;
    if (_isNationwide) return 5.2;
    // Smooth logarithmic zoom so the entire circular radius stays nicely visible
    final zoom = 15.0 - (math.log(km) / math.ln2);
    return zoom.clamp(7.5, 15.5);
  }

  Future<void> _loadCustomMarker() async {
    final icon = await MapsService.createCustomDohiveMarker();
    if (mounted) {
      setState(() => _customMarkerIcon = icon);
    }
  }

  void _onSearchChanged(String query) {
    _debounce?.cancel();
    if (query.trim().isEmpty) {
      setState(() {
        _suggestions = [];
        _isSearching = false;
      });
      return;
    }

    _debounce = Timer(const Duration(milliseconds: 350), () async {
      if (!mounted) return;
      setState(() => _isSearching = true);
      final results = await MapsService.autocompletePlaces(query);
      if (!mounted) return;
      setState(() {
        _suggestions = results;
        _isSearching = false;
      });
    });
  }

  Future<void> _onSearchSubmitted(String query) async {
    if (query.trim().isEmpty) return;
    FocusScope.of(context).unfocus();
    setState(() => _isResolvingAddress = true);

    if (_suggestions.isNotEmpty) {
      await _selectSuggestion(_suggestions.first);
      return;
    }

    final geocoded = await MapsService.geocodeAddress(query);
    if (!mounted) return;
    setState(() => _isResolvingAddress = false);
    if (geocoded != null) {
      _moveMarkerAndCamera(
        LatLng(geocoded.latitude, geocoded.longitude),
        resolvedAddress: geocoded.address,
      );
    }
  }

  Future<void> _selectSuggestion(PlaceSuggestion suggestion) async {
    FocusScope.of(context).unfocus();
    HapticFeedback.selectionClick();
    setState(() {
      _suggestions = [];
      _searchController.text = suggestion.description;
      _isResolvingAddress = true;
    });

    final details = await MapsService.getPlaceDetails(suggestion.placeId);
    if (!mounted) return;

    if (details != null) {
      _moveMarkerAndCamera(
        LatLng(details.latitude, details.longitude),
        resolvedAddress: details.address,
      );
    } else {
      final geocoded = await MapsService.geocodeAddress(suggestion.description);
      if (!mounted) return;
      if (geocoded != null) {
        _moveMarkerAndCamera(
          LatLng(geocoded.latitude, geocoded.longitude),
          resolvedAddress: geocoded.address,
        );
      } else {
        setState(() {
          _selectedAddress = suggestion.description;
          _isResolvingAddress = false;
        });
      }
    }
  }

  Future<void> _moveMarkerAndCamera(
    LatLng target, {
    String? resolvedAddress,
  }) async {
    setState(() {
      _selectedLatLng = target;
      _suggestions = [];
      if (resolvedAddress != null) {
        _selectedAddress = resolvedAddress;
        _isResolvingAddress = false;
      }
    });

    await _animateToCurrentRadius();

    if (resolvedAddress == null) {
      await _reverseGeocode(target);
    }
  }

  Future<void> _animateToCurrentRadius() async {
    await _mapController?.animateCamera(
      CameraUpdate.newCameraPosition(
        CameraPosition(
          target: _selectedLatLng,
          zoom: _zoomForRadius(_radiusKm),
        ),
      ),
    );
  }

  Future<void> _reverseGeocode(LatLng pos) async {
    setState(() => _isResolvingAddress = true);
    final address = await MapsService.reverseGeocode(pos.latitude, pos.longitude);
    if (!mounted) return;
    setState(() {
      _selectedAddress = address;
      _isResolvingAddress = false;
    });
  }

  Future<void> _useCurrentGpsLocation({bool silent = false}) async {
    if (!silent) HapticFeedback.lightImpact();
    setState(() => _isLocatingUser = true);
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        if (mounted) {
          setState(() => _isLocatingUser = false);
          if (!silent) {
            _showLocationAlert(
              'Location Services Disabled',
              'Please enable GPS/Location Services on your device.',
            );
          } else if (_selectedAddress == 'Detecting your current location...') {
            _reverseGeocode(_selectedLatLng);
          }
        }
        return;
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        if (mounted) {
          setState(() => _isLocatingUser = false);
          if (!silent) {
            _showLocationAlert(
              'Location Permission Needed',
              'Allow location permission in Settings to jump to your current spot.',
            );
          } else if (_selectedAddress == 'Detecting your current location...') {
            _reverseGeocode(_selectedLatLng);
          }
        }
        return;
      }

      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 10),
        ),
      );
      if (!mounted) return;
      setState(() => _isLocatingUser = false);
      await _moveMarkerAndCamera(LatLng(pos.latitude, pos.longitude));
    } catch (_) {
      if (mounted) {
        setState(() => _isLocatingUser = false);
        if (_selectedAddress == 'Detecting your current location...') {
          _reverseGeocode(_selectedLatLng);
        }
      }
    }
  }

  void _showLocationAlert(String title, String message) {
    showCupertinoDialog(
      context: context,
      builder: (ctx) => CupertinoAlertDialog(
        title: Text(title),
        content: Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Text(message),
        ),
        actions: [
          CupertinoDialogAction(
            isDefaultAction: true,
            onPressed: () => Navigator.pop(ctx),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  void _confirmLocation() {
    HapticFeedback.mediumImpact();
    Navigator.pop(
      context,
      PickedLocation(
        address: _selectedAddress,
        latitude: _selectedLatLng.latitude,
        longitude: _selectedLatLng.longitude,
        radiusKm: widget.enableRadiusSelector
            ? (_isNationwide ? null : _radiusKm)
            : null,
        isNationwide: widget.enableRadiusSelector && _isNationwide,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final Set<Circle> mapCircles = widget.enableRadiusSelector && !_isNationwide
        ? {
            Circle(
              circleId: const CircleId('visibility_radius'),
              center: _selectedLatLng,
              radius: _radiusKm * 1000, // meters
              strokeColor: DohiveTheme.primaryTeal,
              strokeWidth: 2,
              fillColor: DohiveTheme.primaryTeal.withValues(alpha: 0.14),
            ),
          }
        : {};

    return Scaffold(
      backgroundColor: DohiveTheme.background,
      body: Stack(
        children: [
          // ── Google Map with Custom Marker + Circular Visibility Radius ───
          GoogleMap(
            initialCameraPosition: CameraPosition(
              target: _selectedLatLng,
              zoom: _zoomForRadius(_radiusKm),
            ),
            myLocationButtonEnabled: false,
            zoomControlsEnabled: false,
            compassEnabled: true,
            padding: EdgeInsets.only(
              bottom: widget.enableRadiusSelector ? 290 : 175,
              top: 100,
            ),
            onMapCreated: (controller) {
              _mapController = controller;
              _animateToCurrentRadius();
            },
            onTap: (latLng) {
              HapticFeedback.selectionClick();
              FocusScope.of(context).unfocus();
              _moveMarkerAndCamera(latLng);
            },
            circles: mapCircles,
            markers: {
              Marker(
                markerId: const MarkerId('selected_location'),
                position: _selectedLatLng,
                draggable: true,
                icon: _customMarkerIcon ??
                    BitmapDescriptor.defaultMarkerWithHue(174.0),
                infoWindow: InfoWindow(
                  title: widget.enableRadiusSelector
                      ? (_isNationwide
                          ? 'Visible Nationwide'
                          : 'Visible within ${_radiusKm.round()} km')
                      : 'Pinned Location',
                  snippet: _selectedAddress,
                ),
                onDragEnd: (newPos) {
                  HapticFeedback.mediumImpact();
                  _moveMarkerAndCamera(newPos);
                },
              ),
            },
          ),

          // ── Top Apple Search Bar & Suggestions Dropdown ──────────────────
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      GestureDetector(
                        onTap: () => Navigator.pop(context),
                        child: Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.94),
                            shape: BoxShape.circle,
                            boxShadow: DohiveTheme.cardShadow,
                          ),
                          child: const Icon(
                            CupertinoIcons.chevron_left,
                            color: DohiveTheme.textPrimary,
                            size: 20,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Container(
                          height: 46,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.95),
                            borderRadius: BorderRadius.circular(16),
                            boxShadow: DohiveTheme.cardShadow,
                            border: Border.all(color: DohiveTheme.borderSubtle),
                          ),
                          child: CupertinoTextField(
                            controller: _searchController,
                            placeholder: 'Search street, area or city...',
                            textInputAction: TextInputAction.search,
                            onChanged: _onSearchChanged,
                            onSubmitted: _onSearchSubmitted,
                            prefix: Padding(
                              padding: const EdgeInsets.only(left: 12),
                              child: Icon(
                                CupertinoIcons.search,
                                size: 18,
                                color: DohiveTheme.textMuted,
                              ),
                            ),
                            suffix: _isSearching
                                ? const Padding(
                                    padding: EdgeInsets.only(right: 12),
                                    child: CupertinoActivityIndicator(radius: 9),
                                  )
                                : (_searchController.text.isNotEmpty
                                    ? GestureDetector(
                                        onTap: () {
                                          _searchController.clear();
                                          setState(() => _suggestions = []);
                                        },
                                        child: Padding(
                                          padding: const EdgeInsets.only(right: 12),
                                          child: Icon(
                                            CupertinoIcons.clear_circled_solid,
                                            size: 18,
                                            color: DohiveTheme.textMuted,
                                          ),
                                        ),
                                      )
                                    : null),
                            decoration: null,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 11,
                            ),
                            style: const TextStyle(
                              fontSize: 14,
                              color: DohiveTheme.textPrimary,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 8),

                  if (_suggestions.isEmpty)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFF0F172A).withValues(alpha: 0.8),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        widget.enableRadiusSelector
                            ? 'Tap map or drag pin, then set who can see it below'
                            : 'Tap map or drag custom pin to set exact spot',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),

                  if (_suggestions.isNotEmpty)
                    Container(
                      margin: const EdgeInsets.only(top: 4),
                      constraints: const BoxConstraints(maxHeight: 240),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: DohiveTheme.borderSubtle),
                        boxShadow: DohiveTheme.cardShadow,
                      ),
                      child: ListView.separated(
                        shrinkWrap: true,
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        itemCount: _suggestions.length,
                        separatorBuilder: (_, _) => const Divider(
                          height: 1,
                          indent: 44,
                          color: Color(0xFFF1F5F9),
                        ),
                        itemBuilder: (context, index) {
                          final item = _suggestions[index];
                          return ListTile(
                            dense: true,
                            leading: Container(
                              width: 32,
                              height: 32,
                              decoration: BoxDecoration(
                                color: DohiveTheme.mintSoft,
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                CupertinoIcons.location_solid,
                                size: 16,
                                color: DohiveTheme.primaryTeal,
                              ),
                            ),
                            title: Text(
                              item.mainText,
                              style: const TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w600,
                                color: DohiveTheme.textPrimary,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            subtitle: item.secondaryText.isNotEmpty
                                ? Text(
                                    item.secondaryText,
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      color: DohiveTheme.textSecondary,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  )
                                : null,
                            onTap: () => _selectSuggestion(item),
                          );
                        },
                      ),
                    ),
                ],
              ),
            ),
          ),

          // ── Current GPS Button ───────────────────────────────────────────
          Positioned(
            right: 16,
            bottom: widget.enableRadiusSelector ? 310 : 196,
            child: GestureDetector(
              onTap: _isLocatingUser ? null : _useCurrentGpsLocation,
              child: Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                  boxShadow: DohiveTheme.cardShadow,
                  border: Border.all(color: DohiveTheme.borderSubtle),
                ),
                child: _isLocatingUser
                    ? const CupertinoActivityIndicator()
                    : Icon(
                        CupertinoIcons.location_fill,
                        color: DohiveTheme.primaryTeal,
                        size: 21,
                      ),
              ),
            ),
          ),

          // ── Bottom Apple Frosted Confirmation & Radius Sheet ─────────────
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: ClipRRect(
              borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
                child: Container(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.95),
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
                    boxShadow: DohiveTheme.navBarShadow,
                    border: const Border(
                      top: BorderSide(color: Color(0xFFE2E8F0), width: 0.8),
                    ),
                  ),
                  child: SafeArea(
                    top: false,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                color: DohiveTheme.mintSoft,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Icon(
                                CupertinoIcons.map_pin_ellipse,
                                color: DohiveTheme.primaryTeal,
                                size: 22,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Selected Exact Location',
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w600,
                                      color: DohiveTheme.textMuted,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  _isResolvingAddress
                                      ? const Padding(
                                          padding: EdgeInsets.symmetric(vertical: 4),
                                          child: CupertinoActivityIndicator(radius: 9),
                                        )
                                      : Text(
                                          _selectedAddress,
                                          style: const TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.w700,
                                            color: DohiveTheme.textPrimary,
                                          ),
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                ],
                              ),
                            ),
                          ],
                        ),

                        // Circular Radius Controls (when posting Work / Hire)
                        if (widget.enableRadiusSelector) ...[
                          const SizedBox(height: 14),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text(
                                'Who can see this post?',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: DohiveTheme.textPrimary,
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: _isNationwide
                                      ? const Color(0xFFEEF2FF)
                                      : DohiveTheme.mintBackground,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Text(
                                  _isNationwide
                                      ? 'Nationwide'
                                      : 'Within ${_radiusKm.round()} km',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700,
                                    color: _isNationwide
                                        ? const Color(0xFF4338CA)
                                        : DohiveTheme.primaryTeal,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            physics: const BouncingScrollPhysics(),
                            child: Row(
                              children: [
                                ..._presetRadiiKm.map((km) {
                                  final isSel =
                                      !_isNationwide && _radiusKm.round() == km.round();
                                  return GestureDetector(
                                    onTap: () {
                                      HapticFeedback.selectionClick();
                                      setState(() {
                                        _isNationwide = false;
                                        _radiusKm = km;
                                      });
                                      _animateToCurrentRadius();
                                    },
                                    child: Container(
                                      margin: const EdgeInsets.only(right: 8),
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 12,
                                        vertical: 7,
                                      ),
                                      decoration: BoxDecoration(
                                        color: isSel
                                            ? DohiveTheme.primaryTeal
                                            : const Color(0xFFF1F5F9),
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: Text(
                                        '${km.round()} km',
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700,
                                          color: isSel
                                              ? Colors.white
                                              : const Color(0xFF334155),
                                        ),
                                      ),
                                    ),
                                  );
                                }),
                                GestureDetector(
                                  onTap: () {
                                    HapticFeedback.selectionClick();
                                    setState(() => _isNationwide = true);
                                    _animateToCurrentRadius();
                                  },
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 7,
                                    ),
                                    decoration: BoxDecoration(
                                      color: _isNationwide
                                          ? const Color(0xFF4338CA)
                                          : const Color(0xFFF1F5F9),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Text(
                                      'Nationwide',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                        color: _isNationwide
                                            ? Colors.white
                                            : const Color(0xFF334155),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (!_isNationwide) ...[
                            const SizedBox(height: 4),
                            SizedBox(
                              width: double.infinity,
                              child: CupertinoSlider(
                                value: _radiusKm,
                                min: 1,
                                max: 100,
                                divisions: 99,
                                activeColor: DohiveTheme.primaryTeal,
                                onChanged: (val) {
                                  setState(() => _radiusKm = val);
                                },
                                onChangeEnd: (_) => _animateToCurrentRadius(),
                              ),
                            ),
                          ] else
                            const SizedBox(height: 12),
                        ] else
                          const SizedBox(height: 14),

                        SizedBox(
                          width: double.infinity,
                          height: 50,
                          child: CupertinoButton(
                            color: DohiveTheme.coral,
                            borderRadius: BorderRadius.circular(16),
                            padding: EdgeInsets.zero,
                            onPressed:
                                _isResolvingAddress ? null : _confirmLocation,
                            child: Text(
                              widget.enableRadiusSelector
                                  ? (_isNationwide
                                      ? 'Confirm Location • Nationwide'
                                      : 'Confirm Location • ${_radiusKm.round()} km Radius')
                                  : 'Confirm Exact Location',
                              style: const TextStyle(
                                fontSize: 15.5,
                                fontWeight: FontWeight.w700,
                              ),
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
        ],
      ),
    );
  }
}
