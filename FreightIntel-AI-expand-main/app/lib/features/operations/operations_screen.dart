import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:iconsax_plus/iconsax_plus.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/pressable.dart';
import '../finance/finance_screen.dart';
import '../shipments/create_shipment_screen.dart';
import '../shipments/shipment_repository.dart';
import '../shipments/shipments_screen.dart';

class OperationsScreen extends StatefulWidget {
  const OperationsScreen({super.key});

  @override
  State<OperationsScreen> createState() => _OperationsScreenState();
}

class _OperationsScreenState extends State<OperationsScreen> {
  int _tab = 0;
  int _shipmentsRevision = 0;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Operasi', style: numStyle(size: 22)),
                const SizedBox(height: 12),
                Row(
                  children: [
                    _tabButton(0, 'Pengiriman'),
                    const SizedBox(width: 8),
                    _tabButton(1, 'Keuangan'),
                    const Spacer(),
                    if (_tab == 0)
                      Pressable(
                        semanticLabel: 'Buat pengiriman',
                        onTap: _openCreateShipment,
                        child: Container(
                          height: 40,
                          padding: const EdgeInsets.only(left: 14, right: 6),
                          decoration: const BoxDecoration(
                            color: AppColors.lime,
                            borderRadius: BorderRadius.all(Radius.circular(AppRadii.pill)),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: const [
                              Text(
                                'Buat pengiriman',
                                style: TextStyle(
                                  color: AppColors.ink,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              SizedBox(width: 8),
                              Icon(
                                IconsaxPlusBold.add,
                                color: AppColors.ink,
                                size: 22,
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
          Expanded(
            child: IndexedStack(
              index: _tab,
              children: [
                ShipmentsScreen(
                  key: ValueKey(_shipmentsRevision),
                  embedded: true,
                ),
                const FinanceScreen(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _tabButton(int value, String label) {
    final selected = _tab == value;
    return Pressable(
      semanticLabel: label,
      onTap: () {
        if (selected) return;
        HapticFeedback.selectionClick();
        setState(() => _tab = value);
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        curve: kEaseOut,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? AppColors.ink : AppColors.surface,
          borderRadius: BorderRadius.circular(AppRadii.pill),
          boxShadow: selected ? null : AppShadows.soft,
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? Colors.white : AppColors.muted,
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }

  Future<void> _openCreateShipment() async {
    final shipment = await Navigator.of(context).push<Shipment>(
      MaterialPageRoute(builder: (_) => const CreateShipmentScreen()),
    );
    if (shipment == null || !mounted) return;
    await ShipmentRepository.instance.create(shipment);
    if (!mounted) return;
    setState(() => _shipmentsRevision++);
  }
}
