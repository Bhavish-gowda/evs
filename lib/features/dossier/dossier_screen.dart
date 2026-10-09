import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import 'package:terron/core/theme/app_theme.dart';
import 'package:terron/core/widgets/terron_widgets.dart';
import 'package:terron/core/state/terron_state.dart';

class DossierScreen extends StatefulWidget {
  const DossierScreen({super.key});

  @override
  State<DossierScreen> createState() => _DossierScreenState();
}

class _DossierScreenState extends State<DossierScreen> {
  String? _selectedFarmId;

  @override
  void initState() {
    super.initState();
    final farms = TerronState.instance.farms;
    if (farms.isNotEmpty) {
      _selectedFarmId = farms.first.id;
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: TerronState.instance,
      builder: (context, _) {
        final farms = TerronState.instance.farms;
        final selectedFarm = farms.firstWhere(
          (f) => f.id == _selectedFarmId,
          orElse: () => farms.isNotEmpty ? farms.first : Farm(
            id: 'N/A',
            name: 'No Farm',
            ownerName: 'N/A',
            phone: '',
            cropType: '',
            county: '',
            subCounty: '',
            village: '',
            landRef: '',
            areaHa: 0,
            polygon: [],
            registeredDate: DateTime.now(),
          ),
        );

        final dateFormat = DateFormat('MMMM dd, yyyy');

        return Scaffold(
          backgroundColor: TerronColors.darkBg,
          appBar: AppBar(
            title: const Text('Environmental Dossier'),
            actions: [
              Padding(
                padding: const EdgeInsets.only(right: 16),
                child: TerronBadge(label: 'Milestone 5', color: TerronColors.emerald),
              ),
            ],
          ),
          body: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Farm selector
                if (farms.isNotEmpty) ...[
                  const Text('Select Farm for Certification Dossier', style: TextStyle(color: TerronColors.textSecondary, fontSize: 12)),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    decoration: BoxDecoration(
                      color: TerronColors.darkCard,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: TerronColors.darkBorder),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        value: _selectedFarmId,
                        isExpanded: true,
                        dropdownColor: TerronColors.darkCard,
                        style: const TextStyle(color: TerronColors.textPrimary, fontSize: 14, fontWeight: FontWeight.w600),
                        items: farms.map((f) {
                          return DropdownMenuItem(
                            value: f.id,
                            child: Row(
                              children: [
                                Icon(
                                  f.isVerified ? Icons.verified_rounded : Icons.pending_rounded,
                                  size: 16,
                                  color: f.isVerified ? TerronColors.mint : TerronColors.amber,
                                ),
                                const SizedBox(width: 8),
                                Expanded(child: Text('${f.name} (${f.county})', overflow: TextOverflow.ellipsis)),
                              ],
                            ),
                          );
                        }).toList(),
                        onChanged: (v) => setState(() => _selectedFarmId = v),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                ],

                // Printable Certificate Dossier Card
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: TerronColors.darkCard,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: TerronColors.mint.withValues(alpha: 0.4), width: 1.5),
                    boxShadow: [
                      BoxShadow(
                        color: TerronColors.emerald.withValues(alpha: 0.08),
                        blurRadius: 24,
                        spreadRadius: 2,
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Header Seal
                      Row(
                        children: [
                          Container(
                            width: 52,
                            height: 52,
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(colors: [TerronColors.emerald, TerronColors.teal]),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: const Icon(Icons.verified_user_rounded, color: Colors.white, size: 28),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'EUDR COMPLIANCE DOSSIER',
                                  style: TextStyle(
                                    color: TerronColors.textPrimary,
                                    fontSize: 15,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 1.2,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'Deforestation-Free & Carbon Insetting Ledger',
                                  style: TextStyle(color: TerronColors.mint, fontSize: 11, fontWeight: FontWeight.w500),
                                ),
                              ],
                            ),
                          ),
                          const Icon(Icons.qr_code_2_rounded, color: TerronColors.textPrimary, size: 36),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(
                          color: TerronColors.darkSurface,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: TerronColors.darkBorder),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'CERT: TRN-EUDR-${selectedFarm.id}-2024',
                              style: const TextStyle(color: TerronColors.textPrimary, fontSize: 11, fontWeight: FontWeight.bold),
                            ),
                            Text(
                              dateFormat.format(DateTime.now()),
                              style: const TextStyle(color: TerronColors.textMuted, fontSize: 11),
                            ),
                          ],
                        ),
                      ),
                      const Divider(height: 24, color: TerronColors.darkBorder),

                      // Section 1: Producer & Origin
                      _sectionTitle('1. Producer & Geolocation Coordinates'),
                      const SizedBox(height: 8),
                      _metaRow('Operator Name', selectedFarm.ownerName),
                      _metaRow('Farm Designation', selectedFarm.name),
                      _metaRow('Administrative Location', '${selectedFarm.village}, ${selectedFarm.subCounty}, ${selectedFarm.county}'),
                      _metaRow('Cadastral / Land Ref', selectedFarm.landRef),
                      _metaRow('Surface Area', '${selectedFarm.areaHa.toStringAsFixed(2)} Hectares'),
                      _metaRow('Geofence Vertices', '${selectedFarm.polygon.length} Polygon Anchor Points'),
                      const SizedBox(height: 16),

                      // Section 2: Deforestation Verification
                      _sectionTitle('2. Deforestation Risk Audit (EUDR Art. 9)'),
                      const SizedBox(height: 8),
                      _metaRow('Baseline Cutoff Date', 'December 31, 2020'),
                      _metaRow('Global Forest Watch Hansen Loss', '${(selectedFarm.hansenScore * 100).toStringAsFixed(1)}% (Threshold: <10%)'),
                      _metaRow('Protected Area Conflict', selectedFarm.overlapScore > 0 ? '${(selectedFarm.overlapScore * 100).toInt()}% Overlap' : '0.0% (Clean Pass)'),
                      _metaRow('Sentinel-2 Multi-Spectral Audit', 'Active Cloud-Free Verification'),
                      _metaRow('Compliance Determination', selectedFarm.isVerified ? '✅ VERIFIED DEFORESTATION FREE' : '⚠️ PENDING FIELD AUDIT',
                          isHighlight: true),
                      const SizedBox(height: 16),

                      // Section 3: Sentinel-2 NDVI Trend
                      _sectionTitle('3. Sentinel-2 Canopy Health (NDVI Index)'),
                      const SizedBox(height: 10),
                      SizedBox(
                        height: 120,
                        child: LineChart(
                          LineChartData(
                            gridData: FlGridData(
                              show: true,
                              drawVerticalLine: false,
                              horizontalInterval: 0.2,
                              getDrawingHorizontalLine: (val) => FlLine(color: TerronColors.darkBorder, strokeWidth: 0.8),
                            ),
                            titlesData: FlTitlesData(
                              bottomTitles: AxisTitles(
                                sideTitles: SideTitles(
                                  showTitles: true,
                                  reservedSize: 22,
                                  getTitlesWidget: (v, _) {
                                    const m = ['2020', '2021', '2022', '2023', '2024'];
                                    if (v.toInt() < m.length) return Text(m[v.toInt()], style: const TextStyle(color: TerronColors.textMuted, fontSize: 9));
                                    return const SizedBox();
                                  },
                                ),
                              ),
                              leftTitles: AxisTitles(
                                sideTitles: SideTitles(
                                  showTitles: true,
                                  reservedSize: 28,
                                  getTitlesWidget: (v, _) => Text(v.toStringAsFixed(1), style: const TextStyle(color: TerronColors.textMuted, fontSize: 8)),
                                ),
                              ),
                              topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                              rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                            ),
                            borderData: FlBorderData(show: false),
                            minY: 0.4,
                            maxY: 1.0,
                            lineBarsData: [
                              LineChartBarData(
                                spots: const [
                                  FlSpot(0, 0.78),
                                  FlSpot(1, 0.81),
                                  FlSpot(2, 0.83),
                                  FlSpot(3, 0.85),
                                  FlSpot(4, 0.87),
                                ],
                                isCurved: true,
                                color: TerronColors.mint,
                                barWidth: 2.5,
                                belowBarData: BarAreaData(
                                  show: true,
                                  color: TerronColors.mint.withValues(alpha: 0.15),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Section 4: Carbon Sequestration Ledger
                      _sectionTitle('4. IPCC Tier-1 Carbon Insetting Ledger'),
                      const SizedBox(height: 8),
                      _metaRow('Farming Emissions', '${(selectedFarm.areaHa * 4.2).toStringAsFixed(1)} tCO₂e / yr'),
                      _metaRow('Annual Sequestration Sink', '${(selectedFarm.carbonSequestrationTons).toStringAsFixed(1)} tCO₂e / yr'),
                      _metaRow('Net Certified Insetting Credit', '${(selectedFarm.carbonOffsetTons).toStringAsFixed(1)} tCO₂e / yr', isHighlight: true),
                      const Divider(height: 24, color: TerronColors.darkBorder),

                      // Sign-off
                      Row(
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('Issued by:', style: TextStyle(color: TerronColors.textMuted, fontSize: 10)),
                              Text('TERRON Geospatial Protocol', style: TextStyle(color: TerronColors.mint, fontSize: 12, fontWeight: FontWeight.bold)),
                              const Text('Decentralized Traceability Node #04', style: TextStyle(color: TerronColors.textMuted, fontSize: 9)),
                            ],
                          ),
                          const Spacer(),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                            decoration: BoxDecoration(
                              color: TerronColors.emerald.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(color: TerronColors.emerald.withValues(alpha: 0.4)),
                            ),
                            child: const Text('OFFICIAL SEAL', style: TextStyle(color: TerronColors.mint, fontSize: 10, fontWeight: FontWeight.bold)),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                // Action buttons
                Row(
                  children: [
                    Expanded(
                      child: TerronButton(
                        label: 'Download PDF Dossier',
                        icon: Icons.picture_as_pdf_rounded,
                        onPressed: () {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('Downloading EUDR Dossier for ${selectedFarm.name}...')),
                          );
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TerronButton(
                        label: 'Share Audit Link',
                        icon: Icons.share_rounded,
                        isOutlined: true,
                        onPressed: () {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Public verification link copied to clipboard!')),
                          );
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 32),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _sectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(
        color: TerronColors.mint,
        fontSize: 12,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.5,
      ),
    );
  }

  Widget _metaRow(String label, String value, {bool isHighlight = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 140,
            child: Text(label, style: const TextStyle(color: TerronColors.textMuted, fontSize: 11)),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                color: isHighlight ? TerronColors.mint : TerronColors.textPrimary,
                fontSize: 11,
                fontWeight: isHighlight ? FontWeight.bold : FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
