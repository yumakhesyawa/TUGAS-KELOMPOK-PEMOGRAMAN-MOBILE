import 'package:material_ui/material_ui.dart';

import '../../services/penarikan_service.dart';
import '../../utils/format_helper.dart';
import '../riwayat/riwayat_page.dart';
import 'form_penarikan_page.dart';

class PenarikanPage extends StatefulWidget {
  final int? initialNasabahId;

  const PenarikanPage({super.key, this.initialNasabahId});

  @override
  State<PenarikanPage> createState() => _PenarikanPageState();
}

class _PenarikanPageState extends State<PenarikanPage> {
  final _penarikanService = PenarikanService();
  final _searchController = TextEditingController();

  List<PenarikanWithNasabah> _penarikanList = [];
  String _searchQuery = '';
  bool _isLoading = true;
  bool _hasChanges = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadPenarikan();
    if (widget.initialNasabahId != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _bukaFormPenarikan(nasabahId: widget.initialNasabahId);
        }
      });
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadPenarikan({String? query}) async {
    final keyword = query ?? _searchQuery;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final results = await _penarikanService.getAllPenarikanWithNasabah(
        keyword: keyword,
      );
      if (!mounted) return;
      setState(() {
        _penarikanList = results;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Gagal memuat transaksi penarikan: $e';
        _isLoading = false;
      });
    }
  }

  void _onSearchChanged(String value) {
    setState(() {
      _searchQuery = value;
    });
    _loadPenarikan(query: value);
  }

  void _clearSearch() {
    _searchController.clear();
    _onSearchChanged('');
  }

  Future<void> _bukaFormPenarikan({int? nasabahId}) async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => FormPenarikanPage(initialNasabahId: nasabahId),
      ),
    );

    if (saved == true && mounted) {
      _hasChanges = true;
      await _loadPenarikan();
      if (!mounted) return;
      _showSnackBar('Transaksi penarikan berhasil disimpan.');
    }
  }

  Future<void> _konfirmasiHapus(PenarikanWithNasabah item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        final colorScheme = Theme.of(dialogContext).colorScheme;
        return AlertDialog(
          title: const Text('Hapus Transaksi Penarikan'),
          content: Text(
            'Hapus penarikan sebesar ${FormatHelper.formatRupiah(item.jumlah)} '
            'milik "${item.namaNasabah}" pada '
            '${FormatHelper.formatTanggalDisplay(item.tanggal)}?\n\n'
            'Data nasabah tidak akan ikut terhapus dan saldo akan dihitung ulang secara otomatis.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              style: FilledButton.styleFrom(
                backgroundColor: colorScheme.error,
                foregroundColor: colorScheme.onError,
              ),
              child: const Text('Hapus'),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) return;

    try {
      await _penarikanService.deletePenarikan(item.id);
      if (!mounted) return;
      _hasChanges = true;
      await _loadPenarikan();
      if (!mounted) return;
      _showSnackBar('Transaksi penarikan berhasil dihapus.');
    } catch (e) {
      if (!mounted) return;
      _showSnackBar('Gagal menghapus transaksi penarikan: $e', isError: true);
    }
  }

  void _tampilkanDetail(PenarikanWithNasabah item) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Detail Transaksi Penarikan',
                  style: textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 16),
                _DetailRow(label: 'ID Transaksi', value: '#${item.id}'),
                _DetailRow(label: 'Nama Nasabah', value: item.namaNasabah),
                _DetailRow(
                  label: 'Tanggal',
                  value: FormatHelper.formatTanggalDisplay(item.tanggal),
                ),
                _DetailRow(
                  label: 'Nominal Penarikan',
                  value: FormatHelper.formatRupiah(item.jumlah),
                  valueColor: colorScheme.error,
                  isBold: true,
                ),
                const SizedBox(height: 20),
                OutlinedButton.icon(
                  onPressed: () {
                    Navigator.of(sheetContext).pop();
                    _konfirmasiHapus(item);
                  },
                  icon: Icon(Icons.delete_outline, color: colorScheme.error),
                  label: Text(
                    'Hapus Transaksi',
                    style: TextStyle(color: colorScheme.error),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showSnackBar(String message, {bool isError = false}) {
    final colorScheme = Theme.of(context).colorScheme;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: isError ? colorScheme.error : colorScheme.primary,
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) {
          Navigator.of(context).pop(_hasChanges);
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text(
            'Penarikan Saldo',
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
          actions: [
            IconButton(
              onPressed: () async {
                final changed = await Navigator.of(context).push<bool>(
                  MaterialPageRoute<bool>(
                    builder: (_) => const RiwayatPage(initialTabIndex: 0),
                  ),
                );
                if (changed == true && mounted) {
                  _hasChanges = true;
                  await _loadPenarikan();
                }
              },
              tooltip: 'Riwayat Penarikan',
              icon: const Icon(Icons.history),
            ),
            IconButton(
              onPressed: _isLoading ? null : () => _loadPenarikan(),
              tooltip: 'Muat ulang',
              icon: const Icon(Icons.refresh),
            ),
          ],
        ),
        body: Column(
          children: [
            Container(
              color: colorScheme.surface,
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
              child: TextField(
                controller: _searchController,
                onChanged: _onSearchChanged,
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  hintText: 'Cari nama nasabah...',
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: _searchQuery.isNotEmpty
                      ? IconButton(
                          onPressed: _clearSearch,
                          tooltip: 'Kosongkan pencarian',
                          icon: const Icon(Icons.clear),
                        )
                      : null,
                  filled: true,
                  fillColor: colorScheme.surfaceContainerLowest,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(color: colorScheme.outlineVariant),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(
                      color: colorScheme.outlineVariant.withValues(alpha: 0.7),
                    ),
                  ),
                ),
              ),
            ),
            Expanded(child: _buildBody(context)),
          ],
        ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () => _bukaFormPenarikan(),
          icon: const Icon(Icons.payments_outlined),
          label: const Text('Tarik Saldo'),
        ),
      ),
    );
  }

  Widget _buildBody(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_errorMessage != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.error_outline, size: 48, color: colorScheme.error),
                  const SizedBox(height: 12),
                  Text(
                    _errorMessage!,
                    textAlign: TextAlign.center,
                    style: textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    onPressed: () => _loadPenarikan(),
                    icon: const Icon(Icons.refresh),
                    label: const Text('Coba Lagi'),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    if (_penarikanList.isEmpty) {
      final isSearching = _searchQuery.trim().isNotEmpty;
      return RefreshIndicator(
        onRefresh: () => _loadPenarikan(),
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            const SizedBox(height: 48),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      isSearching ? Icons.search_off : Icons.payments_outlined,
                      size: 52,
                      color: colorScheme.primary,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      isSearching
                          ? 'Transaksi tidak ditemukan'
                          : 'Belum ada transaksi penarikan',
                      style: textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      isSearching
                          ? 'Tidak ada penarikan atas nama "${_searchQuery.trim()}".'
                          : 'Tekan tombol Tarik Saldo untuk mencatat penarikan uang nasabah.',
                      textAlign: TextAlign.center,
                      style: textTheme.bodyMedium?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 16),
                    if (isSearching)
                      OutlinedButton.icon(
                        onPressed: _clearSearch,
                        icon: const Icon(Icons.clear),
                        label: const Text('Reset Pencarian'),
                      )
                    else
                      FilledButton.icon(
                        onPressed: () => _bukaFormPenarikan(),
                        icon: const Icon(Icons.payments_outlined),
                        label: const Text('Tambah Penarikan'),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () => _loadPenarikan(),
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 88),
        itemCount: _penarikanList.length,
        separatorBuilder: (_, _) => const SizedBox(height: 10),
        itemBuilder: (context, index) {
          final item = _penarikanList[index];
          return Card(
            child: ListTile(
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 6,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              onTap: () => _tampilkanDetail(item),
              leading: Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: colorScheme.errorContainer.withValues(alpha: 0.6),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.arrow_upward_rounded,
                  color: colorScheme.error,
                ),
              ),
              title: Text(
                item.namaNasabah,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              subtitle: Text(FormatHelper.formatTanggalDisplay(item.tanggal)),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    FormatHelper.formatRupiah(item.jumlah),
                    style: textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: colorScheme.error,
                    ),
                  ),
                  IconButton(
                    onPressed: () => _konfirmasiHapus(item),
                    tooltip: 'Hapus transaksi',
                    visualDensity: VisualDensity.compact,
                    icon: Icon(
                      Icons.delete_outline,
                      size: 20,
                      color: colorScheme.error,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;
  final bool isBold;

  const _DetailRow({
    required this.label,
    required this.value,
    this.valueColor,
    this.isBold = false,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: textTheme.bodyMedium?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(width: 16),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: textTheme.bodyMedium?.copyWith(
                color: valueColor ?? colorScheme.onSurface,
                fontWeight: isBold ? FontWeight.w800 : FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
