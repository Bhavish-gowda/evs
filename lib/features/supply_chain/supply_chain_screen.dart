import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:terron/core/theme/app_theme.dart';
import 'package:terron/core/widgets/terron_widgets.dart';
import 'package:terron/core/state/terron_state.dart';

class SupplyChainScreen extends StatefulWidget {
  const SupplyChainScreen({super.key});

  @override
  State<SupplyChainScreen> createState() => _SupplyChainScreenState();
}

class _SupplyChainScreenState extends State<SupplyChainScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  void _showNewBatchModal() {
    final state = TerronState.instance;
    if (state.farms.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please register a farm first!')),
      );
      return;
    }

    String selectedFarmId = state.farms.first.id;
    final qtyCtrl = TextEditingController(text: '2500');
    final cropCtrl = TextEditingController(text: '${state.farms.first.cropType} Grade AA');

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: TerronColors.darkCard,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            final farm = state.getFarmById(selectedFarmId) ?? state.farms.first;
            return Padding(
              padding: EdgeInsets.only(
                left: 20,
                right: 20,
                top: 20,
                bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: TerronColors.darkBorder,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        const Icon(Icons.qr_code_2_rounded, color: TerronColors.mint, size: 22),
                        const SizedBox(width: 8),
                        const Text(
                          'Create Traceability Batch',
                          style: TextStyle(
                            color: TerronColors.textPrimary,
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Issue EUDR-compliant batch with custody passport',
                      style: TextStyle(color: TerronColors.textSecondary, fontSize: 12),
                    ),
                    const Divider(height: 24, color: TerronColors.darkBorder),
                    const Text('Origin Farm', style: TextStyle(color: TerronColors.textSecondary, fontSize: 12)),
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      decoration: BoxDecoration(
                        color: TerronColors.darkSurface,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: TerronColors.darkBorder),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          value: selectedFarmId,
                          isExpanded: true,
                          dropdownColor: TerronColors.darkSurface,
                          style: const TextStyle(color: TerronColors.textPrimary, fontSize: 13),
                          items: state.farms.map((f) {
                            return DropdownMenuItem(
                              value: f.id,
                              child: Text('${f.name} (${f.county})'),
                            );
                          }).toList(),
                          onChanged: (val) {
                            if (val != null) {
                              setModalState(() {
                                selectedFarmId = val;
                                final newFarm = state.getFarmById(val);
                                if (newFarm != null) {
                                  cropCtrl.text = '${newFarm.cropType} Grade AA';
                                }
                              });
                            }
                          },
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    TerronTextField(
                      label: 'Commodity & Spec',
                      hint: 'e.g. Washed Arabica Coffee AA',
                      controller: cropCtrl,
                      prefixIcon: const Icon(Icons.eco_rounded, color: TerronColors.textMuted, size: 18),
                    ),
                    const SizedBox(height: 14),
                    TerronTextField(
                      label: 'Harvest Quantity (kg)',
                      hint: 'e.g. 2500',
                      controller: qtyCtrl,
                      keyboardType: TextInputType.number,
                      prefixIcon: const Icon(Icons.scale_rounded, color: TerronColors.textMuted, size: 18),
                    ),
                    const SizedBox(height: 20),
                    TerronButton(
                      label: 'Generate Batch & Issue Pass',
                      icon: Icons.check_circle_rounded,
                      onPressed: () {
                        final qty = double.tryParse(qtyCtrl.text) ?? 2000.0;
                        final rand = (DateTime.now().millisecondsSinceEpoch % 9000) + 1000;
                        final batchCode = 'TRN-2024-${farm.cropType.substring(0, 3).toUpperCase()}-$rand';
                        final ddsRef = 'DDS-EUDR-KE-2024-00$rand';

                        final newBatch = SupplyChainBatch(
                          id: 'BAT-$rand',
                          batchCode: batchCode,
                          farmId: farm.id,
                          farmName: farm.name,
                          cropType: cropCtrl.text,
                          quantityKg: qty,
                          harvestDate: DateTime.now(),
                          currentStepIndex: 0,
                          ddsReference: ddsRef,
                          checkpoints: [
                            CustodyCheckpoint(
                              title: 'Farm Harvest & Tagging',
                              location: '${farm.village}, ${farm.county}',
                              timestamp: DateTime.now(),
                              custodian: '${farm.ownerName} (Origin Farmer)',
                              isCompleted: true,
                              notes: 'Geolocated harvest batch registered in TERRON',
                            ),
                            CustodyCheckpoint(
                              title: 'Cooperative Aggregation',
                              location: '${farm.county} Farmers Co-op Station',
                              timestamp: DateTime.now().add(const Duration(days: 2)),
                              custodian: 'Pending Aggregator',
                              isCompleted: false,
                            ),
                            CustodyCheckpoint(
                              title: 'Dry Mill & Quality Grading',
                              location: 'Central Kenya Mills',
                              timestamp: DateTime.now().add(const Duration(days: 7)),
                              custodian: 'Pending Mill Lead',
                              isCompleted: false,
                            ),
                            CustodyCheckpoint(
                              title: 'Export Consolidation & DDS Filing',
                              location: 'Mombasa Port CFS',
                              timestamp: DateTime.now().add(const Duration(days: 14)),
                              custodian: 'Pending Freight Agent',
                              isCompleted: false,
                            ),
                            CustodyCheckpoint(
                              title: 'EU Port Customs Clearance',
                              location: 'Port of Rotterdam',
                              timestamp: DateTime.now().add(const Duration(days: 35)),
                              custodian: 'Pending EU Inspector',
                              isCompleted: false,
                            ),
                          ],
                        );

                        state.addBatch(newBatch);
                        Navigator.pop(ctx);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('✅ Batch $batchCode successfully created!')),
                        );
                      },
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _showQrModal(SupplyChainBatch batch) {
    showModalBottomSheet(
      context: context,
      backgroundColor: TerronColors.darkCard,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return Padding(
          padding: const EdgeInsets.all(24),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: TerronColors.darkBorder,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    children: [
                      const Icon(Icons.qr_code_2_rounded, size: 140, color: Colors.black),
                      const SizedBox(height: 8),
                      Text(
                        batch.batchCode,
                        style: const TextStyle(
                          color: Colors.black87,
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                          letterSpacing: 1.2,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'EUDR Due Diligence Passport',
                  style: const TextStyle(color: TerronColors.textPrimary, fontSize: 16, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 4),
                Text(
                  'DDS Ref: ${batch.ddsReference}',
                  style: const TextStyle(color: TerronColors.mint, fontSize: 12, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: TerronColors.darkSurface,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: TerronColors.darkBorder),
                  ),
                  child: Column(
                    children: [
                      _rowInfo('Origin Farm', batch.farmName),
                      _rowInfo('Commodity', batch.cropType),
                      _rowInfo('Batch Weight', '${batch.quantityKg.toStringAsFixed(0)} kg'),
                      _rowInfo('Current Custody', batch.currentStage),
                      _rowInfo('EU Compliance', 'Verified Deforestation-Free'),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                TerronButton(
                  label: 'Share Digital Custody Pass',
                  icon: Icons.share_rounded,
                  onPressed: () {
                    Navigator.pop(ctx);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Digital Pass link copied!')),
                    );
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _rowInfo(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: TerronColors.textMuted, fontSize: 11)),
          Text(value, style: const TextStyle(color: TerronColors.textPrimary, fontSize: 12, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: TerronState.instance,
      builder: (context, _) {
        final allBatches = TerronState.instance.batches;
        final activeBatches = allBatches.where((b) => b.currentStepIndex < 4).toList();
        final deliveredBatches = allBatches.where((b) => b.currentStepIndex >= 4).toList();

        return Scaffold(
          backgroundColor: TerronColors.darkBg,
          appBar: AppBar(
            title: const Text('Supply Chain Traceability'),
            actions: [
              Padding(
                padding: const EdgeInsets.only(right: 16),
                child: TerronBadge(label: 'Milestone 4', color: TerronColors.cyan),
              ),
            ],
            bottom: TabBar(
              controller: _tabController,
              indicatorColor: TerronColors.mint,
              labelColor: TerronColors.mint,
              unselectedLabelColor: TerronColors.textMuted,
              tabs: [
                Tab(text: 'Active (${activeBatches.length})'),
                Tab(text: 'Delivered (${deliveredBatches.length})'),
                Tab(text: 'All (${allBatches.length})'),
              ],
            ),
          ),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: _showNewBatchModal,
            backgroundColor: TerronColors.emerald,
            icon: const Icon(Icons.add_rounded, color: Colors.white),
            label: const Text('New Batch', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          ),
          body: TabBarView(
            controller: _tabController,
            children: [
              _buildBatchList(activeBatches),
              _buildBatchList(deliveredBatches),
              _buildBatchList(allBatches),
            ],
          ),
        );
      },
    );
  }

  Widget _buildBatchList(List<SupplyChainBatch> batches) {
    if (batches.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.inventory_2_outlined, size: 56, color: TerronColors.textMuted.withValues(alpha: 0.5)),
            const SizedBox(height: 12),
            const Text('No batches in this category', style: TextStyle(color: TerronColors.textSecondary, fontSize: 14)),
            const SizedBox(height: 16),
            SizedBox(
              width: 180,
              child: TerronButton(
                label: 'Create Batch',
                onPressed: _showNewBatchModal,
                icon: Icons.add_rounded,
                isOutlined: true,
              ),
            ),
          ],
        ),
      );
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 80),
      child: Column(
        children: batches.map((batch) => _buildBatchCard(batch)).toList(),
      ),
    );
  }

  Widget _buildBatchCard(SupplyChainBatch batch) {
    final dateFormat = DateFormat('MMM dd, yyyy');

    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: TerronCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Top Row
            Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(colors: [TerronColors.teal, TerronColors.emerald]),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.local_shipping_rounded, color: Colors.white, size: 22),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        batch.batchCode,
                        style: const TextStyle(
                          color: TerronColors.textPrimary,
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${batch.cropType} • ${batch.quantityKg.toStringAsFixed(0)} kg',
                        style: const TextStyle(color: TerronColors.textSecondary, fontSize: 12),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.qr_code_2_rounded, color: TerronColors.mint),
                  onPressed: () => _showQrModal(batch),
                  tooltip: 'View QR Passport',
                ),
              ],
            ),
            const Divider(height: 20, color: TerronColors.darkBorder),

            // Origin Info
            Row(
              children: [
                const Icon(Icons.agriculture_rounded, size: 14, color: TerronColors.textMuted),
                const SizedBox(width: 6),
                Text('Origin: ${batch.farmName}', style: const TextStyle(color: TerronColors.textSecondary, fontSize: 11)),
                const Spacer(),
                Text('Harvest: ${dateFormat.format(batch.harvestDate)}', style: const TextStyle(color: TerronColors.textMuted, fontSize: 11)),
              ],
            ),
            const SizedBox(height: 16),

            // Chain of Custody Stepper
            const Text(
              'Chain of Custody Timeline',
              style: TextStyle(color: TerronColors.textPrimary, fontSize: 12, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 12),

            ...batch.checkpoints.asMap().entries.map((e) {
              final idx = e.key;
              final cp = e.value;
              final isPassed = idx <= batch.currentStepIndex;
              final isCurrent = idx == batch.currentStepIndex;

              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Column(
                    children: [
                      Container(
                        width: 22,
                        height: 22,
                        decoration: BoxDecoration(
                          color: isPassed
                              ? TerronColors.mint
                              : TerronColors.darkSurface,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: isPassed ? TerronColors.mint : TerronColors.darkBorder,
                            width: 1.5,
                          ),
                        ),
                        child: Center(
                          child: isPassed
                              ? const Icon(Icons.check_rounded, color: Colors.black, size: 13)
                              : Text(
                                  '${idx + 1}',
                                  style: const TextStyle(color: TerronColors.textMuted, fontSize: 10),
                                ),
                        ),
                      ),
                      if (idx < batch.checkpoints.length - 1)
                        Container(
                          width: 2,
                          height: 32,
                          color: isPassed ? TerronColors.mint : TerronColors.darkBorder,
                        ),
                    ],
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(
                                cp.title,
                                style: TextStyle(
                                  color: isCurrent
                                      ? TerronColors.mint
                                      : isPassed
                                          ? TerronColors.textPrimary
                                          : TerronColors.textMuted,
                                  fontSize: 12,
                                  fontWeight: isCurrent ? FontWeight.w700 : FontWeight.w500,
                                ),
                              ),
                              if (isCurrent) ...[
                                const SizedBox(width: 6),
                                TerronBadge(label: 'CURRENT', color: TerronColors.mint),
                              ],
                            ],
                          ),
                          Text(
                            '${cp.location} • ${cp.custodian}',
                            style: const TextStyle(color: TerronColors.textMuted, fontSize: 10),
                          ),
                          if (cp.notes != null && isPassed)
                            Text(
                              cp.notes!,
                              style: const TextStyle(color: TerronColors.textSecondary, fontSize: 10, fontStyle: FontStyle.italic),
                            ),
                        ],
                      ),
                    ),
                  ),
                ],
              );
            }),

            const SizedBox(height: 8),

            // Actions
            if (batch.currentStepIndex < batch.checkpoints.length - 1)
              TerronButton(
                label: 'Confirm Next Custody Handshake',
                onPressed: () {
                  TerronState.instance.advanceBatchStage(batch.id);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Handshake confirmed for ${batch.batchCode}!')),
                  );
                },
                icon: Icons.fingerprint_rounded,
                isOutlined: true,
              )
            else
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(
                  color: TerronColors.success.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: TerronColors.success.withValues(alpha: 0.3)),
                ),
                child: const Center(
                  child: Text(
                    '✅ Fully Delivered & EU Verified Deforestation-Free',
                    style: TextStyle(color: TerronColors.success, fontSize: 12, fontWeight: FontWeight.w600),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
