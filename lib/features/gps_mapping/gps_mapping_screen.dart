import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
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

class _GpsMappingScreenState extends State<GpsMappingScreen> {
  final MapController _mapController = MapController();
  final List<LatLng> _polygonPoints = [];
  bool _isDrawing = false;
  double _calculatedArea = 0.0;
  String? _selectedFarmId;
  bool _isSatellite = false;
  bool _isLocating = false;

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
    setState(() {
      _polygonPoints.clear();
      _polygonPoints.addAll(farm.polygon);
      _calculatedArea = farm.areaHa > 0 ? farm.areaHa : _calculateArea(_polygonPoints);
      _isDrawing = false;
    });
    if (farm.polygon.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _mapController.move(farm.polygon.first, 15);
      });
    }
  }

  @override
  void dispose() {
    _mapController.dispose();
    super.dispose();
  }

  void _onMapTap(TapPosition tapPosition, LatLng latlng) {
    if (!_isDrawing) return;
    setState(() {
      _polygonPoints.add(latlng);
      _calculatedArea = _calculateArea(_polygonPoints);
    });
  }

  double _calculateArea(List<LatLng> points) {
    if (points.length < 3) return 0;
    double area = 0;
    for (int i = 0; i < points.length; i++) {
      final j = (i + 1) % points.length;
      area += points[i].longitude * points[j].latitude;
      area -= points[j].longitude * points[i].latitude;
    }
    return (area.abs() / 2) * 111320 * 111320 / 10000; // hectares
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
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.whileInUse || permission == LocationPermission.always) {
        final pos = await Geolocator.getCurrentPosition(
          locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.high,
            timeLimit: Duration(seconds: 5),
          ),
        );
        final userLoc = LatLng(pos.latitude, pos.longitude);
        _mapController.move(userLoc, 16);
      } else {
        _mapController.move(_defaultCenter, 15);
      }
    } catch (_) {
      _mapController.move(_defaultCenter, 15);
    } finally {
      if (mounted) setState(() => _isLocating = false);
    }
  }

  void _savePolygonToFarm() {
    if (_selectedFarmId == null || _polygonPoints.length < 3) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a farm and add at least 3 polygon points.')),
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
        content: Text('✅ Boundary saved! Area: ${_calculatedArea.toStringAsFixed(2)} ha recorded.'),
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
              FlutterMap(
                mapController: _mapController,
                options: MapOptions(
                  initialCenter: _polygonPoints.isNotEmpty ? _polygonPoints.first : _defaultCenter,
                  initialZoom: 14.5,
                  onTap: _onMapTap,
                ),
                children: [
                  TileLayer(
                    urlTemplate: _isSatellite
                        ? 'https://server.arcgisonline.com/ArcGIS/rest/services/World_Imagery/MapServer/tile/{z}/{y}/{x}'
                        : 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                    userAgentPackageName: 'com.terron.app',
                  ),
                  // Polygon
                  if (_polygonPoints.length >= 3)
                    PolygonLayer(
                      polygons: [
                        Polygon(
                          points: _polygonPoints,
                          color: TerronColors.emerald.withValues(alpha: 0.35),
                          borderColor: TerronColors.mint,
                          borderStrokeWidth: 2.5,
                        ),
                      ],
                    ),
                  // Markers
                  MarkerLayer(
                    markers: _polygonPoints.asMap().entries.map((e) {
                      final i = e.key;
                      final pt = e.value;
                      return Marker(
                        point: pt,
                        width: 24,
                        height: 24,
                        child: Container(
                          decoration: BoxDecoration(
                            color: TerronColors.mint,
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 2),
                            boxShadow: [
                              BoxShadow(color: TerronColors.emerald.withValues(alpha: 0.5), blurRadius: 6),
                            ],
                          ),
                          child: Center(
                            child: Text(
                              '${i + 1}',
                              style: const TextStyle(color: Colors.black, fontSize: 10, fontWeight: FontWeight.bold),
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ),

              // Top Bar with Farm Dropdown
              SafeArea(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: TerronColors.darkCard.withValues(alpha: 0.95),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: TerronColors.darkBorder),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.agriculture_rounded, color: TerronColors.mint, size: 18),
                            const SizedBox(width: 8),
                            Expanded(
                              child: DropdownButtonHideUnderline(
                                child: DropdownButton<String>(
                                  value: _selectedFarmId,
                                  isExpanded: true,
                                  dropdownColor: TerronColors.darkCard,
                                  hint: const Text('Select Farm to Map', style: TextStyle(color: TerronColors.textSecondary, fontSize: 13)),
                                  style: const TextStyle(color: TerronColors.textPrimary, fontSize: 13, fontWeight: FontWeight.w600),
                                  items: farms.map((f) {
                                    return DropdownMenuItem(
                                      value: f.id,
                                      child: Text('${f.name} (${f.county})', overflow: TextOverflow.ellipsis),
                                    );
                                  }).toList(),
                                  onChanged: (val) {
                                    if (val != null) {
                                      setState(() => _selectedFarmId = val);
                                      final farm = TerronState.instance.getFarmById(val);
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
                                label: '${_calculatedArea.toStringAsFixed(2)} ha',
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
              Positioned(
                right: 16,
                top: MediaQuery.of(context).padding.top + 70,
                child: Column(
                  children: [
                    _mapFab(
                      Icons.layers_rounded,
                      () => setState(() => _isSatellite = !_isSatellite),
                      isActive: _isSatellite,
                      tooltip: 'Toggle Satellite Layer',
                    ),
                    const SizedBox(height: 8),
                    _mapFab(
                      Icons.add,
                      () => _mapController.move(_mapController.camera.center, _mapController.camera.zoom + 1),
                      tooltip: 'Zoom In',
                    ),
                    const SizedBox(height: 8),
                    _mapFab(
                      Icons.remove,
                      () => _mapController.move(_mapController.camera.center, _mapController.camera.zoom - 1),
                      tooltip: 'Zoom Out',
                    ),
                    const SizedBox(height: 8),
                    _mapFab(
                      _isLocating ? Icons.hourglass_top_rounded : Icons.my_location_rounded,
                      _getCurrentLocation,
                      tooltip: 'Find My Location',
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
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
                    border: const Border(top: BorderSide(color: TerronColors.darkBorder)),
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
                              color: _isDrawing ? TerronColors.mint : TerronColors.textMuted,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              _isDrawing
                                  ? 'Tap map to place polygon boundary points'
                                  : (_polygonPoints.length >= 3 ? 'Polygon complete. Save to farm.' : 'Tap "Draw Boundary" to begin'),
                              style: const TextStyle(color: TerronColors.textSecondary, fontSize: 12),
                            ),
                          ),
                          if (_polygonPoints.isNotEmpty)
                            TextButton.icon(
                              onPressed: _clearPolygon,
                              icon: const Icon(Icons.clear_rounded, size: 14),
                              label: const Text('Clear', style: TextStyle(fontSize: 12)),
                              style: TextButton.styleFrom(foregroundColor: TerronColors.danger, padding: EdgeInsets.zero),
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
                              style: const TextStyle(color: TerronColors.mint, fontSize: 12, fontWeight: FontWeight.w600),
                            ),
                            const Text(
                              'EUDR Geofenced',
                              style: TextStyle(color: TerronColors.cyan, fontSize: 11, fontWeight: FontWeight.w500),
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
                              label: _isDrawing ? 'Done Drawing' : 'Draw Boundary',
                              onPressed: () => setState(() => _isDrawing = !_isDrawing),
                              isOutlined: _isDrawing,
                              icon: _isDrawing ? Icons.check_circle_outline_rounded : Icons.edit_location_alt_rounded,
                              color: _isDrawing ? TerronColors.cyan : TerronColors.emerald,
                            ),
                          ),
                          if (_polygonPoints.length >= 3) ...[
                            const SizedBox(width: 10),
                            Expanded(
                              child: TerronButton(
                                label: 'Save to Farm',
                                onPressed: _savePolygonToFarm,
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

  Widget _mapFab(IconData icon, VoidCallback onTap, {bool isActive = false, String? tooltip}) {
    return Tooltip(
      message: tooltip ?? '',
      child: Material(
        color: isActive ? TerronColors.mint : TerronColors.darkCard.withValues(alpha: 0.95),
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(10),
          child: Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: isActive ? TerronColors.mint : TerronColors.darkBorder),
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
