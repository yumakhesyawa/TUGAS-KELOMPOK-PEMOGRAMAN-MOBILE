import 'package:material_ui/material_ui.dart';

import '../../services/penarikan_service.dart';
import '../../services/setoran_service.dart';
import '../../utils/format_helper.dart';

/// Halaman riwayat bersama untuk transaksi Penarikan dan Setoran.
/// Kedua tab menampilkan data langsung dari SQLite terbaru ke terlama.
class RiwayatPage extends StatefulWidget {
  final int initialTabIndex;

  const RiwayatPage({super.key, this.initialTabIndex = 0});

  @override
  State<RiwayatPage> createState() => _RiwayatPageState();
}

class _RiwayatPageState extends State<RiwayatPage> {
  final _penarikanService = PenarikanService();
  final _searchController = TextEditingController();
  final _setoranService = SetoranService();
  final _setoranSearchController = TextEditingController();

  List<PenarikanWithNasabah> _penarikanList = [];
  String _searchQuery = '';
  bool _isLoading = true;
  bool _hasChanges = false;
  String? _errorMessage;

  List<SetoranWithDetails> _setoranList = [];
  String _setoranSearchQuery = '';
  bool _isLoadingSetoran = true;
  String? _setoranErrorMessage;

  @override
  void initState() {
    super.initState();
    _loadRiwayatPenarikan();
    _loadRiwayatSetoran();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _setoranSearchController.dispose();
    super.dispose();
  }

  String _formatBerat(double value) {
    final formatted = value == value.roundToDouble()
        ? value.toStringAsFixed(0)
        : value.toStringAsFixed(2);
    return '$formatted kg';
  }

  Future<void> _loadRiwayatSetoran({String? query}) async {
    final keyword = query ?? _setoranSearchQuery;

    setState(() {
      _isLoadingSetoran = true;
      _setoranErrorMessage = null;
    });

    try {
      final results = await _setoranService.getAllSetoranWithDetails(
        keyword: keyword,
      );
      if (!mounted) return;
      setState(() {
        _setoranList = results;
        _isLoadingSetoran = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _setoranErrorMessage = 'Gagal memuat riwayat setoran: $e';
        _isLoadingSetoran = false;
      });
    }
  }

  void _onSetoranSearchChanged(String value) {
    setState(() {
      _setoranSearchQuery = value;
    });
    _loadRiwayatSetoran(query: value);
  }

  void _clearSetoranSearch() {
    _setoranSearchController.clear();
    _onSetoranSearchChanged('');
  }

