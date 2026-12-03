import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart' as maps;
import 'package:latlong2/latlong.dart';
import 'package:geolocator/geolocator.dart';
import 'package:terron/core/theme/app_theme.dart';
import 'package:terron/core/widgets/terron_widgets.dart';
import 'package:terron/core/state/terron_state.dart';

class GpsMappingScreen extends StatefulWidget {
  const GpsMappingScreen({super.key});

  @override
  State<GpsMappingScreen> createState() => _GpsMappingScreenState();
}

class _LocationException implements Exception {
  final String message;
  const _LocationException(this.message);
}

class _GpsMappingScreenState extends State<GpsMappingScreen> {
  static const _googleMapsConfigured = bool.fromEnvironment(
    'GOOGLE_MAPS_CONFIGURED',
  );
  maps.GoogleMapController? _mapController;
  final List<LatLng> _polygonPoints = [];
  StreamSubscription<Position>? _positionSubscription;
  LatLng? _currentLocation;
  double? _locationAccuracyMeters;
  bool _isDrawing = false;
  double _calculatedArea = 0.0;
  String? _selectedFarmId;
  bool _isSatellite = false;
  bool _isLocating = false;
  bool _isTracking = false;

  // Demo center — Nyeri, Kenya
  static const LatLng _defaultCenter = LatLng(-0.4197, 36.9477);

  @override
  void initState() {
    super.initState();
    final farms = TerronState.instance.farms;
    if (farms.isNotEmpty) {
      _selectedFarmId = farms.first.id;
      _loadFarmPolygon(farms.first);
    }
  }

  void _loadFarmPolygon(Farm farm) {
    _positionSubscription?.cancel();
    _isTracking = false;
    setState(() {
      _polygonPoints.clear();
      _polygonPoints.addAll(farm.polygon);
      _calculatedArea = farm.areaHa > 0
          ? farm.areaHa
          : _calculateArea(_polygonPoints);
      _isDrawing = false;
    });
    if (farm.polygon.isNotEmpty) {
      _moveCamera(farm.polygon.first, 15);
    }
  }

  @override
  void dispose() {
    _positionSubscription?.cancel();
    _mapController?.dispose();
    super.dispose();
  }

  void _onMapTap(maps.LatLng point) {
    if (!_isDrawing) return;
    final latlng = LatLng(point.latitude, point.longitude);
    setState(() {
      _polygonPoints.add(latlng);
      _calculatedArea = _calculateArea(_polygonPoints);
    });
  }

  double _calculateArea(List<LatLng> points) {
    if (points.length < 3) return 0;
    const earthRadiusMeters = 6371008.8;
    double areaAccumulator = 0;
    for (int i = 0; i < points.length; i++) {
      final j = (i + 1) % points.length;
      final latitudeA = points[i].latitude * (math.pi / 180);
      final latitudeB = points[j].latitude * (math.pi / 180);
      final longitudeDelta =
          (points[j].longitude - points[i].longitude) * (math.pi / 180);
      areaAccumulator +=
          longitudeDelta * (2 + math.sin(latitudeA) + math.sin(latitudeB));
    }
    return (areaAccumulator.abs() * earthRadiusMeters * earthRadiusMeters / 2) /
        10000;
  }

  void _clearPolygon() => setState(() {
    _polygonPoints.clear();
    _calculatedArea = 0;
  });

  void _undoLastPoint() {
    if (_polygonPoints.isNotEmpty) {
      setState(() {
        _polygonPoints.removeLast();
        _calculatedArea = _calculateArea(_polygonPoints);
      });
    }
  }

