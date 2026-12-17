import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/validators.dart';
import '../application/savings_pockets_controller.dart';
import '../domain/savings_pocket.dart';

class SavingsPocketsSection extends ConsumerWidget {
  const SavingsPocketsSection({
    super.key,
    required this.totalBalance,
  });

  final double totalBalance;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pocketsState = ref.watch(savingsPocketsControllerProvider);
    final palette = context.palette;
    final textTheme = Theme.of(context).textTheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final unallocated = pocketsState.unallocatedBalance(totalBalance);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Row(
                children: [
                  Flexible(
                    child: Text(
                      'Kantong Impian',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.2,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: palette.sageSurface,
                      borderRadius: BorderRadius.circular(AppTokens.radiusPill),
                    ),
                    child: Text(
                      '${pocketsState.pockets.length}',
                      style: textTheme.labelSmall?.copyWith(
                        color: palette.sageText,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            TextButton.icon(
              key: const Key('add_pocket_button'),
              onPressed: () => _showPocketForm(context),
              icon: const Icon(Icons.add_circle_outline_rounded, size: 18),
              label: const Text('Tambah Kantong'),
            ),
          ],
        ),
        const SizedBox(height: AppTokens.space8),

        // Unallocated balance summary bar
        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppTokens.space16,
            vertical: AppTokens.space12,
          ),
          decoration: BoxDecoration(
            color: palette.surfaceSubtle.withValues(alpha: 0.7),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: palette.borderSubtle),
          ),
          child: Row(
            children: [
              Icon(
                Icons.account_balance_wallet_outlined,
                size: 18,
                color: palette.sageText,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Saldo bebas untuk dialokasikan',
                  style: textTheme.bodySmall?.copyWith(
                    color: palette.inkSecondary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              Text(
                CurrencyFormatter.formatIdr(unallocated),
                style: textTheme.titleSmall?.copyWith(
                  color: palette.inkPrimary,
                  fontWeight: FontWeight.w800,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppTokens.space12),

        if (pocketsState.isLoading && pocketsState.pockets.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: AppTokens.space24),
            child: Center(child: CircularProgressIndicator()),
          )
        else if (pocketsState.pockets.isEmpty)
          Container(
            padding: const EdgeInsets.all(AppTokens.space20),
            decoration: BoxDecoration(
              color: palette.surface,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: palette.border.withValues(alpha: 0.8)),
            ),
            child: Column(
              children: [
                Icon(
                  Icons.savings_outlined,
                  size: 36,
                  color: palette.sageText,
                ),
                const SizedBox(height: AppTokens.space12),
                Text(
                  'Belum ada kantong target tambahan',
                  style: textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 4),
                Text(
                  'Pisahkan tabunganmu ke beberapa kantong seperti Dana Darurat, Upgrade HP, atau Liburan.',
                  style: textTheme.bodySmall?.copyWith(
                    color: palette.inkSecondary,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: AppTokens.space16),
                OutlinedButton.icon(
                  onPressed: () => _showPocketForm(context),
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: const Text('Buat Kantong Pertama'),
                ),
              ],
            ),
          )
        else
          Column(
            children: [
              for (int i = 0; i < pocketsState.pockets.length; i++) ...[
                _PocketCard(
                  pocket: pocketsState.pockets[i],
                  unallocatedBalance: unallocated,
                  isDark: isDark,
                  onAllocate: () => _showAllocateSheet(
                    context,
                    pocketsState.pockets[i],
                    totalBalance: totalBalance,
                    isWithdraw: false,
                  ),
                  onWithdraw: () => _showAllocateSheet(
                    context,
                    pocketsState.pockets[i],
                    totalBalance: totalBalance,
                    isWithdraw: true,
                  ),
                  onEdit: () => _showPocketForm(
                    context,
                    editing: pocketsState.pockets[i],
                  ),
                  onDelete: () => _confirmDelete(
                    context,
                    ref,
                    pocketsState.pockets[i],
                  ),
                ),
                if (i < pocketsState.pockets.length - 1)
                  const SizedBox(height: AppTokens.space12),
              ],
            ],
          ),
      ],
    );
  }

  Future<void> _showPocketForm(
    BuildContext context, {
    SavingsPocket? editing,
  }) async {
    await showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => _PocketFormSheet(
        editing: editing,
        hostMessenger: ScaffoldMessenger.maybeOf(context),
      ),
    );
  }

  Future<void> _showAllocateSheet(
    BuildContext context,
    SavingsPocket pocket, {
    required double totalBalance,
    required bool isWithdraw,
  }) async {
    await showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => _AllocatePocketSheet(
        pocket: pocket,
        totalBalance: totalBalance,
        isWithdraw: isWithdraw,
        hostMessenger: ScaffoldMessenger.maybeOf(context),
      ),
    );
  }