  void _tampilkanDetailSetoran(SetoranWithDetails item) {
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
                  'Detail Transaksi Setoran',
                  style: textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 16),
                _RiwayatDetailRow(label: 'ID Transaksi', value: '#${item.id}'),
                _RiwayatDetailRow(
                  label: 'Nama Nasabah',
                  value: item.namaNasabah,
                ),
                _RiwayatDetailRow(
                  label: 'Jenis Sampah',
                  value: item.namaSampah,
                ),
                _RiwayatDetailRow(
                  label: 'Berat Sampah',
                  value: _formatBerat(item.berat),
                ),
                _RiwayatDetailRow(
                  label: 'Harga per kg',
                  value: FormatHelper.formatRupiah(item.hargaPerKgHistoris),
                ),
                _RiwayatDetailRow(
                  label: 'Tanggal',
                  value: FormatHelper.formatTanggalDisplay(item.tanggal),
                ),
                const Divider(height: 18),
                _RiwayatDetailRow(
                  label: 'Total Harga',
                  value: FormatHelper.formatRupiah(item.totalHarga),
                  valueColor: colorScheme.primary,
                  isBold: true,
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _loadRiwayatPenarikan({String? query}) async {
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
        _errorMessage = 'Gagal memuat riwayat penarikan: $e';
        _isLoading = false;
      });
    }
  }

  void _onSearchChanged(String value) {
    setState(() {
      _searchQuery = value;
    });
    _loadRiwayatPenarikan(query: value);
  }

  void _clearSearch() {
    _searchController.clear();
    _onSearchChanged('');
  }

  Future<void> _konfirmasiHapus(PenarikanWithNasabah item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        final colorScheme = Theme.of(dialogContext).colorScheme;
        return AlertDialog(
          title: const Text('Hapus Riwayat Penarikan'),
          content: Text(
            'Hapus penarikan ${FormatHelper.formatRupiah(item.jumlah)} '
            'milik "${item.namaNasabah}" pada '
            '${FormatHelper.formatTanggalDisplay(item.tanggal)}?',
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
      await _loadRiwayatPenarikan();
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: const Text('Riwayat penarikan berhasil dihapus.'),
            backgroundColor: Theme.of(context).colorScheme.primary,
            behavior: SnackBarBehavior.floating,
          ),
        );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text('Gagal menghapus riwayat penarikan: $e'),
            backgroundColor: Theme.of(context).colorScheme.error,
            behavior: SnackBarBehavior.floating,
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final initialIndex = widget.initialTabIndex.clamp(0, 1);

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) {
          Navigator.of(context).pop(_hasChanges);
        }
      },
      child: DefaultTabController(
        length: 2,
        initialIndex: initialIndex,
        child: Scaffold(
          appBar: AppBar(
            title: const Text(
              'Riwayat Transaksi',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
            actions: [
              IconButton(
                onPressed: (_isLoading || _isLoadingSetoran)
                    ? null
                    : () {
                        _loadRiwayatPenarikan();
                        _loadRiwayatSetoran();
                      },
                tooltip: 'Muat ulang',
                icon: const Icon(Icons.refresh),
              ),
            ],
            bottom: const TabBar(
              tabs: [
                Tab(icon: Icon(Icons.payments_outlined), text: 'Penarikan'),
                Tab(icon: Icon(Icons.recycling_outlined), text: 'Setoran'),
              ],
            ),
          ),
          body: TabBarView(
            children: [_buildPenarikanTab(context), _buildSetoranTab(context)],
          ),
        ),
      ),
    );
  }

  Widget _buildPenarikanTab(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Column(
      children: [
        Container(
          color: colorScheme.surface,
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          child: TextField(
            controller: _searchController,
            onChanged: _onSearchChanged,
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              hintText: 'Cari riwayat berdasarkan nama nasabah...',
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
        Expanded(
          child: _isLoading
              ? const Center(child: CircularProgressIndicator())
              : _errorMessage != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Card(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.error_outline,
                              size: 48,
                              color: colorScheme.error,
                            ),
                            const SizedBox(height: 12),
                            Text(
                              _errorMessage!,
                              textAlign: TextAlign.center,
                              style: textTheme.bodyMedium,
                            ),
                            const SizedBox(height: 16),
                            FilledButton.icon(
                              onPressed: () => _loadRiwayatPenarikan(),
                              icon: const Icon(Icons.refresh),
                              label: const Text('Coba Lagi'),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                )
              : _penarikanList.isEmpty
              ? _buildEmptyPenarikanState(colorScheme, textTheme)
              : RefreshIndicator(
                  onRefresh: () => _loadRiwayatPenarikan(),
                  child: ListView.separated(
                    padding: const EdgeInsets.all(16),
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
                          leading: Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: colorScheme.errorContainer.withValues(
                                alpha: 0.6,
                              ),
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
                          subtitle: Text(
                            FormatHelper.formatTanggalDisplay(item.tanggal),
                          ),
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
                                tooltip: 'Hapus',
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
                ),
        ),
      ],
    );
  }

  Widget _buildEmptyPenarikanState(
    ColorScheme colorScheme,
    TextTheme textTheme,
  ) {
    final isSearching = _searchQuery.trim().isNotEmpty;
    return RefreshIndicator(
      onRefresh: () => _loadRiwayatPenarikan(),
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
                    isSearching ? Icons.search_off : Icons.history,
                    size: 52,
                    color: colorScheme.primary,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    isSearching
                        ? 'Riwayat tidak ditemukan'
                        : 'Belum ada riwayat penarikan',
                    style: textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    isSearching
                        ? 'Tidak ada transaksi penarikan atas nama "${_searchQuery.trim()}".'
                        : 'Transaksi penarikan yang berhasil disimpan akan muncul di sini, diurutkan dari yang terbaru.',
                    textAlign: TextAlign.center,
                    style: textTheme.bodyMedium?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                  if (isSearching) ...[
                    const SizedBox(height: 16),
                    OutlinedButton.icon(
                      onPressed: _clearSearch,
                      icon: const Icon(Icons.clear),
                      label: const Text('Reset Pencarian'),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSetoranTab(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Column(
      children: [
        Container(
          color: colorScheme.surface,
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          child: TextField(
            controller: _setoranSearchController,
            onChanged: _onSetoranSearchChanged,
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              hintText: 'Cari nasabah atau jenis sampah...',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: _setoranSearchQuery.isNotEmpty
                  ? IconButton(
                      onPressed: _clearSetoranSearch,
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
        Expanded(
          child: _isLoadingSetoran
              ? const Center(child: CircularProgressIndicator())
              : _setoranErrorMessage != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Card(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.error_outline,
                              size: 48,
                              color: colorScheme.error,
                            ),
                            const SizedBox(height: 12),
                            Text(
                              _setoranErrorMessage!,
                              textAlign: TextAlign.center,
                              style: textTheme.bodyMedium,
                            ),
                            const SizedBox(height: 16),
                            FilledButton.icon(
                              onPressed: () => _loadRiwayatSetoran(),
                              icon: const Icon(Icons.refresh),
                              label: const Text('Coba Lagi'),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                )
              : _setoranList.isEmpty
              ? _buildEmptySetoranState(colorScheme, textTheme)
              : RefreshIndicator(
                  onRefresh: () => _loadRiwayatSetoran(),
                  child: ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: _setoranList.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final item = _setoranList[index];
                      return Card(
                        child: ListTile(
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 6,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                          onTap: () => _tampilkanDetailSetoran(item),
                          leading: Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: colorScheme.primaryContainer.withValues(
                                alpha: 0.7,
                              ),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Icon(
                              Icons.arrow_downward_rounded,
                              color: colorScheme.primary,
                            ),
                          ),
                          title: Text(
                            item.namaNasabah,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${item.namaSampah} • ${_formatBerat(item.berat)}',
                                style: textTheme.bodySmall?.copyWith(
                                  color: colorScheme.onSurfaceVariant,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              Text(
                                FormatHelper.formatTanggalDisplay(item.tanggal),
                                style: textTheme.labelSmall?.copyWith(
                                  color: colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                          trailing: Text(
                            FormatHelper.formatRupiah(item.totalHarga),
                            style: textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w800,
                              color: colorScheme.primary,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
        ),
      ],
    );
  }

  Widget _buildEmptySetoranState(ColorScheme colorScheme, TextTheme textTheme) {
    final isSearching = _setoranSearchQuery.trim().isNotEmpty;
    return RefreshIndicator(
      onRefresh: () => _loadRiwayatSetoran(),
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
                    isSearching ? Icons.search_off : Icons.recycling_outlined,
                    size: 52,
                    color: colorScheme.primary,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    isSearching
                        ? 'Riwayat tidak ditemukan'
                        : 'Belum ada riwayat setoran',
                    style: textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    isSearching
                        ? 'Tidak ada transaksi setoran yang sesuai dengan kata kunci "${_setoranSearchQuery.trim()}".'
                        : 'Transaksi setoran yang berhasil disimpan akan muncul di sini, diurutkan dari yang terbaru.',
                    textAlign: TextAlign.center,
                    style: textTheme.bodyMedium?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                  if (isSearching) ...[
                    const SizedBox(height: 16),
                    OutlinedButton.icon(
                      onPressed: _clearSetoranSearch,
                      icon: const Icon(Icons.clear),
                      label: const Text('Reset Pencarian'),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RiwayatDetailRow extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;
  final bool isBold;

  const _RiwayatDetailRow({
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
