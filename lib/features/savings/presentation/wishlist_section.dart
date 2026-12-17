import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/validators.dart';
import '../../transactions/application/transactions_controller.dart';
import '../../transactions/domain/transaction_category.dart';
import '../application/savings_pockets_controller.dart';
import '../application/wishlist_controller.dart';
import '../domain/wishlist_item.dart';

class WishlistSection extends ConsumerWidget {
  const WishlistSection({
    super.key,
    required this.totalBalance,
  });

  final double totalBalance;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final items = ref.watch(wishlistControllerProvider);
    final palette = context.palette;
    final textTheme = Theme.of(context).textTheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final pendingCount = items.where((i) => !i.isPurchased).length;
    final previewItems = items.take(3).toList();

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
                      'Wishlist Keinginan',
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
                      '$pendingCount',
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
              key: const Key('add_wishlist_button'),
              onPressed: () => _showWishlistForm(context),
              icon: const Icon(Icons.favorite_border_rounded, size: 18),
              label: const Text('Tambah'),
            ),
          ],
        ),
        const SizedBox(height: AppTokens.space8),
        if (items.isEmpty)
          Container(
            padding: const EdgeInsets.all(AppTokens.space16),
            decoration: BoxDecoration(
              color: palette.surface,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: palette.border.withValues(alpha: 0.8)),
            ),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: palette.sageSurface,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    Icons.shopping_bag_outlined,
                    size: 20,
                    color: palette.sageText,
                  ),
                ),
                const SizedBox(width: AppTokens.space12),
                Expanded(
                  child: Text(
                    'Catat barang impian & harganya (mis. Sepatu Running Rp 300.000).',
                    style: textTheme.bodySmall?.copyWith(
                      color: palette.inkSecondary,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                OutlinedButton(
                  onPressed: () => _showWishlistForm(context),
                  child: const Text('Isi'),
                ),
              ],
            ),
          )
        else
          Container(
            decoration: BoxDecoration(
              color: palette.surface,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: palette.border.withValues(alpha: 0.8)),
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
              children: [
                for (int i = 0; i < previewItems.length; i++) ...[
                  _CompactWishlistTile(
                    item: previewItems[i],
                    totalBalance: totalBalance,
                    onTap: () => _showItemActions(
                      context,
                      ref,
                      previewItems[i],
                      totalBalance,
                    ),
                  ),
                  if (i < previewItems.length - 1 || items.length > 3)
                    Divider(
                      height: 1,
                      indent: AppTokens.space16,
                      endIndent: AppTokens.space16,
                      color: palette.border.withValues(alpha: 0.6),
                    ),
                ],
                if (items.length > 3)
                  InkWell(
                    borderRadius: const BorderRadius.vertical(
                      bottom: Radius.circular(20),
                    ),
                    onTap: () => _showAllWishlist(context, totalBalance),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            'Lihat Semua (${items.length} Wishlist)',
                            style: textTheme.labelLarge?.copyWith(
                              color: palette.sageText,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(width: 4),
                          Icon(
                            Icons.chevron_right_rounded,
                            size: 18,
                            color: palette.sageText,
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }

  static Future<void> _showWishlistForm(
    BuildContext context, {
    WishlistItem? editing,
  }) async {
    await showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => _WishlistFormSheet(
        editing: editing,
        hostMessenger: ScaffoldMessenger.maybeOf(context),
      ),
    );
  }

  static Future<void> _showAllWishlist(
    BuildContext context,
    double totalBalance,
  ) async {
    await showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => _AllWishlistSheet(
        totalBalance: totalBalance,
        hostMessenger: ScaffoldMessenger.maybeOf(context),
      ),
    );
  }

  static Future<void> _showItemActions(
    BuildContext context,
    WidgetRef ref,
    WishlistItem item,
    double totalBalance,
  ) async {
    final messenger = ScaffoldMessenger.maybeOf(context);
    final action = await showModalBottomSheet<String>(
      context: context,
      useRootNavigator: true,
      useSafeArea: true,
      builder: (sheetCtx) {
        final palette = sheetCtx.palette;
        final textTheme = Theme.of(sheetCtx).textTheme;
        return Padding(
          padding: const EdgeInsets.fromLTRB(
            AppTokens.space16,
            AppTokens.space16,
            AppTokens.space16,
            AppTokens.space24,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.title,
                            style: textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            CurrencyFormatter.formatIdr(item.price),
                            style: textTheme.bodySmall?.copyWith(
                              color: palette.sageText,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: item.priority.color.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(AppTokens.radiusPill),
                      ),
                      child: Text(
                        item.priority.label,
                        style: textTheme.labelSmall?.copyWith(
                          color: item.priority.color,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppTokens.space12),
              if (!item.isPurchased) ...[
                ListTile(
                  leading: Icon(Icons.savings_outlined, color: palette.sageText),
                  title: const Text('Jadikan Kantong Impian'),
                  onTap: () => Navigator.of(sheetCtx).pop('pocket'),
                ),
                ListTile(
                  leading: Icon(
                    Icons.check_circle_outline_rounded,
                    color: palette.sageText,
                  ),
                  title: const Text('Tandai Sudah Beli'),
                  onTap: () => Navigator.of(sheetCtx).pop('purchase'),
                ),
              ] else
                ListTile(
                  leading: Icon(Icons.undo_rounded, color: palette.inkPrimary),
                  title: const Text('Kembalikan ke Daftar Wishlist'),
                  onTap: () => Navigator.of(sheetCtx).pop('unpurchase'),
                ),
              ListTile(
                leading: Icon(Icons.edit_outlined, color: palette.inkPrimary),
                title: const Text('Ubah Wishlist'),
                onTap: () => Navigator.of(sheetCtx).pop('edit'),
              ),
              ListTile(
                leading: Icon(Icons.delete_outline_rounded, color: palette.danger),
                title: Text(
                  'Hapus Wishlist',
                  style: TextStyle(color: palette.danger),
                ),
                onTap: () => Navigator.of(sheetCtx).pop('delete'),
              ),
            ],
          ),
        );
      },
    );

    if (action == null || !context.mounted) return;
    switch (action) {
      case 'pocket':
        final err = await ref
            .read(savingsPocketsControllerProvider.notifier)
            .createPocket(
              title: item.title,
              targetAmount: item.price,
              iconKey: 'gift',
            );
        messenger?.showSnackBar(
          SnackBar(
            content: Text(
              err ?? '"${item.title}" berhasil dijadikan Kantong Impian!',
            ),
          ),
        );
      case 'purchase':
        await _handlePurchase(context, ref, item, messenger);
      case 'unpurchase':
        await ref
            .read(wishlistControllerProvider.notifier)
            .togglePurchased(item.id);
      case 'edit':
        await _showWishlistForm(context, editing: item);
      case 'delete':
        await ref.read(wishlistControllerProvider.notifier).deleteItem(item.id);
        messenger?.showSnackBar(
          SnackBar(content: Text('"${item.title}" dihapus dari Wishlist.')),
        );
    }
  }

  static Future<void> _handlePurchase(
    BuildContext context,
    WidgetRef ref,
    WishlistItem item,
    ScaffoldMessengerState? messenger,
  ) async {
    final choice = await showDialog<String>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTokens.radiusLg),
        ),
        title: Text('Sudah Beli "${item.title}"?'),
        content: Text(
          'Harga: ${CurrencyFormatter.formatIdr(item.price)}.\n\n'
          'Apakah kamu ingin sekaligus mencatatnya sebagai pengeluaran agar saldo otomatis terpotong?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogCtx).pop('cancel'),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogCtx).pop('mark_only'),
            child: const Text('Tandai Saja'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogCtx).pop('record_expense'),
            child: const Text('Catat Pengeluaran'),
          ),
        ],
      ),
    );

    if (choice == null || choice == 'cancel') return;

    if (choice == 'record_expense') {
      final result = await ref
          .read(transactionsControllerProvider.notifier)
          .createTransaction(
            type: TransactionType.expense,
            amount: item.price,
            category: 'shopping',
            note: 'Wishlist: ${item.title}',
            occurredAt: DateTime.now(),
            validateBalance: true,
          );
      if (!result.success) {
        messenger?.showSnackBar(
          SnackBar(
            content: Text(
              result.errorMessage ??
                  'Saldo belum cukup untuk mencatat pengeluaran.',
            ),
          ),
        );
        return;
      }
    }

    await ref.read(wishlistControllerProvider.notifier).togglePurchased(item.id);
    messenger?.showSnackBar(
      SnackBar(
        content: Text(
          choice == 'record_expense'
              ? '"${item.title}" ditandai terbeli & tercatat di Riwayat.'
              : '"${item.title}" ditandai sudah terbeli!',
        ),
      ),
    );
  }
}

