import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/validators.dart';
import '../application/savings_pockets_controller.dart';
import '../domain/savings_pocket.dart';

enum _SavingFrequency {
  daily('Harian', 1),
  weekly('Mingguan', 7),
  monthly('Bulanan', 30);

  const _SavingFrequency(this.label, this.daysPerPeriod);

  final String label;
  final int daysPerPeriod;
}

enum _SimulationMode {
  primaryTarget('Target Utama'),
  pocket('Kantong Impian'),
  custom('Simulasi Bebas');

  const _SimulationMode(this.label);

  final String label;
}

class SavingsSimulatorCard extends ConsumerStatefulWidget {
  const SavingsSimulatorCard({
    super.key,
    required this.remainingAmount,
    required this.targetTitle,
  });

  final double remainingAmount;
  final String targetTitle;

  @override
  ConsumerState<SavingsSimulatorCard> createState() =>
      _SavingsSimulatorCardState();
}

class _SavingsSimulatorCardState extends ConsumerState<SavingsSimulatorCard> {
  final _amountCtrl = TextEditingController(text: '50.000');
  final _customGoalCtrl = TextEditingController(text: '1.000.000');
  _SavingFrequency _frequency = _SavingFrequency.daily;
  _SimulationMode _mode = _SimulationMode.primaryTarget;
  String? _selectedPocketId;

  @override
  void dispose() {
    _amountCtrl.dispose();
    _customGoalCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final textTheme = Theme.of(context).textTheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final pockets = ref.watch(savingsPocketsControllerProvider).pockets;

    // Ensure selected pocket remains valid if pockets list changes
    SavingsPocket? selectedPocket;
    if (pockets.isNotEmpty) {
      selectedPocket = pockets.firstWhere(
        (p) => p.id == _selectedPocketId,
        orElse: () => pockets.first,
      );
    } else if (_mode == _SimulationMode.pocket) {
      _mode = _SimulationMode.primaryTarget;
    }

    final double simulatedRemaining;
    final String activeLabel;
    switch (_mode) {
      case _SimulationMode.primaryTarget:
        simulatedRemaining = widget.remainingAmount;
        activeLabel = widget.targetTitle;
      case _SimulationMode.pocket:
        simulatedRemaining = selectedPocket?.remainingAmount ?? 0;
        activeLabel = selectedPocket?.title ?? 'Kantong Impian';
      case _SimulationMode.custom:
        simulatedRemaining =
            InputValidators.parseKeypadAmount(_customGoalCtrl.text);
        activeLabel = 'Simulasi Bebas';
    }

    final perPeriod = InputValidators.parseKeypadAmount(_amountCtrl.text);

    int? daysNeeded;
    int? periodsNeeded;
    DateTime? estimatedDate;
    if (simulatedRemaining > 0 && perPeriod > 0) {
      periodsNeeded = (simulatedRemaining / perPeriod).ceil();
      daysNeeded = periodsNeeded * _frequency.daysPerPeriod;
      estimatedDate = DateTime.now().add(Duration(days: daysNeeded));
    }

    return Container(
      padding: const EdgeInsets.all(AppTokens.space16),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: palette.border.withValues(alpha: 0.8),
        ),
        boxShadow: [
          BoxShadow(
            color: isDark
                ? Colors.black.withValues(alpha: 0.25)
                : const Color(0x06000000),
            blurRadius: 12,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: palette.sageSurface,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  Icons.calculate_outlined,
                  size: 20,
                  color: palette.sageText,
                ),
              ),
              const SizedBox(width: AppTokens.space12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Simulasi & Kalkulator Target',
                      style: textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      'Pilih target atau hitung simulasi bebas',
                      style: textTheme.bodySmall?.copyWith(
                        color: palette.inkSecondary,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppTokens.space12),

          // Source Mode Selector
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              ChoiceChip(
                key: const Key('sim_mode_primary'),
                label: Text(_SimulationMode.primaryTarget.label),
                selected: _mode == _SimulationMode.primaryTarget,
                onSelected: (_) =>
                    setState(() => _mode = _SimulationMode.primaryTarget),
              ),
              if (pockets.isNotEmpty)
                ChoiceChip(
                  key: const Key('sim_mode_pocket'),
                  label: Text(_SimulationMode.pocket.label),
                  selected: _mode == _SimulationMode.pocket,
                  onSelected: (_) => setState(() {
                    _mode = _SimulationMode.pocket;
                    _selectedPocketId ??= pockets.first.id;
                  }),
                ),
              ChoiceChip(
                key: const Key('sim_mode_custom'),
                label: Text(_SimulationMode.custom.label),
                selected: _mode == _SimulationMode.custom,
                onSelected: (_) =>
                    setState(() => _mode = _SimulationMode.custom),
              ),
            ],
          ),