  Future<void> _confirmDelete(
    BuildContext context,
    WidgetRef ref,
    SavingsPocket pocket,
  ) async {
    final messenger = ScaffoldMessenger.maybeOf(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTokens.radiusLg),
        ),
        title: const Text('Hapus Kantong?'),
        content: Text(
          pocket.allocatedAmount > 0
              ? 'Kantong "${pocket.title}" akan dihapus dan dana sebesar '
                  '${CurrencyFormatter.formatIdr(pocket.allocatedAmount)} akan kembali ke saldo bebas.'
              : 'Kantong "${pocket.title}" akan dihapus permanen.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogCtx).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: context.palette.danger,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.of(dialogCtx).pop(true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;
    final err = await ref
        .read(savingsPocketsControllerProvider.notifier)
        .deletePocket(pocket.id);
    messenger?.showSnackBar(
      SnackBar(content: Text(err ?? 'Kantong "${pocket.title}" dihapus.')),
    );
  }
}

class _PocketCard extends StatelessWidget {
  const _PocketCard({
    required this.pocket,
    required this.unallocatedBalance,
    required this.isDark,
    required this.onAllocate,
    required this.onWithdraw,
    required this.onEdit,
    required this.onDelete,
  });

  final SavingsPocket pocket;
  final double unallocatedBalance;
  final bool isDark;
  final VoidCallback onAllocate;
  final VoidCallback onWithdraw;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final textTheme = Theme.of(context).textTheme;
    final accent = pocket.accentColor;
    final pct = pocket.progressPercentage;

