import 'package:material_ui/material_ui.dart';

import '../../services/saldo_service.dart';
import '../../utils/format_helper.dart';
import '../penarikan/penarikan_page.dart';
import '../riwayat/riwayat_page.dart';

class SaldoPage extends StatefulWidget {
  const SaldoPage({super.key});

  @override
  State<SaldoPage> createState() => _SaldoPageState();
}

class _SaldoPageState extends State<SaldoPage> {
  final _saldoService = SaldoService();
  final _searchController = TextEditingController();

  List<SaldoNasabah> _allSaldoList = [];
  List<SaldoNasabah> _filteredSaldoList = [];
  String _searchQuery = '';
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadSaldo();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadSaldo() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final results = await _saldoService.getAllSaldoNasabah();
      if (!mounted) return;
      setState(() {
        _allSaldoList = results;
        _filteredSaldoList = _applyFilter(results, _searchQuery);
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Gagal memuat data saldo: $e';
        _isLoading = false;
      });
    }
  }

  List<SaldoNasabah> _applyFilter(List<SaldoNasabah> source, String query) {
    final trimmed = query.trim().toLowerCase();
    if (trimmed.isEmpty) return source;
    return source
        .where((item) => item.namaNasabah.toLowerCase().contains(trimmed))
        .toList();
  }

  void _onSearchChanged(String value) {
    setState(() {
      _searchQuery = value;
      _filteredSaldoList = _applyFilter(_allSaldoList, value);
    });
  }

  void _clearSearch() {
    _searchController.clear();
    _onSearchChanged('');
  }

  double get _totalSetoranKeseluruhan =>
      _allSaldoList.fold(0.0, (sum, item) => sum + item.totalSetoran);

  double get _totalPenarikanKeseluruhan =>
      _allSaldoList.fold(0.0, (sum, item) => sum + item.totalPenarikan);

  double get _totalSaldoKeseluruhan => SaldoService.hitungSaldo(
    totalSetoran: _totalSetoranKeseluruhan,
    totalPenarikan: _totalPenarikanKeseluruhan,
  );

  Future<void> _bukaPenarikan({int? nasabahId}) async {
    await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => PenarikanPage(initialNasabahId: nasabahId),
      ),
    );
    if (mounted) {
      await _loadSaldo();
    }
  }

  Future<void> _bukaRiwayat() async {
    await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => const RiwayatPage(initialTabIndex: 0),
      ),
    );
    if (mounted) {
      await _loadSaldo();
    }
  }

  Future<void> _tampilkanDetailSaldo(SaldoNasabah nasabah) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _DetailSaldoSheet(
        nasabah: nasabah,
        saldoService: _saldoService,
        onTarikSaldo: () {
          Navigator.of(context).pop();
          _bukaPenarikan(nasabahId: nasabah.nasabahId);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Saldo & Penarikan',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        actions: [
          IconButton(
            onPressed: _isLoading ? null : _loadSaldo,
            tooltip: 'Muat ulang',
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _loadSaldo,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          children: [
            _buildTotalSaldoCard(colorScheme, Theme.of(context).textTheme),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    onPressed: () => _bukaPenarikan(),
                    icon: const Icon(Icons.payments_outlined),
                    label: const Text('Penarikan'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _bukaRiwayat,
                    icon: const Icon(Icons.history),
                    label: const Text('Riwayat'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _searchController,
              onChanged: _onSearchChanged,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: 'Cari saldo berdasarkan nama nasabah...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searchQuery.isNotEmpty
                    ? IconButton(
                        onPressed: _clearSearch,
                        tooltip: 'Kosongkan pencarian',
                        icon: const Icon(Icons.clear),
                      )
                    : null,
                filled: true,
                fillColor: Colors.white,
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
            const SizedBox(height: 16),
            Text(
              'Saldo per Nasabah',
              style: Theme.of(context).textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 10),
            _buildSaldoListSection(context),
          ],
        ),
      ),
    );
  }

  Widget _buildTotalSaldoCard(ColorScheme colorScheme, TextTheme textTheme) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: LinearGradient(
          colors: [colorScheme.primary, const Color(0xFF0E6B47)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.account_balance_wallet_outlined,
                color: Colors.white,
                size: 22,
              ),
              const SizedBox(width: 8),
              Text(
                'Total Saldo Seluruh Nasabah',
                style: textTheme.bodyMedium?.copyWith(
                  color: Colors.white.withValues(alpha: 0.9),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            _isLoading
                ? 'Memuat...'
                : FormatHelper.formatRupiah(_totalSaldoKeseluruhan),
            style: textTheme.headlineMedium?.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Dihitung dari total setoran − total penarikan',
            style: textTheme.labelSmall?.copyWith(
              color: Colors.white.withValues(alpha: 0.85),
            ),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Total Setoran',
                        style: textTheme.labelSmall?.copyWith(
                          color: Colors.white.withValues(alpha: 0.85),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        _isLoading
                            ? '...'
                            : FormatHelper.formatRupiah(
                                _totalSetoranKeseluruhan,
                              ),
                        style: textTheme.titleSmall?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  width: 1,
                  height: 28,
                  color: Colors.white.withValues(alpha: 0.25),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Total Penarikan',
                        style: textTheme.labelSmall?.copyWith(
                          color: Colors.white.withValues(alpha: 0.85),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        _isLoading
                            ? '...'
                            : FormatHelper.formatRupiah(
                                _totalPenarikanKeseluruhan,
                              ),
                        style: textTheme.titleSmall?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSaldoListSection(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    if (_isLoading) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 40),
        child: Center(child: CircularProgressIndicator()),
      );
    }

    if (_errorMessage != null) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              Icon(Icons.error_outline, size: 42, color: colorScheme.error),
              const SizedBox(height: 10),
              Text(_errorMessage!, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: _loadSaldo,
                icon: const Icon(Icons.refresh),
                label: const Text('Coba Lagi'),
              ),
            ],
          ),
        ),
      );
    }

    if (_allSaldoList.isEmpty) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              Icon(Icons.people_outline, size: 48, color: colorScheme.primary),
              const SizedBox(height: 12),
              Text(
                'Belum ada nasabah terdaftar',
                style: textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Tambahkan data nasabah pada menu Nasabah untuk melihat informasi saldo.',
                textAlign: TextAlign.center,
                style: textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (_filteredSaldoList.isEmpty) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              Icon(Icons.search_off, size: 48, color: colorScheme.primary),
              const SizedBox(height: 12),
              Text(
                'Nasabah tidak ditemukan',
                style: textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Tidak ada nasabah dengan nama yang mengandung "${_searchQuery.trim()}".',
                textAlign: TextAlign.center,
                style: textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: _clearSearch,
                icon: const Icon(Icons.clear),
                label: const Text('Reset Pencarian'),
              ),
            ],
          ),
        ),
      );
    }

    return Column(
      children: _filteredSaldoList
          .map(
            (item) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _SaldoNasabahCard(
                item: item,
                onTap: () => _tampilkanDetailSaldo(item),
              ),
            ),
          )
          .toList(),
    );
  }
}

