import 'package:material_ui/material_ui.dart';

import '../../models/nasabah.dart';
import '../../services/nasabah_service.dart';
import '../../services/penarikan_service.dart';
import '../../services/saldo_service.dart';
import '../../utils/format_helper.dart';

class FormPenarikanPage extends StatefulWidget {
  final int? initialNasabahId;

  const FormPenarikanPage({super.key, this.initialNasabahId});

  @override
  State<FormPenarikanPage> createState() => _FormPenarikanPageState();
}

class _FormPenarikanPageState extends State<FormPenarikanPage> {
  final _formKey = GlobalKey<FormState>();
  final _nasabahService = NasabahService();
  final _saldoService = SaldoService();
  final _penarikanService = PenarikanService();

  final _nominalController = TextEditingController();
  final _tanggalController = TextEditingController();

  List<Nasabah> _nasabahList = [];
  int? _selectedNasabahId;
  DateTime _selectedDate = DateTime.now();

  double _saldoTersedia = 0.0;
  bool _isLoadingNasabah = true;
  bool _isLoadingSaldo = false;
  bool _isSaving = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _tanggalController.text = FormatHelper.toIsoDate(_selectedDate);
    _nominalController.addListener(_onNominalChanged);
    _loadNasabahList();
  }

  @override
  void dispose() {
    _nominalController.removeListener(_onNominalChanged);
    _nominalController.dispose();
    _tanggalController.dispose();
    super.dispose();
  }

  void _onNominalChanged() {
    setState(() {});
  }

  Future<void> _loadNasabahList() async {
    setState(() {
      _isLoadingNasabah = true;
      _errorMessage = null;
    });

    try {
      final list = await _nasabahService.getAllNasabah();
      if (!mounted) return;

      int? initialId;
      if (widget.initialNasabahId != null &&
          list.any((n) => n.id == widget.initialNasabahId)) {
        initialId = widget.initialNasabahId;
      }

      setState(() {
        _nasabahList = list;
        _selectedNasabahId = initialId;
        _isLoadingNasabah = false;
      });

      if (initialId != null) {
        await _loadSaldoNasabah(initialId);
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Gagal memuat daftar nasabah: $e';
        _isLoadingNasabah = false;
      });
    }
  }

  Future<void> _loadSaldoNasabah(int nasabahId) async {
    setState(() {
      _isLoadingSaldo = true;
    });

    try {
      final saldo = await _saldoService.getSaldoByNasabah(nasabahId);
      if (!mounted || _selectedNasabahId != nasabahId) return;
      setState(() {
        _saldoTersedia = saldo;
        _isLoadingSaldo = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _saldoTersedia = 0.0;
        _isLoadingSaldo = false;
      });
      _showSnackBar('Gagal memuat saldo nasabah: $e', isError: true);
    }
  }

  Future<void> _onNasabahChanged(int? nasabahId) async {
    setState(() {
      _selectedNasabahId = nasabahId;
      _saldoTersedia = 0.0;
    });

    if (nasabahId != null) {
      await _loadSaldoNasabah(nasabahId);
    }
  }

  Future<void> _pilihTanggal() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );

    if (picked != null && mounted) {
      setState(() {
        _selectedDate = picked;
        _tanggalController.text = FormatHelper.toIsoDate(picked);
      });
    }
  }

  void _tarikSemuaSaldo() {
    if (_saldoTersedia <= 0) return;
    _nominalController.text = _saldoTersedia.round().toString();
  }

  String? _validateNasabah(int? value) {
    if (value == null) {
      return 'Nasabah wajib dipilih';
    }
    return null;
  }

  String? _validateNominal(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return 'Nominal penarikan wajib diisi';
    }

    final parsed = FormatHelper.parseNominal(trimmed);
    if (parsed == null) {
      return 'Nominal penarikan harus berupa angka yang valid';
    }

    if (parsed <= 0) {
      return 'Nominal penarikan harus lebih besar dari nol';
    }

    if (_selectedNasabahId != null && !_isLoadingSaldo) {
      if (_saldoTersedia <= 0) {
        return 'Nasabah belum memiliki saldo yang dapat ditarik';
      }
      if (parsed > _saldoTersedia) {
        return 'Saldo tidak mencukupi';
      }
    }

    return null;
  }

  Nasabah? get _selectedNasabah {
    if (_selectedNasabahId == null) return null;
    for (final n in _nasabahList) {
      if (n.id == _selectedNasabahId) return n;
    }
    return null;
  }

  Future<void> _simpanPenarikan() async {
    if (_isSaving || _isLoadingSaldo) return;
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    final nominal = FormatHelper.parseNominal(_nominalController.text);
    final nasabah = _selectedNasabah;

    if (nominal == null || nasabah == null) {
      _showSnackBar('Periksa kembali data penarikan Anda.', isError: true);
      return;
    }

    setState(() {
      _isSaving = true;
    });

    try {
      await _penarikanService.insertPenarikanWithValidation(
        nasabahId: nasabah.id,
        jumlah: nominal,
        tanggal: _tanggalController.text.trim(),
      );

      if (!mounted) return;
      Navigator.of(context).pop(true);
    } on PenarikanValidationException catch (e) {
      if (!mounted) return;
      setState(() {
        _isSaving = false;
      });
      _showSnackBar(e.message, isError: true);
      if (_selectedNasabahId != null) {
        await _loadSaldoNasabah(_selectedNasabahId!);
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isSaving = false;
      });
      _showSnackBar('Gagal menyimpan transaksi penarikan: $e', isError: true);
    }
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
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Tambah Penarikan',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      body: _isLoadingNasabah
          ? const Center(child: CircularProgressIndicator())
          : _errorMessage != null
          ? _buildErrorState(colorScheme, textTheme)
          : _nasabahList.isEmpty
          ? _buildEmptyNasabahState(colorScheme, textTheme)
          : _buildFormBody(colorScheme, textTheme),
    );
  }

  Widget _buildErrorState(ColorScheme colorScheme, TextTheme textTheme) {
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
                  onPressed: _loadNasabahList,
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

  Widget _buildEmptyNasabahState(ColorScheme colorScheme, TextTheme textTheme) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.people_outline,
                  size: 52,
                  color: colorScheme.primary,
                ),
                const SizedBox(height: 16),
                Text(
                  'Belum Ada Nasabah',
                  style: textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Tambahkan data nasabah terlebih dahulu pada menu Nasabah sebelum mencatat penarikan.',
                  textAlign: TextAlign.center,
                  style: textTheme.bodyMedium?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFormBody(ColorScheme colorScheme, TextTheme textTheme) {
    final parsedNominal = FormatHelper.parseNominal(_nominalController.text);
    final estimasiSaldoAkhir = parsedNominal != null
        ? _saldoTersedia - parsedNominal
        : _saldoTersedia;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Informasi Penarikan',
                      style: textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Pilih nasabah dan masukkan nominal penarikan yang sesuai dengan saldo tersedia.',
                      style: textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 20),
                    DropdownButtonFormField<int>(
                      initialValue: _selectedNasabahId,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'Pilih Nasabah',
                        prefixIcon: Icon(Icons.person_outline),
                        border: OutlineInputBorder(),
                      ),
                      items: _nasabahList
                          .where((n) => n.id != null)
                          .map(
                            (nasabah) => DropdownMenuItem<int>(
                              value: nasabah.id,
                              child: Text(
                                nasabah.nama,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          )
                          .toList(),
                      onChanged: _onNasabahChanged,
                      validator: _validateNasabah,
                    ),
                    const SizedBox(height: 16),
                    _buildSaldoInfoBanner(colorScheme, textTheme),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _nominalController,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: false,
                      ),
                      textInputAction: TextInputAction.done,
                      decoration: InputDecoration(
                        labelText: 'Nominal Penarikan',
                        hintText: 'Contoh: 50000',
                        prefixText: 'Rp',
                        prefixIcon: const Icon(Icons.payments_outlined),
                        border: const OutlineInputBorder(),
                        suffixIcon:
                            _selectedNasabahId != null &&
                                !_isLoadingSaldo &&
                                _saldoTersedia > 0
                            ? TextButton(
                                onPressed: _tarikSemuaSaldo,
                                child: const Text('Semua'),
                              )
                            : null,
                      ),
                      validator: _validateNominal,
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _tanggalController,
                      readOnly: true,
                      onTap: _pilihTanggal,
                      decoration: InputDecoration(
                        labelText: 'Tanggal Penarikan',
                        prefixIcon: const Icon(Icons.calendar_today_outlined),
                        suffixIcon: IconButton(
                          onPressed: _pilihTanggal,
                          tooltip: 'Pilih tanggal',
                          icon: const Icon(Icons.edit_calendar_outlined),
                        ),
                        border: const OutlineInputBorder(),
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Tanggal penarikan wajib diisi';
                        }
                        return null;
                      },
                    ),
                  ],
                ),
              ),
            ),
            if (_selectedNasabah != null) ...[
              const SizedBox(height: 12),
              _buildSummaryCard(
                colorScheme,
                textTheme,
                nasabah: _selectedNasabah!,
                nominal: parsedNominal,
                estimasiSaldoAkhir: estimasiSaldoAkhir,
              ),
            ],
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: (_isSaving || _isLoadingSaldo)
                  ? null
                  : _simpanPenarikan,
              icon: _isSaving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.save_outlined),
              label: Text(_isSaving ? 'Menyimpan...' : 'Simpan Transaksi'),
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSaldoInfoBanner(ColorScheme colorScheme, TextTheme textTheme) {
    if (_selectedNasabahId == null) {
      return Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Icon(Icons.info_outline, color: colorScheme.onSurfaceVariant),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'Pilih nasabah terlebih dahulu untuk melihat saldo tersedia.',
                style: textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          ],
        ),
      );
    }

    final hasSaldo = _saldoTersedia > 0;
    final bgColor = hasSaldo
        ? colorScheme.primaryContainer.withValues(alpha: 0.55)
        : colorScheme.errorContainer.withValues(alpha: 0.65);
    final fgColor = hasSaldo
        ? colorScheme.onPrimaryContainer
        : colorScheme.onErrorContainer;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(Icons.account_balance_wallet_outlined, color: fgColor),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Saldo Tersedia',
                  style: textTheme.labelMedium?.copyWith(color: fgColor),
                ),
                const SizedBox(height: 2),
                Text(
                  _isLoadingSaldo
                      ? 'Menghitung...'
                      : FormatHelper.formatRupiah(_saldoTersedia),
                  style: textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: fgColor,
                  ),
                ),
                if (!_isLoadingSaldo && !hasSaldo)
                  Text(
                    'Nasabah belum memiliki saldo yang dapat ditarik.',
                    style: textTheme.bodySmall?.copyWith(color: fgColor),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryCard(
    ColorScheme colorScheme,
    TextTheme textTheme, {
    required Nasabah nasabah,
    required double? nominal,
    required double estimasiSaldoAkhir,
  }) {
    final isInsufficient = nominal != null && nominal > _saldoTersedia;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Ringkasan Transaksi',
              style: textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 12),
            _SummaryRow(label: 'Nasabah', value: nasabah.nama),
            _SummaryRow(
              label: 'Tanggal',
              value: FormatHelper.formatTanggalDisplay(_tanggalController.text),
            ),
            _SummaryRow(
              label: 'Saldo Saat Ini',
              value: FormatHelper.formatRupiah(_saldoTersedia),
            ),
            _SummaryRow(
              label: 'Nominal Penarikan',
              value: nominal != null && nominal > 0
                  ? '-${FormatHelper.formatRupiah(nominal)}'
                  : FormatHelper.formatRupiah(0),
              valueColor: isInsufficient ? colorScheme.error : null,
            ),
            const Divider(height: 20),
            _SummaryRow(
              label: 'Estimasi Saldo Akhir',
              value: FormatHelper.formatRupiah(estimasiSaldoAkhir),
              isBold: true,
              valueColor: isInsufficient
                  ? colorScheme.error
                  : colorScheme.primary,
            ),
          ],
        ),
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  final String label;
  final String value;
  final bool isBold;
  final Color? valueColor;

  const _SummaryRow({
    required this.label,
    required this.value,
    this.isBold = false,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: textTheme.bodySmall?.copyWith(
              color: isBold
                  ? colorScheme.onSurface
                  : colorScheme.onSurfaceVariant,
              fontWeight: isBold ? FontWeight.w700 : FontWeight.w400,
            ),
          ),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: textTheme.bodySmall?.copyWith(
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
