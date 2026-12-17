import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/validators.dart';
import '../application/transaction_templates_controller.dart';
import '../application/transactions_controller.dart';
import '../domain/transaction_category.dart';
import '../domain/transaction_template.dart';

class TransactionTemplatesStrip extends ConsumerStatefulWidget {
  const TransactionTemplatesStrip({super.key});

  @override
  ConsumerState<TransactionTemplatesStrip> createState() =>
      _TransactionTemplatesStripState();
}

class _TransactionTemplatesStripState
    extends ConsumerState<TransactionTemplatesStrip> {
  String? _busyTemplateId;

  Future<void> _recordFromTemplate(TransactionTemplate template) async {
    if (_busyTemplateId != null) return;
    setState(() => _busyTemplateId = template.id);
    final messenger = ScaffoldMessenger.maybeOf(context);

    final result =
        await ref.read(transactionsControllerProvider.notifier).createTransaction(
              type: template.type,
              amount: template.amount,
              category: template.category,
              note: template.note ?? template.title,
              occurredAt: DateTime.now(),
              validateBalance: true,
            );

    if (!mounted) return;
    setState(() => _busyTemplateId = null);

    messenger?.showSnackBar(
      SnackBar(
        content: Text(
          result.success
              ? 'Tercatat: ${template.title} (${CurrencyFormatter.formatIdr(template.amount)})'
              : (result.errorMessage ?? 'Gagal mencatat transaksi.'),
        ),
      ),
    );
  }

  Future<void> _confirmDelete(TransactionTemplate template) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTokens.radiusLg),
        ),
        title: const Text('Hapus Template?'),
        content: Text('Template "${template.title}" akan dihapus.'),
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
    if (confirmed == true) {
      await ref
          .read(transactionTemplatesControllerProvider.notifier)
          .deleteTemplate(template.id);
    }
  }

  Future<void> _showCreateTemplateSheet() async {
    await showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => _CreateTemplateSheet(
        hostMessenger: ScaffoldMessenger.maybeOf(context),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final templates = ref.watch(transactionTemplatesControllerProvider);
    final palette = context.palette;
    final textTheme = Theme.of(context).textTheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Template Rutin (1-Tap)',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.2,
                ),
              ),
            ),
            TextButton.icon(
              key: const Key('add_template_button'),
              onPressed: _showCreateTemplateSheet,
              icon: const Icon(Icons.bolt_rounded, size: 18),
              label: const Text('Tambah'),
            ),
          ],
        ),
        const SizedBox(height: AppTokens.space4),
        if (templates.isEmpty)
          InkWell(
            onTap: _showCreateTemplateSheet,
            borderRadius: BorderRadius.circular(16),
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppTokens.space16,
                vertical: AppTokens.space12,
              ),
              decoration: BoxDecoration(
                color: palette.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: palette.border.withValues(alpha: 0.8),
                ),
              ),
              child: Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: palette.sageSurface,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      Icons.flash_on_rounded,
                      size: 18,
                      color: palette.sageText,
                    ),
                  ),
                  const SizedBox(width: AppTokens.space12),
                  Expanded(
                    child: Text(
                      'Buat template seperti Setoran Gaji atau Bayar Kos untuk catat 1 ketuk.',
                      style: textTheme.bodySmall?.copyWith(
                        color: palette.inkSecondary,
                      ),
                    ),
                  ),
                  Icon(
                    Icons.chevron_right_rounded,
                    color: palette.inkSecondary,
                  ),
                ],
              ),
            ),
          )
        else
          SizedBox(
            height: 84,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: templates.length,
              separatorBuilder: (_, _) => const SizedBox(width: AppTokens.space10),
              itemBuilder: (context, index) {
                final item = templates[index];
                final isBusy = _busyTemplateId == item.id;
                final accent = item.isSaving ? palette.sageText : palette.danger;

                return Material(
                  color: Colors.transparent,
                  child: InkWell(
                    key: Key('template_card_${item.id}'),
                    onTap: isBusy ? null : () => _recordFromTemplate(item),
                    onLongPress: () => _confirmDelete(item),
                    borderRadius: BorderRadius.circular(16),
                    child: Container(
                      width: 168,
                      padding: const EdgeInsets.all(AppTokens.space12),
                      decoration: BoxDecoration(
                        color: palette.surface,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: palette.border.withValues(alpha: 0.8),
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: isDark
                                ? Colors.black.withValues(alpha: 0.25)
                                : const Color(0x06000000),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              Icon(
                                item.categoryInfo.icon,
                                size: 16,
                                color: accent,
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  item.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: textTheme.labelMedium?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              if (isBusy)
                                const SizedBox(
                                  width: 12,
                                  height: 12,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 1.8,
                                  ),
                                ),
                            ],
                          ),
                          Text(
                            '${item.isSaving ? '+' : '-'} '
                            '${CurrencyFormatter.formatIdr(item.amount)}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: textTheme.titleSmall?.copyWith(
                              color: accent,
                              fontWeight: FontWeight.w800,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
      ],
    );
  }
}

class _CreateTemplateSheet extends ConsumerStatefulWidget {
  const _CreateTemplateSheet({required this.hostMessenger});

  final ScaffoldMessengerState? hostMessenger;

  @override
  ConsumerState<_CreateTemplateSheet> createState() =>
      _CreateTemplateSheetState();
}

class _CreateTemplateSheetState extends ConsumerState<_CreateTemplateSheet> {
  final _formKey = GlobalKey<FormState>();
  final _titleCtrl = TextEditingController();
  final _amountCtrl = TextEditingController();
  TransactionType _type = TransactionType.saving;
  late String _category;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _category = TransactionCategory.forType(_type).first.code;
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
    final categories = TransactionCategory.forType(_type);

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
              'Buat Template Rutin',
              style: textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: AppTokens.space16),
            SegmentedButton<TransactionType>(
              segments: const [
                ButtonSegment(
                  value: TransactionType.saving,
                  label: Text('Tabungan'),
                  icon: Icon(Icons.savings_outlined, size: 16),
                ),
                ButtonSegment(
                  value: TransactionType.expense,
                  label: Text('Pengeluaran'),
                  icon: Icon(Icons.receipt_long_outlined, size: 16),
                ),
              ],
              selected: {_type},
              onSelectionChanged: (sel) {
                if (sel.isEmpty) return;
                setState(() {
                  _type = sel.first;
                  _category = TransactionCategory.forType(_type).first.code;
                });
              },
            ),
            const SizedBox(height: AppTokens.space16),
            TextFormField(
              controller: _titleCtrl,
              maxLength: 40,
              decoration: const InputDecoration(
                labelText: 'Nama Template (mis. Setoran Gaji, Bayar Kos)',
                counterText: '',
              ),
              validator: (v) => (v == null || v.trim().isEmpty)
                  ? 'Nama template wajib diisi.'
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
                labelText: 'Nominal Tetap (Rp)',
                prefixText: 'Rp ',
              ),
              validator: (v) => InputValidators.validateAmount(
                InputValidators.parseKeypadAmount(v ?? ''),
              ),
            ),
            const SizedBox(height: AppTokens.space16),
            Text(
              'Kategori',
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
                for (final cat in categories)
                  ChoiceChip(
                    selected: _category == cat.code,
                    avatar: Icon(cat.icon, size: 16),
                    label: Text(cat.label),
                    onSelected: (_) => setState(() => _category = cat.code),
                  ),
              ],
            ),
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
                      setState(() => _saving = true);
                      final nav = Navigator.of(context);
                      final focusScope = FocusScope.of(context);
                      final title = _titleCtrl.text.trim();
                      final amount =
                          InputValidators.parseKeypadAmount(_amountCtrl.text);

                      await ref
                          .read(transactionTemplatesControllerProvider.notifier)
                          .addTemplate(
                            title: title,
                            type: _type,
                            amount: amount,
                            category: _category,
                          );

                      if (!mounted) return;
                      focusScope.unfocus();
                      nav.pop();
                      widget.hostMessenger?.showSnackBar(
                        SnackBar(
                          content: Text('Template "$title" siap dipakai 1-Tap.'),
                        ),
                      );
                    },
              child: const Text(
                'Simpan Template',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