          if (_mode == _SimulationMode.pocket && pockets.isNotEmpty) ...[
            const SizedBox(height: AppTokens.space12),
            DropdownButtonFormField<String>(
              initialValue: selectedPocket?.id,
              decoration: const InputDecoration(
                labelText: 'Pilih Kantong Impian',
              ),
              items: [
                for (final pocket in pockets)
                  DropdownMenuItem(
                    value: pocket.id,
                    child: Text(
                      '${pocket.title} (Sisa ${CurrencyFormatter.formatCompactIdr(pocket.remainingAmount)})',
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
              ],
              onChanged: (val) => setState(() => _selectedPocketId = val),
            ),
          ],

          if (_mode == _SimulationMode.custom) ...[
            const SizedBox(height: AppTokens.space12),
            TextField(
              key: const Key('simulator_custom_goal_field'),
              controller: _customGoalCtrl,
              keyboardType: TextInputType.number,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                ThousandsSeparatorInputFormatter(),
              ],
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(
                labelText: 'Nominal Impian Bebas (Rp)',
                prefixText: 'Rp ',
              ),
            ),
          ],

          const SizedBox(height: AppTokens.space12),
          SegmentedButton<_SavingFrequency>(
            segments: [
              for (final freq in _SavingFrequency.values)
                ButtonSegment(value: freq, label: Text(freq.label)),
            ],
            selected: {_frequency},
            onSelectionChanged: (sel) {
              if (sel.isNotEmpty) {
                setState(() => _frequency = sel.first);
              }
            },
          ),
          const SizedBox(height: AppTokens.space12),
          TextField(
            key: const Key('simulator_amount_field'),
            controller: _amountCtrl,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              labelText: 'Nominal Nabung ${_frequency.label} (Rp)',
              prefixText: 'Rp ',
            ),
          ),
          const SizedBox(height: AppTokens.space10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final preset in [20000.0, 50000.0, 100000.0, 500000.0])
                ActionChip(
                  label: Text(
                    CurrencyFormatter.formatCompactIdr(preset),
                  ),
                  onPressed: () {
                    setState(() {
                      _amountCtrl.text = CurrencyFormatter.formatPlainNumber(
                        preset.round(),
                      );
                    });
                  },
                ),
            ],
          ),
          const SizedBox(height: AppTokens.space16),
          Container(
            padding: const EdgeInsets.all(AppTokens.space16),
            decoration: BoxDecoration(
              color: palette.sageSurface.withValues(alpha: 0.7),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: palette.sageBorder),
            ),
            child: _mode != _SimulationMode.custom && simulatedRemaining <= 0
                ? Row(
                    children: [
                      Icon(Icons.verified_rounded, color: palette.sageText),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Target "$activeLabel" sudah tercapai 100%!',
                          style: textTheme.bodyMedium?.copyWith(
                            color: palette.sageText,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  )
                : (estimatedDate == null || daysNeeded == null)
                    ? Text(
                        _mode == _SimulationMode.custom &&
                                simulatedRemaining <= 0
                            ? 'Masukkan nominal impian bebas dan nominal tabungan lebih dari Rp 0.'
                            : 'Masukkan nominal tabungan lebih dari Rp 0 untuk melihat estimasi waktu.',
                        style: textTheme.bodySmall?.copyWith(
                          color: palette.inkSecondary,
                        ),
                      )
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Perkiraan tercapai ($activeLabel):',
                            style: textTheme.bodySmall?.copyWith(
                              color: palette.inkSecondary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            DateFormatter.formatDayMonthYear(estimatedDate),
                            key: const Key('simulator_estimated_date'),
                            style: textTheme.titleLarge?.copyWith(
                              color: palette.sageText,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Sekitar $daysNeeded hari ($periodsNeeded kali setoran ${_frequency.label.toLowerCase()}) untuk nominal ${CurrencyFormatter.formatIdr(simulatedRemaining)}.',
                            style: textTheme.bodySmall?.copyWith(
                              color: palette.inkPrimary,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
          ),
        ],
      ),
    );
  }
}