class _SaldoNasabahCard extends StatelessWidget {
  final SaldoNasabah item;
  final VoidCallback onTap;

  const _SaldoNasabahCard({required this.item, required this.onTap});

  String _initial() {
    final trimmed = item.namaNasabah.trim();
    if (trimmed.isEmpty) return '?';
    return trimmed[0].toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 20,
                    backgroundColor: colorScheme.primaryContainer,
                    foregroundColor: colorScheme.onPrimaryContainer,
                    child: Text(
                      _initial(),
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.namaNasabah,
                          style: textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          item.hasTransaksi
                              ? 'Ketuk untuk rincian saldo'
                              : 'Belum ada transaksi',
                          style: textTheme.labelSmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        'Saldo Tersedia',
                        style: textTheme.labelSmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                      Text(
                        FormatHelper.formatRupiah(item.saldo),
                        style: textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: item.saldo < 0
                              ? colorScheme.error
                              : colorScheme.primary,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const Divider(height: 20),
              Row(
                children: [
                  Expanded(
                    child: _MiniAmount(
                      label: 'Total Setoran',
                      value: FormatHelper.formatRupiah(item.totalSetoran),
                      color: const Color(0xFF1B8A5A),
                    ),
                  ),
                  Expanded(
                    child: _MiniAmount(
                      label: 'Total Penarikan',
                      value: FormatHelper.formatRupiah(item.totalPenarikan),
                      color: colorScheme.error,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MiniAmount extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _MiniAmount({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: textTheme.labelSmall?.copyWith(
            color: colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: textTheme.bodySmall?.copyWith(
            fontWeight: FontWeight.w700,
            color: color,
          ),
        ),
      ],
    );
  }
}

class _DetailSaldoSheet extends StatefulWidget {
  final SaldoNasabah nasabah;
  final SaldoService saldoService;
  final VoidCallback onTarikSaldo;

  const _DetailSaldoSheet({
    required this.nasabah,
    required this.saldoService,
    required this.onTarikSaldo,
  });

  @override
  State<_DetailSaldoSheet> createState() => _DetailSaldoSheetState();
}

class _DetailSaldoSheetState extends State<_DetailSaldoSheet> {
  late final Future<DetailSaldoNasabah> _detailFuture;

  @override
  void initState() {
    super.initState();
    _detailFuture = widget.saldoService.getDetailSaldoNasabah(
      widget.nasabah.nasabahId,
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return DraggableScrollableSheet(
      initialChildSize: 0.72,
      minChildSize: 0.45,
      maxChildSize: 0.92,
      expand: false,
      builder: (context, scrollController) {
        return FutureBuilder<DetailSaldoNasabah>(
          future: _detailFuture,
          builder: (context, snapshot) {
            return ListView(
              controller: scrollController,
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
              children: [
                Text(
                  widget.nasabah.namaNasabah,
                  style: textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${widget.nasabah.nomorHp} • ${widget.nasabah.alamat}',
                  style: textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 16),
                Card(
                  color: colorScheme.primaryContainer.withValues(alpha: 0.45),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text('Total Setoran'),
                            Text(
                              FormatHelper.formatRupiah(
                                widget.nasabah.totalSetoran,
                              ),
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF1B8A5A),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text('Total Penarikan'),
                            Text(
                              '-${FormatHelper.formatRupiah(widget.nasabah.totalPenarikan)}',
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                color: colorScheme.error,
                              ),
                            ),
                          ],
                        ),
                        const Divider(height: 18),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Saldo Tersedia',
                              style: textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              FormatHelper.formatRupiah(widget.nasabah.saldo),
                              style: textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w800,
                                color: colorScheme.primary,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                FilledButton.icon(
                  onPressed: widget.onTarikSaldo,
                  icon: const Icon(Icons.payments_outlined),
                  label: const Text('Tarik Saldo Nasabah'),
                ),
                const SizedBox(height: 20),
                if (snapshot.connectionState == ConnectionState.waiting)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 24),
                    child: Center(child: CircularProgressIndicator()),
                  )
                else if (snapshot.hasError)
                  Text(
                    'Gagal memuat rincian transaksi: ${snapshot.error}',
                    style: TextStyle(color: colorScheme.error),
                  )
                else if (snapshot.hasData) ...[
                  _buildSetoranDetail(snapshot.data!, colorScheme, textTheme),
                  const SizedBox(height: 16),
                  _buildPenarikanDetail(snapshot.data!, colorScheme, textTheme),
                ],
              ],
            );
          },
        );
      },
    );
  }

  Widget _buildSetoranDetail(
    DetailSaldoNasabah detail,
    ColorScheme colorScheme,
    TextTheme textTheme,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Rincian Setoran (${detail.setoranList.length})',
          style: textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 8),
        if (detail.setoranList.isEmpty)
          Text(
            'Belum ada transaksi setoran.',
            style: textTheme.bodySmall?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          )
        else
          ...detail.setoranList.map(
            (s) => Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                dense: true,
                leading: const Icon(
                  Icons.arrow_downward_rounded,
                  color: Color(0xFF1B8A5A),
                ),
                title: Text(
                  '${s.namaSampah} (${s.berat == s.berat.roundToDouble() ? s.berat.toStringAsFixed(0) : s.berat.toStringAsFixed(2)} kg)',
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                subtitle: Text(FormatHelper.formatTanggalDisplay(s.tanggal)),
                trailing: Text(
                  '+${FormatHelper.formatRupiah(s.totalHarga)}',
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF1B8A5A),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildPenarikanDetail(
    DetailSaldoNasabah detail,
    ColorScheme colorScheme,
    TextTheme textTheme,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Rincian Penarikan (${detail.penarikanList.length})',
          style: textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 8),
        if (detail.penarikanList.isEmpty)
          Text(
            'Belum ada transaksi penarikan.',
            style: textTheme.bodySmall?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          )
        else
          ...detail.penarikanList.map(
            (p) => Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                dense: true,
                leading: Icon(
                  Icons.arrow_upward_rounded,
                  color: colorScheme.error,
                ),
                title: const Text(
                  'Penarikan Tunai',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                subtitle: Text(FormatHelper.formatTanggalDisplay(p.tanggal)),
                trailing: Text(
                  '-${FormatHelper.formatRupiah(p.jumlah)}',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: colorScheme.error,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