  Future<void> _getCurrentLocation() async {
    setState(() => _isLocating = true);
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        throw const _LocationException(
          'Turn on device location services and try again.',
        );
      }
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission != LocationPermission.whileInUse &&
          permission != LocationPermission.always) {
        if (permission == LocationPermission.deniedForever) {
          throw const _LocationException(
            'Location access is blocked. Enable it in your device settings.',
          );
        }
        throw const _LocationException('Location permission was not granted.');
      }

      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.best,
          timeLimit: Duration(seconds: 15),
        ),
      );
      final userLoc = LatLng(pos.latitude, pos.longitude);
      if (mounted) {
        setState(() {
          _currentLocation = userLoc;
          _locationAccuracyMeters = pos.accuracy;
        });
      }
      _moveCamera(userLoc, 17);
    } on _LocationException catch (error) {
      _showLocationMessage(error.message);
    } catch (error) {
      _showLocationMessage(
        'Could not get a GPS fix. Move outdoors and try again.',
      );
    } finally {
      if (mounted) setState(() => _isLocating = false);
    }
  }

  Future<void> _toggleLiveTracking() async {
    if (_isTracking) {
      await _positionSubscription?.cancel();
      _positionSubscription = null;
      if (mounted) setState(() => _isTracking = false);
      return;
    }
    await _getCurrentLocation();
    if (!mounted || _currentLocation == null) return;
    setState(() => _isTracking = true);
    _positionSubscription =
        Geolocator.getPositionStream(
          locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.bestForNavigation,
            distanceFilter: 3,
          ),
        ).listen(
          (position) {
            final point = LatLng(position.latitude, position.longitude);
            if (!mounted) return;
            setState(() {
              _currentLocation = point;
              _locationAccuracyMeters = position.accuracy;
            });
            _moveCamera(point, 18);
            final lastPoint = _polygonPoints.isEmpty
                ? null
                : _polygonPoints.last;
            final movedEnough =
                lastPoint == null ||
                const Distance().as(LengthUnit.Meter, lastPoint, point) >= 3;
            if (_isDrawing && position.accuracy <= 15 && movedEnough) {
              setState(() {
                _polygonPoints.add(point);
                _calculatedArea = _calculateArea(_polygonPoints);
              });
            }
          },
          onError: (_) {
            if (mounted) {
              setState(() => _isTracking = false);
              _showLocationMessage(
                'Live GPS tracking stopped. Check location access and signal.',
              );
            }
          },
        );
  }

  void _moveCamera(LatLng point, double zoom) {
    final controller = _mapController;
    if (controller == null) return;
    controller.animateCamera(
      maps.CameraUpdate.newCameraPosition(
        maps.CameraPosition(
          target: maps.LatLng(point.latitude, point.longitude),
          zoom: zoom,
        ),
      ),
    );
  }

  void _showLocationMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  void _savePolygonToFarm() {
    if (_selectedFarmId == null || _polygonPoints.length < 3) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Please select a farm and add at least 3 polygon points.',
          ),
        ),
      );
      return;
    }

    TerronState.instance.updateFarmBoundary(
      _selectedFarmId!,
      List.from(_polygonPoints),
      _calculatedArea,
    );

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          '✅ Boundary saved! Area: ${_calculatedArea.toStringAsFixed(2)} ha recorded.',
        ),
        backgroundColor: TerronColors.emerald,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: TerronState.instance,
      builder: (context, _) {
        final farms = TerronState.instance.farms;

        return Scaffold(
          backgroundColor: TerronColors.darkBg,
          body: Stack(
            children: [
              // Map Layer
              if (_googleMapsConfigured)
                maps.GoogleMap(
                  initialCameraPosition: maps.CameraPosition(
                    target: maps.LatLng(
                      (_polygonPoints.isNotEmpty
                              ? _polygonPoints.first
                              : _defaultCenter)
                          .latitude,
                      (_polygonPoints.isNotEmpty
                              ? _polygonPoints.first
                              : _defaultCenter)
                          .longitude,
                    ),
                    zoom: 14.5,
                  ),
                  onMapCreated: (controller) => _mapController = controller,
                  onTap: _onMapTap,
                  mapType: _isSatellite
                      ? maps.MapType.satellite
                      : maps.MapType.normal,
                  compassEnabled: true,
                  zoomControlsEnabled: false,
                  myLocationButtonEnabled: false,
                  myLocationEnabled: false,
                  polygons: _polygonPoints.length >= 3
                      ? {
                          maps.Polygon(
                            polygonId: const maps.PolygonId('farm-boundary'),
                            points: _polygonPoints
                                .map(
                                  (point) => maps.LatLng(
                                    point.latitude,
                                    point.longitude,
                                  ),
                                )
                                .toList(),
                            fillColor: TerronColors.emerald.withValues(
                              alpha: 0.35,
                            ),
                            strokeColor: TerronColors.mint,
                            strokeWidth: 3,
                          ),
                        }
                      : const <maps.Polygon>{},
                  markers: {
                    ..._polygonPoints.asMap().entries.map(
                      (entry) => maps.Marker(
                        markerId: maps.MarkerId('vertex-${entry.key}'),
                        position: maps.LatLng(
                          entry.value.latitude,
                          entry.value.longitude,
                        ),
                        icon: maps.BitmapDescriptor.defaultMarkerWithHue(
                          maps.BitmapDescriptor.hueGreen,
                        ),
                        infoWindow: maps.InfoWindow(
                          title: 'Boundary point ${entry.key + 1}',
                        ),
                      ),
                    ),
                    if (_currentLocation != null)
                      maps.Marker(
                        markerId: const maps.MarkerId('current-location'),
                        position: maps.LatLng(
                          _currentLocation!.latitude,
                          _currentLocation!.longitude,
                        ),
                        icon: maps.BitmapDescriptor.defaultMarkerWithHue(
                          maps.BitmapDescriptor.hueAzure,
                        ),
                        infoWindow: const maps.InfoWindow(
                          title: 'Current device location',
                        ),
                        zIndexInt: 2,
                      ),
                  },
                  circles:
                      _currentLocation != null &&
                          _locationAccuracyMeters != null
                      ? {
                          maps.Circle(
                            circleId: const maps.CircleId('location-accuracy'),
                            center: maps.LatLng(
                              _currentLocation!.latitude,
                              _currentLocation!.longitude,
                            ),
                            radius: _locationAccuracyMeters!,
                            fillColor: Colors.blue.withValues(alpha: 0.12),
                            strokeColor: Colors.blue.withValues(alpha: 0.45),
                            strokeWidth: 1,
                          ),
                        }
                      : const <maps.Circle>{},
                )
              else
                _mapsSetupNotice(),

              // Top Bar with Farm Dropdown
              SafeArea(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: TerronColors.darkCard.withValues(alpha: 0.95),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: TerronColors.darkBorder),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.agriculture_rounded,
                              color: TerronColors.mint,
                              size: 18,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: DropdownButtonHideUnderline(
                                child: DropdownButton<String>(
                                  value: _selectedFarmId,
                                  isExpanded: true,
                                  dropdownColor: TerronColors.darkCard,
                                  hint: const Text(
                                    'Select Farm to Map',
                                    style: TextStyle(
                                      color: TerronColors.textSecondary,
                                      fontSize: 13,
                                    ),
                                  ),
                                  style: const TextStyle(
                                    color: TerronColors.textPrimary,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                  ),
                                  items: farms.map((f) {
                                    return DropdownMenuItem(
                                      value: f.id,
                                      child: Text(
                                        '${f.name} (${f.county})',
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    );
                                  }).toList(),
                                  onChanged: (val) {
                                    if (val != null) {
                                      setState(() => _selectedFarmId = val);
                                      final farm = TerronState.instance
                                          .getFarmById(val);
                                      if (farm != null) {
                                        _loadFarmPolygon(farm);
                                      }
                                    }
                                  },
                                ),
                              ),
                            ),
                            if (_calculatedArea > 0)
                              TerronBadge(
                                label:
                                    '${_calculatedArea.toStringAsFixed(2)} ha',
                                color: TerronColors.mint,
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // Right Floating Controls (Zoom, Layers, Location)
              if (_googleMapsConfigured)
                Positioned(
                  right: 16,
                  top: MediaQuery.of(context).padding.top + 70,
                  child: Column(
                    children: [
                      _mapFab(
                        Icons.layers_rounded,
                        () => setState(() => _isSatellite = !_isSatellite),
                        isActive: _isSatellite,
                        tooltip: 'Toggle Google Maps satellite view',
                      ),
                      const SizedBox(height: 8),
                      _mapFab(Icons.add, () => _zoomBy(1), tooltip: 'Zoom In'),
                      const SizedBox(height: 8),
                      _mapFab(
                        Icons.remove,
                        () => _zoomBy(-1),
                        tooltip: 'Zoom Out',
                      ),
                      const SizedBox(height: 8),
                      _mapFab(
                        _isLocating
                            ? Icons.hourglass_top_rounded
                            : Icons.my_location_rounded,
                        _getCurrentLocation,
                        tooltip: 'Center on my current location',
                      ),
                      const SizedBox(height: 8),
                      _mapFab(
                        _isTracking
                            ? Icons.gps_off_rounded
                            : Icons.gps_fixed_rounded,
                        _toggleLiveTracking,
                        isActive: _isTracking,
                        tooltip: _isTracking
                            ? 'Stop live GPS tracking'
                            : 'Start live GPS tracking',
                      ),
                      if (_polygonPoints.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        _mapFab(
                          Icons.undo_rounded,
                          _undoLastPoint,
                          tooltip: 'Undo Last Point',
                        ),
                      ],
                    ],
                  ),
                ),

              // Bottom Control Panel
              Positioned(
                bottom: 0,
                left: 0,
                right: 0,
                child: Container(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 20),
                  decoration: BoxDecoration(
                    color: TerronColors.darkCard.withValues(alpha: 0.98),
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(20),
                    ),
                    border: const Border(
                      top: BorderSide(color: TerronColors.darkBorder),
                    ),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Status and stats
                      Row(
                        children: [
                          Container(
                            width: 10,
                            height: 10,
                            decoration: BoxDecoration(
                              color: _isDrawing
                                  ? TerronColors.mint
                                  : TerronColors.textMuted,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              !_googleMapsConfigured
                                  ? 'Configure Google Maps to use live mapping'
                                  : _isTracking &&
                                        (_locationAccuracyMeters ?? 999) > 15
                                  ? 'GPS accuracy is low; walking boundary points are paused'
                                  : _isTracking
                                  ? 'Live GPS active${_locationAccuracyMeters == null ? '' : ' • ±${_locationAccuracyMeters!.round()} m'}'
                                  : _isDrawing
                                  ? 'Tap map to place polygon boundary points'
                                  : (_polygonPoints.length >= 3
                                        ? 'Polygon complete. Save to farm.'
                                        : 'Tap "Draw Boundary" to begin'),
                              style: const TextStyle(
                                color: TerronColors.textSecondary,
                                fontSize: 12,
                              ),
                            ),
                          ),
                          if (_polygonPoints.isNotEmpty)
                            TextButton.icon(
                              onPressed: _clearPolygon,
                              icon: const Icon(Icons.clear_rounded, size: 14),
                              label: const Text(
                                'Clear',
                                style: TextStyle(fontSize: 12),
                              ),
                              style: TextButton.styleFrom(
                                foregroundColor: TerronColors.danger,
                                padding: EdgeInsets.zero,
                              ),
                            ),
                        ],
                      ),
                      if (_polygonPoints.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              '${_polygonPoints.length} Vertices • ${_calculatedArea.toStringAsFixed(2)} ha (${(_calculatedArea * 2.471).toStringAsFixed(1)} acres)',
                              style: const TextStyle(
                                color: TerronColors.mint,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const Text(
                              'Boundary draft',
                              style: TextStyle(
                                color: TerronColors.cyan,
                                fontSize: 11,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ],
                      const SizedBox(height: 12),

                      // Action buttons
                      Row(
                        children: [
                          Expanded(
                            child: TerronButton(
                              label: _isDrawing
                                  ? 'Done Drawing'
                                  : 'Draw Boundary',
                              onPressed: _googleMapsConfigured
                                  ? () =>
                                        setState(() => _isDrawing = !_isDrawing)
                                  : null,
                              isOutlined: _isDrawing,
                              icon: _isDrawing
                                  ? Icons.check_circle_outline_rounded
                                  : Icons.edit_location_alt_rounded,
                              color: _isDrawing
                                  ? TerronColors.cyan
                                  : TerronColors.emerald,
                            ),
                          ),
                          if (_polygonPoints.length >= 3) ...[
                            const SizedBox(width: 10),
                            Expanded(
                              child: TerronButton(
                                label: 'Save to Farm',
                                onPressed: _googleMapsConfigured
                                    ? _savePolygonToFarm
                                    : null,
                                icon: Icons.save_rounded,
                                color: TerronColors.mint,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _zoomBy(double amount) async {
    final controller = _mapController;
    if (controller == null) return;
    final zoom = await controller.getZoomLevel();
    await controller.animateCamera(
      maps.CameraUpdate.zoomTo((zoom + amount).clamp(2, 21)),
    );
  }

  Widget _mapsSetupNotice() {
    return Container(
      color: TerronColors.darkBg,
      alignment: Alignment.center,
      padding: const EdgeInsets.all(24),
      child: TerronCard(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.map_outlined, color: TerronColors.mint, size: 42),
            const SizedBox(height: 12),
            const Text(
              'Google Maps setup required',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: TerronColors.textPrimary,
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Add restricted Maps SDK keys for your platform, then launch with --dart-define=GOOGLE_MAPS_CONFIGURED=true. Setup steps are in README.md.',
              textAlign: TextAlign.center,
              style: TextStyle(color: TerronColors.textSecondary, fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }

  Widget _mapFab(
    IconData icon,
    VoidCallback onTap, {
    bool isActive = false,
    String? tooltip,
  }) {
    return Tooltip(
      message: tooltip ?? '',
      child: Material(
        color: isActive
            ? TerronColors.mint
            : TerronColors.darkCard.withValues(alpha: 0.95),
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(10),
          child: Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: isActive ? TerronColors.mint : TerronColors.darkBorder,
              ),
            ),
            child: Icon(
              icon,
              color: isActive ? Colors.black : TerronColors.textPrimary,
              size: 18,
            ),
          ),
        ),
      ),
    );
  }
}
