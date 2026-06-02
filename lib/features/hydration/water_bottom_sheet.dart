import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/app_strings.dart';
import '../../core/constants.dart';
import '../../core/language_provider.dart';
import '../../core/theme.dart';
import 'hydration_provider.dart';

class WaterBottomSheet extends ConsumerStatefulWidget {
  const WaterBottomSheet({super.key});

  @override
  ConsumerState<WaterBottomSheet> createState() => _WaterBottomSheetState();
}

class _WaterBottomSheetState extends ConsumerState<WaterBottomSheet> {
  int? _selected;
  final _customController = TextEditingController();
  bool _showCustom = false;

  static const _quickAmounts = [
    AppConstants.waterSmall,
    AppConstants.waterMedium,
    AppConstants.waterLarge,
  ];

  @override
  void dispose() {
    _customController.dispose();
    super.dispose();
  }

  Future<void> _confirm() async {
    int? ml;

    if (_showCustom) {
      ml = int.tryParse(_customController.text.trim());
      if (ml == null || ml <= 0 || ml > 2000) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppStrings.invalidAmount)), // ✅
        );
        return;
      }
    } else {
      ml = _selected;
    }

    if (ml == null) return;

    final isTr = ref.read(languageProvider) == 'tr';
    await ref.read(hydrationProvider.notifier).addWater(ml, isTurkish: isTr);
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(languageProvider); // ✅ dil değişince rebuild
    final cs = Theme.of(context).colorScheme;

    return Container(
      padding: EdgeInsets.only(
        left: AppConstants.paddingM,
        right: AppConstants.paddingM,
        top: AppConstants.paddingM,
        bottom:
        MediaQuery.of(context).viewInsets.bottom + AppConstants.paddingM,
      ),
      decoration: BoxDecoration(
        color: cs.surface, // ✅ dark modda koyu, light'ta beyaz
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              margin: const EdgeInsets.only(bottom: 20),
              decoration: BoxDecoration(
                color: cs.outline.withOpacity(0.3), // ✅ tema uyumlu
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),

          Text(
            AppStrings.howMuch,
            style: Theme.of(context).textTheme.displayMedium,
          ),
          const SizedBox(height: 20),

          Row(
            children: _quickAmounts.map((ml) {
              final isSelected = _selected == ml && !_showCustom;
              return Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: GestureDetector(
                    onTap: () => setState(() {
                      _selected = ml;
                      _showCustom = false;
                    }),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? AppTheme.waterBlue
                            : cs.surfaceVariant, // ✅
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: isSelected
                              ? AppTheme.waterBlue
                              : cs.outline.withOpacity(0.3), // ✅
                          width: 1.5,
                        ),
                      ),
                      child: Column(
                        children: [
                          Text(
                            '💧',
                            style: TextStyle(
                              fontSize: ml == 500
                                  ? 28
                                  : ml == 300
                                  ? 22
                                  : 18,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            '$ml ml',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 15,
                              color: isSelected
                                  ? Colors.white
                                  : cs.onSurface, // ✅
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),

          const SizedBox(height: 12),

          GestureDetector(
            onTap: () => setState(() {
              _showCustom = !_showCustom;
              if (_showCustom) _selected = null;
            }),
            child: Row(
              children: [
                Icon(
                  _showCustom
                      ? Icons.remove_circle_outline
                      : Icons.add_circle_outline,
                  color: cs.onSurface.withOpacity(0.5), // ✅
                  size: 18,
                ),
                const SizedBox(width: 6),
                Text(
                  AppStrings.customAmount,
                  style: TextStyle(
                    color: cs.onSurface.withOpacity(0.5), // ✅
                    fontWeight: FontWeight.w500,
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ),

          if (_showCustom) ...[
            const SizedBox(height: 12),
            TextField(
              controller: _customController,
              keyboardType: TextInputType.number,
              autofocus: true,
              decoration: InputDecoration(
                hintText: AppStrings.customAmountHint, // ✅
                suffixText: 'ml',
                filled: true,
                fillColor: cs.surfaceVariant, // ✅
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide:
                  BorderSide(color: cs.outline.withOpacity(0.3)),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide:
                  BorderSide(color: cs.outline.withOpacity(0.3)),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide:
                  BorderSide(color: AppTheme.waterBlue, width: 2),
                ),
              ),
            ),
          ],

          const SizedBox(height: 20),

          ElevatedButton(
            onPressed: (_selected != null ||
                (_showCustom && _customController.text.isNotEmpty))
                ? _confirm
                : null,
            child: Text(AppStrings.confirm),
          ),
        ],
      ),
    );
  }
}