    return Container(
      padding: const EdgeInsets.all(AppTokens.space16),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: pocket.isCompleted
              ? accent.withValues(alpha: 0.6)
              : palette.border.withValues(alpha: 0.8),
        ),
        boxShadow: [
          BoxShadow(
            color: isDark
                ? Colors.black.withValues(alpha: 0.25)
                : const Color(0x08000000),
            blurRadius: 12,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(pocket.iconPreset.icon, color: accent, size: 22),
              ),
              const SizedBox(width: AppTokens.space12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            pocket.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        if (pocket.isCompleted) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: palette.sageSurface,
                              borderRadius:
                                  BorderRadius.circular(AppTokens.radiusPill),
                            ),
                            child: Text(
                              'Tercapai',
                              style: textTheme.labelSmall?.copyWith(
                                color: palette.sageText,
                                fontWeight: FontWeight.w700,
                                fontSize: 10,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      pocket.deadline != null
                          ? 'Tenggat ${DateFormatter.formatDayMonthYear(pocket.deadline!)}'
                          : 'Tanpa tenggat waktu',
                      style: textTheme.bodySmall?.copyWith(
                        color: palette.inkSecondary,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
              PopupMenuButton<String>(
                icon: Icon(Icons.more_vert_rounded, color: palette.inkSecondary),
                onSelected: (value) {
                  if (value == 'edit') onEdit();
                  if (value == 'delete') onDelete();
                },
                itemBuilder: (_) => const [
                  PopupMenuItem(
                    value: 'edit',
                    child: Text('Ubah Kantong'),
                  ),
                  PopupMenuItem(
                    value: 'delete',
                    child: Text('Hapus Kantong'),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: AppTokens.space16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                CurrencyFormatter.formatIdr(pocket.allocatedAmount),
                style: textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: accent,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  'dari ${CurrencyFormatter.formatIdr(pocket.targetAmount)} '
                  '(${pct.toStringAsFixed(pct >= 10 ? 0 : 1)}%)',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.end,
                  style: textTheme.bodySmall?.copyWith(
                    color: palette.inkSecondary,
                    fontWeight: FontWeight.w600,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(AppTokens.radiusFull),
            child: LinearProgressIndicator(
              value: pocket.progressRatio,
              minHeight: 8,
              backgroundColor: palette.surfaceSubtle,
              valueColor: AlwaysStoppedAnimation<Color>(accent),
            ),
          ),
          const SizedBox(height: AppTokens.space12),
          Row(
            children: [
              Expanded(
                child: FilledButton.tonalIcon(
                  onPressed: unallocatedBalance > 0 ? onAllocate : null,
                  icon: const Icon(Icons.add_rounded, size: 16),
                  label: const Text('Isi Dana'),
                ),
              ),
              const SizedBox(width: AppTokens.space8),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: pocket.allocatedAmount > 0 ? onWithdraw : null,
                  icon: const Icon(Icons.remove_rounded, size: 16),
                  label: const Text('Tarik'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PocketFormSheet extends ConsumerStatefulWidget {
  const _PocketFormSheet({
    this.editing,
    required this.hostMessenger,
  });

  final SavingsPocket? editing;
  final ScaffoldMessengerState? hostMessenger;

  @override
  ConsumerState<_PocketFormSheet> createState() => _PocketFormSheetState();
}

class _PocketFormSheetState extends ConsumerState<_PocketFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleCtrl;
  late final TextEditingController _amountCtrl;
  DateTime? _deadline;
  late String _iconKey;
  late int _colorHex;
  bool _saving = false;
  String? _errorMsg;

  @override
  void initState() {
    super.initState();
    final editing = widget.editing;
    _titleCtrl = TextEditingController(text: editing?.title ?? '');
    _amountCtrl = TextEditingController(
      text: editing != null && editing.targetAmount > 0
          ? CurrencyFormatter.formatPlainNumber(editing.targetAmount.round())
          : '',
    );
    _deadline = editing?.deadline;
    _iconKey = editing?.iconKey ?? PocketIconPreset.savings.key;
    _colorHex = editing?.colorHex ?? pocketColorPresets.first;
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _amountCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final textTheme = Theme.of(context).textTheme;
    final isEdit = widget.editing != null;

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        AppTokens.space24,
        AppTokens.space16,
        AppTokens.space24,
        MediaQuery.viewInsetsOf(context).bottom + AppTokens.space24,
      ),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              isEdit ? 'Ubah Kantong Impian' : 'Tambah Kantong Impian',
              style: textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: AppTokens.space16),
            TextFormField(
              controller: _titleCtrl,
              maxLength: InputValidators.maxTargetTitleLength,
              decoration: const InputDecoration(
                labelText: 'Nama Kantong (mis. Dana Darurat, Upgrade HP)',
                counterText: '',
              ),
              validator: (v) => (v == null || v.trim().isEmpty)
                  ? 'Nama kantong wajib diisi.'
                  : null,
            ),
            const SizedBox(height: AppTokens.space12),
            TextFormField(
              controller: _amountCtrl,
              keyboardType: TextInputType.number,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                ThousandsSeparatorInputFormatter(),
              ],
              decoration: const InputDecoration(
                labelText: 'Target Nominal (Rp)',
                prefixText: 'Rp ',
              ),
              validator: (v) => InputValidators.validateSavingsTarget(
                InputValidators.parseKeypadAmount(v ?? ''),
              ),
            ),
            const SizedBox(height: AppTokens.space16),
            Text(
              'Ikon Kantong',
              style: textTheme.labelMedium?.copyWith(
                color: palette.inkSecondary,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: AppTokens.space8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final preset in PocketIconPreset.values)
                  ChoiceChip(
                    selected: _iconKey == preset.key,
                    label: Icon(preset.icon, size: 18),
                    tooltip: preset.label,
                    onSelected: (_) => setState(() => _iconKey = preset.key),
                  ),
              ],
            ),
            const SizedBox(height: AppTokens.space16),
            Text(
              'Warna Aksen',
              style: textTheme.labelMedium?.copyWith(
                color: palette.inkSecondary,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: AppTokens.space8),
            Wrap(
              spacing: 10,
              children: [
                for (final hex in pocketColorPresets)
                  GestureDetector(
                    onTap: () => setState(() => _colorHex = hex),
                    child: Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: Color(hex),
                        shape: BoxShape.circle,
                        border: _colorHex == hex
                            ? Border.all(color: palette.inkPrimary, width: 2.5)
                            : null,
                      ),
                      child: _colorHex == hex
                          ? const Icon(
                              Icons.check_rounded,
                              color: Colors.white,
                              size: 16,
                            )
                          : null,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: AppTokens.space16),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () async {
                      final now = DateTime.now();
                      final tomorrow = DateTime(now.year, now.month, now.day)
                          .add(const Duration(days: 1));
                      final lastDate = tomorrow.add(const Duration(days: 3650));
                      final initialDate = (_deadline != null &&
                              !_deadline!.isBefore(tomorrow) &&
                              !_deadline!.isAfter(lastDate))
                          ? _deadline!
                          : tomorrow.add(const Duration(days: 89));
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: initialDate,
                        firstDate: tomorrow,
                        lastDate: lastDate,
                      );
                      if (picked != null && mounted) {
                        setState(() => _deadline = picked);
                      }
                    },
                    icon: const Icon(Icons.calendar_today_outlined, size: 16),
                    label: Text(
                      _deadline != null
                          ? DateFormatter.formatDayMonthYear(_deadline!)
                          : 'Atur Tenggat (Opsional)',
                    ),
                  ),
                ),
                if (_deadline != null)
                  IconButton(
                    tooltip: 'Hapus tenggat',
                    onPressed: () => setState(() => _deadline = null),
                    icon: const Icon(Icons.close_rounded),
                  ),
              ],
            ),
            if (_errorMsg != null) ...[
              const SizedBox(height: AppTokens.space12),
              Text(
                _errorMsg!,
                style: textTheme.bodySmall?.copyWith(color: palette.danger),
              ),
            ],
            const SizedBox(height: AppTokens.space24),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: palette.fabAccent,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              onPressed: _saving
                  ? null
                  : () async {
                      if (!(_formKey.currentState?.validate() ?? false)) {
                        return;
                      }
                      setState(() {
                        _saving = true;
                        _errorMsg = null;
                      });
                      final nav = Navigator.of(context);
                      final focusScope = FocusScope.of(context);
                      final title =
                          InputValidators.sanitizeTargetTitle(_titleCtrl.text);
                      final target =
                          InputValidators.parseKeypadAmount(_amountCtrl.text);

                      final notifier =
                          ref.read(savingsPocketsControllerProvider.notifier);
                      final err = isEdit
                          ? await notifier.updatePocket(
                              widget.editing!.copyWith(
                                title: title,
                                targetAmount: target,
                                deadline: _deadline,
                                clearDeadline: _deadline == null,
                                iconKey: _iconKey,
                                colorHex: _colorHex,
                              ),
                            )
                          : await notifier.createPocket(
                              title: title,
                              targetAmount: target,
                              deadline: _deadline,
                              iconKey: _iconKey,
                              colorHex: _colorHex,
                            );

                      if (!mounted) return;
                      if (err != null) {
                        setState(() {
                          _saving = false;
                          _errorMsg = err;
                        });
                        return;
                      }
                      focusScope.unfocus();
                      nav.pop();
                      widget.hostMessenger?.showSnackBar(
                        SnackBar(
                          content: Text(
                            isEdit
                                ? 'Kantong "$title" berhasil diperbarui.'
                                : 'Kantong "$title" berhasil dibuat.',
                          ),
                        ),
                      );
                    },
              child: _saving
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : Text(
                      isEdit ? 'Simpan Perubahan' : 'Buat Kantong',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AllocatePocketSheet extends ConsumerStatefulWidget {
  const _AllocatePocketSheet({
    required this.pocket,
    required this.totalBalance,
    required this.isWithdraw,
    required this.hostMessenger,
  });

  final SavingsPocket pocket;
  final double totalBalance;
  final bool isWithdraw;
  final ScaffoldMessengerState? hostMessenger;

  @override
  ConsumerState<_AllocatePocketSheet> createState() =>
      _AllocatePocketSheetState();
}

class _AllocatePocketSheetState extends ConsumerState<_AllocatePocketSheet> {
  final _formKey = GlobalKey<FormState>();
  final _amountCtrl = TextEditingController();
  bool _saving = false;
  String? _errorMsg;

  @override
  void dispose() {
    _amountCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final textTheme = Theme.of(context).textTheme;
    final pocketsState = ref.watch(savingsPocketsControllerProvider);
    final maxAvailable = widget.isWithdraw
        ? widget.pocket.allocatedAmount
        : pocketsState.unallocatedBalance(widget.totalBalance);

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        AppTokens.space24,
        AppTokens.space16,
        AppTokens.space24,
        MediaQuery.viewInsetsOf(context).bottom + AppTokens.space24,
      ),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              widget.isWithdraw
                  ? 'Tarik Dana dari "${widget.pocket.title}"'
                  : 'Isi Dana ke "${widget.pocket.title}"',
              style: textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            Text(
              widget.isWithdraw
                  ? 'Dana di kantong ini: ${CurrencyFormatter.formatIdr(maxAvailable)}'
                  : 'Saldo bebas tersedia: ${CurrencyFormatter.formatIdr(maxAvailable)}',
              style: textTheme.bodySmall?.copyWith(color: palette.inkSecondary),
            ),
            const SizedBox(height: AppTokens.space16),
            TextFormField(
              controller: _amountCtrl,
              keyboardType: TextInputType.number,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                ThousandsSeparatorInputFormatter(),
              ],
              decoration: const InputDecoration(
                labelText: 'Nominal (Rp)',
                prefixText: 'Rp ',
              ),
              validator: (v) {
                final amount = InputValidators.parseKeypadAmount(v ?? '');
                final basic = InputValidators.validateAmount(amount);
                if (basic != null) return basic;
                if (amount > maxAvailable) {
                  return widget.isWithdraw
                      ? 'Melebihi dana di kantong ini.'
                      : 'Melebihi saldo bebas yang tersedia.';
                }
                return null;
              },
            ),
            const SizedBox(height: AppTokens.space12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final quick in [50000.0, 100000.0, 500000.0])
                  if (quick <= maxAvailable)
                    ActionChip(
                      label: Text(
                        CurrencyFormatter.formatCompactIdr(quick),
                      ),
                      onPressed: () {
                        _amountCtrl.text = CurrencyFormatter.formatPlainNumber(
                          quick.round(),
                        );
                      },
                    ),
                if (maxAvailable > 0)
                  ActionChip(
                    label: const Text('Maksimal'),
                    onPressed: () {
                      _amountCtrl.text = CurrencyFormatter.formatPlainNumber(
                        maxAvailable.round(),
                      );
                    },
                  ),
              ],
            ),
            if (_errorMsg != null) ...[
              const SizedBox(height: AppTokens.space12),
              Text(
                _errorMsg!,
                style: textTheme.bodySmall?.copyWith(color: palette.danger),
              ),
            ],
            const SizedBox(height: AppTokens.space24),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: palette.fabAccent,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              onPressed: _saving
                  ? null
                  : () async {
                      if (!(_formKey.currentState?.validate() ?? false)) {
                        return;
                      }
                      setState(() {
                        _saving = true;
                        _errorMsg = null;
                      });
                      final nav = Navigator.of(context);
                      final focusScope = FocusScope.of(context);
                      final amount =
                          InputValidators.parseKeypadAmount(_amountCtrl.text);
                      final delta = widget.isWithdraw ? -amount : amount;
                      final err = await ref
                          .read(savingsPocketsControllerProvider.notifier)
                          .allocateFunds(
                            pocket: widget.pocket,
                            delta: delta,
                            totalBalance: widget.totalBalance,
                          );
                      if (!mounted) return;
                      if (err != null) {
                        setState(() {
                          _saving = false;
                          _errorMsg = err;
                        });
                        return;
                      }
                      focusScope.unfocus();
                      nav.pop();
                      widget.hostMessenger?.showSnackBar(
                        SnackBar(
                          content: Text(
                            widget.isWithdraw
                                ? 'Dana berhasil ditarik ke saldo bebas.'
                                : 'Dana berhasil dialokasikan ke "${widget.pocket.title}".',
                          ),
                        ),
                      );
                    },
              child: _saving
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : Text(
                      widget.isWithdraw ? 'Tarik Dana' : 'Alokasikan Dana',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
