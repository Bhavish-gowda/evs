import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';
import 'package:terron/core/theme/app_theme.dart';
import 'package:terron/core/widgets/terron_widgets.dart';
import 'package:terron/core/state/terron_state.dart';

class FarmRegistrationScreen extends StatefulWidget {
  const FarmRegistrationScreen({super.key});

  @override
  State<FarmRegistrationScreen> createState() => _FarmRegistrationScreenState();
}

class _FarmRegistrationScreenState extends State<FarmRegistrationScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  int _currentStep = 0;
  final int _totalSteps = 3;
  bool _isSubmitting = false;

  // Step 1 - Basic Info
  final _farmNameCtrl = TextEditingController();
  final _ownerNameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  String _selectedCropType = 'Coffee';
  final List<String> _cropTypes = ['Coffee', 'Tea', 'Cocoa', 'Maize', 'Mixed'];

  // Step 2 - Location
  final _countyCtrl = TextEditingController();
  final _subCountyCtrl = TextEditingController();
  final _villageCtrl = TextEditingController();
  final _landRefCtrl = TextEditingController();

  // Step 3 - Documents
  bool _hasTitleDeed = true;
  bool _hasLeaseAgreement = false;
  bool _hasLandCert = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _farmNameCtrl.dispose();
    _ownerNameCtrl.dispose();
    _phoneCtrl.dispose();
    _countyCtrl.dispose();
    _subCountyCtrl.dispose();
    _villageCtrl.dispose();
    _landRefCtrl.dispose();
    super.dispose();
  }

  void _next() {
    if (_currentStep < _totalSteps - 1) {
      setState(() => _currentStep++);
    } else {
      _submit();
    }
  }

  void _submit() async {
    if (_farmNameCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a Farm Name')),
      );
      setState(() => _currentStep = 0);
      return;
    }

    setState(() => _isSubmitting = true);
    await Future.delayed(const Duration(milliseconds: 1400));

    final rand = (DateTime.now().millisecondsSinceEpoch % 9000) + 1000;
    final docs = <String>[];
    if (_hasTitleDeed) docs.add('Title Deed');
    if (_hasLeaseAgreement) docs.add('Lease Agreement');
    if (_hasLandCert) docs.add('Land Certificate');
    if (docs.isEmpty) docs.add('Affidavit');

    final newFarm = Farm(
      id: 'FRM-$rand',
      name: _farmNameCtrl.text.trim(),
      ownerName: _ownerNameCtrl.text.trim().isNotEmpty ? _ownerNameCtrl.text.trim() : 'Registered Owner',
      phone: _phoneCtrl.text.trim().isNotEmpty ? _phoneCtrl.text.trim() : '+254 700 000 000',
      cropType: _selectedCropType,
      county: _countyCtrl.text.trim().isNotEmpty ? _countyCtrl.text.trim() : 'Nyeri',
      subCounty: _subCountyCtrl.text.trim().isNotEmpty ? _subCountyCtrl.text.trim() : 'Tetu',
      village: _villageCtrl.text.trim().isNotEmpty ? _villageCtrl.text.trim() : 'Central Ward',
      landRef: _landRefCtrl.text.trim().isNotEmpty ? _landRefCtrl.text.trim() : 'L.R. $rand/1',
      areaHa: 15.0,
      isVerified: false,
      status: 'pending',
      progress: 0.35,
      polygon: [
        const LatLng(-0.4197, 36.9477),
        const LatLng(-0.4180, 36.9500),
        const LatLng(-0.4220, 36.9520),
        const LatLng(-0.4230, 36.9460),
      ],
      registeredDate: DateTime.now(),
      documents: docs,
    );

    TerronState.instance.addFarm(newFarm);

    if (mounted) {
      setState(() {
        _isSubmitting = false;
        _currentStep = 0;
      });
      _farmNameCtrl.clear();
      _ownerNameCtrl.clear();
      _phoneCtrl.clear();
      _countyCtrl.clear();
      _subCountyCtrl.clear();
      _villageCtrl.clear();
      _landRefCtrl.clear();
      _showSuccessDialog(newFarm);
    }
  }

  void _showSuccessDialog(Farm farm) {
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: TerronColors.darkCard,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: TerronColors.success.withValues(alpha: 0.15),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.check_circle_rounded, color: TerronColors.success, size: 36),
              ),
              const SizedBox(height: 16),
              Text(
                '${farm.name} Registered!',
                textAlign: TextAlign.center,
                style: const TextStyle(color: TerronColors.textPrimary, fontSize: 17, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              const Text(
                'Farm profile is created in TERRON registry. Proceed to capture or refine GPS polygon boundaries.',
                textAlign: TextAlign.center,
                style: TextStyle(color: TerronColors.textSecondary, fontSize: 12),
              ),
              const SizedBox(height: 20),
              TerronButton(
                label: 'Draw GPS Boundary',
                onPressed: () {
                  Navigator.pop(ctx);
                  context.push('/gps-mapping');
                },
                icon: Icons.map_rounded,
              ),
              const SizedBox(height: 10),
              TerronButton(
                label: 'View Farm Directory',
                onPressed: () {
                  Navigator.pop(ctx);
                  setState(() => _tabController.animateTo(0));
                },
                isOutlined: true,
              ),
            ],
          ),
        ),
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
          appBar: AppBar(
            title: const Text('Farms Registry'),
            leading: IconButton(
              icon: const Icon(Icons.arrow_back_ios_new_rounded),
              onPressed: () => context.go('/dashboard'),
            ),
            bottom: TabBar(
              controller: _tabController,
              indicatorColor: TerronColors.mint,
              labelColor: TerronColors.mint,
              unselectedLabelColor: TerronColors.textMuted,
              tabs: [
                Tab(text: 'Farm Directory (${farms.length})'),
                const Tab(text: 'Register New Farm'),
              ],
            ),
          ),
          body: TabBarView(
            controller: _tabController,
            children: [
              _buildDirectoryTab(farms),
              _buildRegisterWizardTab(),
            ],
          ),
        );
      },
    );
  }

  Widget _buildDirectoryTab(List<Farm> farms) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '${farms.length} Registered Farms',
                style: const TextStyle(color: TerronColors.textPrimary, fontSize: 16, fontWeight: FontWeight.w600),
              ),
              TextButton.icon(
                onPressed: () => _tabController.animateTo(1),
                icon: const Icon(Icons.add_rounded, size: 16, color: TerronColors.mint),
                label: const Text('Add New', style: TextStyle(color: TerronColors.mint, fontSize: 13)),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ...farms.map((farm) => Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: _buildDirectoryFarmCard(farm),
          )),
        ],
      ),
    );
  }

  Widget _buildDirectoryFarmCard(Farm farm) {
    final statusColor = farm.status == 'verified'
        ? TerronColors.success
        : farm.status == 'flagged'
            ? TerronColors.danger
            : TerronColors.amber;

    return TerronCard(
      onTap: () => context.push('/farm-detail/${farm.id}'),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: statusColor.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              farm.isVerified ? Icons.verified_rounded : Icons.pending_rounded,
              color: statusColor,
              size: 22,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  farm.name,
                  style: const TextStyle(color: TerronColors.textPrimary, fontSize: 14, fontWeight: FontWeight.w600),
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  '${farm.county} • ${farm.areaHa.toStringAsFixed(1)} ha • ${farm.cropType}',
                  style: const TextStyle(color: TerronColors.textSecondary, fontSize: 12),
                ),
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(3),
                  child: LinearProgressIndicator(
                    value: farm.progress,
                    backgroundColor: TerronColors.darkBorder,
                    valueColor: AlwaysStoppedAnimation(statusColor),
                    minHeight: 4,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          const Icon(Icons.arrow_forward_ios_rounded, size: 14, color: TerronColors.textMuted),
        ],
      ),
    );
  }

  Widget _buildRegisterWizardTab() {
    return Column(
      children: [
        _buildStepIndicator(),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            child: _buildCurrentStep(),
          ),
        ),
        _buildBottomNav(),
      ],
    );
  }

  Widget _buildStepIndicator() {
    final steps = ['Basic Info', 'Location', 'Evidence'];
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: TerronColors.darkBorder)),
      ),
      child: Row(
        children: steps.asMap().entries.map((e) {
          final i = e.key;
          final label = e.value;
          final isDone = i < _currentStep;
          final isActive = i == _currentStep;

          return Expanded(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  width: 24,
                  height: 24,
                  decoration: BoxDecoration(
                    color: isDone
                        ? TerronColors.emerald
                        : isActive
                            ? TerronColors.emerald.withValues(alpha: 0.2)
                            : TerronColors.darkSurface,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: isActive || isDone ? TerronColors.emerald : TerronColors.darkBorder,
                      width: 1.5,
                    ),
                  ),
                  child: Center(
                    child: isDone
                        ? const Icon(Icons.check_rounded, color: Colors.white, size: 13)
                        : Text(
                            '${i + 1}',
                            style: TextStyle(
                              color: isActive ? TerronColors.mint : TerronColors.textMuted,
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                  ),
                ),
                const SizedBox(width: 5),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: isActive ? TerronColors.textPrimary : TerronColors.textMuted,
                      fontSize: 11,
                      fontWeight: isActive ? FontWeight.w600 : FontWeight.normal,
                    ),
                  ),
                ),
                if (i < steps.length - 1)
                  Flexible(
                    child: Container(
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                      height: 1,
                      color: i < _currentStep ? TerronColors.emerald : TerronColors.darkBorder,
                    ),
                  ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildCurrentStep() {
    switch (_currentStep) {
      case 0:
        return _buildBasicInfo();
      case 1:
        return _buildLocation();
      case 2:
        return _buildDocuments();
      default:
        return const SizedBox();
    }
  }

  Widget _buildBasicInfo() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Basic Farm Details', style: TextStyle(color: TerronColors.textPrimary, fontSize: 16, fontWeight: FontWeight.w700)),
        const SizedBox(height: 4),
        const Text('Enter primary operational identifiers', style: TextStyle(color: TerronColors.textSecondary, fontSize: 12)),
        const SizedBox(height: 20),
        TerronTextField(label: 'Farm Name', hint: 'e.g. Nyeri Highlands Plot A', controller: _farmNameCtrl,
            prefixIcon: const Icon(Icons.agriculture_rounded, color: TerronColors.textMuted, size: 18)),
        const SizedBox(height: 14),
        TerronTextField(label: 'Owner / Operator Full Name', hint: 'e.g. Samuel Mwangi', controller: _ownerNameCtrl,
            prefixIcon: const Icon(Icons.person_outline, color: TerronColors.textMuted, size: 18)),
        const SizedBox(height: 14),
        TerronTextField(label: 'Phone Contact', hint: '+254 7XX XXX XXX', controller: _phoneCtrl,
            keyboardType: TextInputType.phone,
            prefixIcon: const Icon(Icons.phone_outlined, color: TerronColors.textMuted, size: 18)),
        const SizedBox(height: 18),
        const Text('Primary Commodity', style: TextStyle(color: TerronColors.textSecondary, fontSize: 12, fontWeight: FontWeight.w500)),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: _cropTypes.map((crop) {
            final isSelected = _selectedCropType == crop;
            return GestureDetector(
              onTap: () => setState(() => _selectedCropType = crop),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(
                  color: isSelected ? TerronColors.emerald.withValues(alpha: 0.15) : TerronColors.darkSurface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: isSelected ? TerronColors.emerald : TerronColors.darkBorder),
                ),
                child: Text(
                  crop,
                  style: TextStyle(color: isSelected ? TerronColors.mint : TerronColors.textSecondary, fontSize: 12, fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal),
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildLocation() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Administrative Location', style: TextStyle(color: TerronColors.textPrimary, fontSize: 16, fontWeight: FontWeight.w700)),
        const SizedBox(height: 4),
        const Text('National cadastral and administrative boundaries', style: TextStyle(color: TerronColors.textSecondary, fontSize: 12)),
        const SizedBox(height: 20),
        TerronTextField(label: 'County', hint: 'e.g. Nyeri', controller: _countyCtrl,
            prefixIcon: const Icon(Icons.location_city_rounded, color: TerronColors.textMuted, size: 18)),
        const SizedBox(height: 14),
        TerronTextField(label: 'Sub-County / Division', hint: 'e.g. Tetu', controller: _subCountyCtrl,
            prefixIcon: const Icon(Icons.domain_rounded, color: TerronColors.textMuted, size: 18)),
        const SizedBox(height: 14),
        TerronTextField(label: 'Village / Ward', hint: 'e.g. Karogoto', controller: _villageCtrl,
            prefixIcon: const Icon(Icons.home_rounded, color: TerronColors.textMuted, size: 18)),
        const SizedBox(height: 14),
        TerronTextField(label: 'Land Reference / Parcel Number', hint: 'e.g. L.R. 8920/14', controller: _landRefCtrl,
            prefixIcon: const Icon(Icons.numbers_rounded, color: TerronColors.textMuted, size: 18)),
      ],
    );
  }

  Widget _buildDocuments() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Tenure & Evidence Documents', style: TextStyle(color: TerronColors.textPrimary, fontSize: 16, fontWeight: FontWeight.w700)),
        const SizedBox(height: 4),
        const Text('Attach proof of legitimate land tenure', style: TextStyle(color: TerronColors.textSecondary, fontSize: 12)),
        const SizedBox(height: 20),
        _docCheckItem('Title Deed', 'Official freehold/leasehold ownership title', Icons.article_rounded, _hasTitleDeed, (v) => setState(() => _hasTitleDeed = v!)),
        const SizedBox(height: 10),
        _docCheckItem('Lease Agreement', 'Valid notarized lease contract', Icons.handshake_rounded, _hasLeaseAgreement, (v) => setState(() => _hasLeaseAgreement = v!)),
        const SizedBox(height: 10),
        _docCheckItem('Customary Certificate', 'Local administration allotment proof', Icons.verified_rounded, _hasLandCert, (v) => setState(() => _hasLandCert = v!)),
      ],
    );
  }

  Widget _docCheckItem(String title, String subtitle, IconData icon, bool value, ValueChanged<bool?> onChanged) {
    return TerronCard(
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: value ? TerronColors.emerald.withValues(alpha: 0.15) : TerronColors.darkSurface,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, color: value ? TerronColors.mint : TerronColors.textMuted, size: 18),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(color: TerronColors.textPrimary, fontSize: 13, fontWeight: FontWeight.w600)),
                Text(subtitle, style: const TextStyle(color: TerronColors.textSecondary, fontSize: 11)),
              ],
            ),
          ),
          Checkbox(
            value: value,
            onChanged: onChanged,
            activeColor: TerronColors.emerald,
            side: const BorderSide(color: TerronColors.darkBorder, width: 1.5),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomNav() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: TerronColors.darkBorder)),
      ),
      child: Row(
        children: [
          if (_currentStep > 0) ...[
            Expanded(
              flex: 1,
              child: TerronButton(
                label: 'Back',
                onPressed: () => setState(() => _currentStep--),
                isOutlined: true,
              ),
            ),
            const SizedBox(width: 12),
          ],
          Expanded(
            flex: 2,
            child: TerronButton(
              label: _currentStep == _totalSteps - 1 ? 'Register Farm' : 'Next Step',
              onPressed: _next,
              isLoading: _isSubmitting,
              icon: _currentStep == _totalSteps - 1 ? Icons.check_rounded : Icons.arrow_forward_rounded,
            ),
          ),
        ],
      ),
    );
  }
}