class _CompactWishlistTile extends StatelessWidget {
  const _CompactWishlistTile({
    required this.item,
    required this.totalBalance,
    required this.onTap,
  });

  final WishlistItem item;
  final double totalBalance;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final textTheme = Theme.of(context).textTheme;
    final canAfford = item.canAfford(totalBalance);
    final ratio = item.affordabilityRatio(totalBalance);
    final shortage = item.shortage(totalBalance);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppTokens.space16,
          vertical: 12,
        ),
        child: Column(
          children: [
            Row(
              children: [
                Container(
                  width: 9,
                  height: 9,
                  decoration: BoxDecoration(
                    color: item.isPurchased
                        ? palette.inkSecondary
                        : item.priority.color,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                          decoration: item.isPurchased
                              ? TextDecoration.lineThrough
                              : null,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        item.isPurchased
                            ? 'Sudah terbeli'
                            : (canAfford
                                ? 'Saldo Cukup!'
                                : 'Kurang ${CurrencyFormatter.formatCompactIdr(shortage)}'),
                        style: textTheme.bodySmall?.copyWith(
                          color: item.isPurchased
                              ? palette.inkSecondary
                              : (canAfford
                                  ? palette.sageText
                                  : palette.inkSecondary),
                          fontSize: 11,
                          fontWeight:
                              canAfford ? FontWeight.w700 : FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  CurrencyFormatter.formatIdr(item.price),
                  style: textTheme.titleSmall?.copyWith(
                    color: item.isPurchased
                        ? palette.inkSecondary
                        : palette.inkPrimary,
                    fontWeight: FontWeight.w800,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                const SizedBox(width: 4),
                Icon(
                  Icons.chevron_right_rounded,
                  size: 18,
                  color: palette.inkSecondary,
                ),
              ],
            ),
            if (!item.isPurchased) ...[
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(AppTokens.radiusFull),
                child: LinearProgressIndicator(
                  value: ratio,
                  minHeight: 4,
                  backgroundColor: palette.surfaceSubtle,
                  valueColor: AlwaysStoppedAnimation<Color>(
                    canAfford ? palette.sageFill : item.priority.color,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _AllWishlistSheet extends ConsumerWidget {
  const _AllWishlistSheet({
    required this.totalBalance,
    required this.hostMessenger,
  });

  final double totalBalance;
  final ScaffoldMessengerState? hostMessenger;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final items = ref.watch(wishlistControllerProvider);
    final palette = context.palette;
    final textTheme = Theme.of(context).textTheme;

    return DraggableScrollableSheet(
      initialChildSize: 0.75,
      minChildSize: 0.45,
      maxChildSize: 0.92,
      expand: false,
      builder: (_, scrollCtrl) => Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 12, 8),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Semua Wishlist (${items.length})',
                    style: textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: () => WishlistSection._showWishlistForm(context),
                  icon: const Icon(Icons.add_rounded),
                ),
              ],
            ),
          ),
          Divider(height: 1, color: palette.border),
          Expanded(
            child: ListView.separated(
              controller: scrollCtrl,
              itemCount: items.length,
              separatorBuilder: (_, _) =>
                  Divider(height: 1, color: palette.border.withValues(alpha: 0.6)),
              itemBuilder: (_, idx) => _CompactWishlistTile(
                item: items[idx],
                totalBalance: totalBalance,
                onTap: () => WishlistSection._showItemActions(
                  context,
                  ref,
                  items[idx],
                  totalBalance,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _WishlistFormSheet extends ConsumerStatefulWidget {
  const _WishlistFormSheet({
    this.editing,
    required this.hostMessenger,
  });

  final WishlistItem? editing;
  final ScaffoldMessengerState? hostMessenger;

  @override
  ConsumerState<_WishlistFormSheet> createState() => _WishlistFormSheetState();
}

class _WishlistFormSheetState extends ConsumerState<_WishlistFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleCtrl;
  late final TextEditingController _priceCtrl;
  late final TextEditingController _noteCtrl;
  late WishlistPriority _priority;

  @override
  void initState() {
    super.initState();
    final e = widget.editing;
    _titleCtrl = TextEditingController(text: e?.title ?? '');
    _priceCtrl = TextEditingController(
      text: e != null && e.price > 0
          ? CurrencyFormatter.formatPlainNumber(e.price.round())
          : '',
    );
    _noteCtrl = TextEditingController(text: e?.note ?? '');
    _priority = e?.priority ?? WishlistPriority.medium;
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _priceCtrl.dispose();
    _noteCtrl.dispose();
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
              isEdit ? 'Ubah Wishlist' : 'Tambah Wishlist Keinginan',
              style: textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: AppTokens.space16),
            TextFormField(
              controller: _titleCtrl,
              maxLength: 60,
              decoration: const InputDecoration(
                labelText: 'Nama Barang / Keinginan (mis. Sepatu Running)',
                counterText: '',
              ),
              validator: (v) => (v == null || v.trim().isEmpty)
                  ? 'Nama keinginan wajib diisi.'
                  : null,
            ),
            const SizedBox(height: AppTokens.space12),
            TextFormField(
              controller: _priceCtrl,
              keyboardType: TextInputType.number,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                ThousandsSeparatorInputFormatter(),
              ],
              decoration: const InputDecoration(
                labelText: 'Harga Perkiraan (Rp)',
                prefixText: 'Rp ',
              ),
              validator: (v) => InputValidators.validateAmount(
                InputValidators.parseKeypadAmount(v ?? ''),
              ),
            ),
            const SizedBox(height: AppTokens.space12),
            TextFormField(
              controller: _noteCtrl,
              maxLength: 100,
              decoration: const InputDecoration(
                labelText: 'Catatan / Toko (Opsional)',
                counterText: '',
              ),
            ),
            const SizedBox(height: AppTokens.space16),
            Text(
              'Tingkat Prioritas',
              style: textTheme.labelMedium?.copyWith(
                color: palette.inkSecondary,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: AppTokens.space8),
            Wrap(
              spacing: 8,
              children: [
                for (final p in WishlistPriority.values)
                  ChoiceChip(
                    selected: _priority == p,
                    label: Text(p.label),
                    onSelected: (_) => setState(() => _priority = p),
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
              onPressed: () async {
                if (!(_formKey.currentState?.validate() ?? false)) return;
                final nav = Navigator.of(context);
                final focusScope = FocusScope.of(context);
                final title = _titleCtrl.text.trim();
                final price =
                    InputValidators.parseKeypadAmount(_priceCtrl.text);
                final note = _noteCtrl.text.trim();

                final notifier = ref.read(wishlistControllerProvider.notifier);
                if (isEdit) {
                  await notifier.updateItem(
                    widget.editing!.copyWith(
                      title: title,
                      price: price,
                      priority: _priority,
                      note: note.isEmpty ? null : note,
                      clearNote: note.isEmpty,
                    ),
                  );
                } else {
                  await notifier.addItem(
                    title: title,
                    price: price,
                    priority: _priority,
                    note: note.isEmpty ? null : note,
                  );
                }

                if (!mounted) return;
                focusScope.unfocus();
                nav.pop();
                widget.hostMessenger?.showSnackBar(
                  SnackBar(
                    content: Text(
                      isEdit
                          ? 'Wishlist "$title" diperbarui.'
                          : '"$title" ditambahkan ke Wishlist.',
                    ),
                  ),
                );
              },
              child: Text(
                isEdit ? 'Simpan Perubahan' : 'Simpan Wishlist',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
