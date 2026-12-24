import 'package:material_ui/material_ui.dart';

import '../../models/jenis_sampah.dart';
import '../../models/nasabah.dart';
import '../../services/jenis_sampah_service.dart';
import '../../services/nasabah_service.dart';
import '../../services/setoran_service.dart';

class FormSetoranPage extends StatefulWidget {
  final SetoranWithDetails? setoran;

  const FormSetoranPage({
    super.key,
    this.setoran,
  });

  bool get isEditMode => setoran != null;

  @override
  State<FormSetoranPage> createState() => _FormSetoranPageState();
}

class _FormSetoranPageState extends State<FormSetoranPage> {
  final _formKey = GlobalKey<FormState>();
  final _nasabahService = NasabahService();
  final _jenisSampahService = JenisSampahService();
  final _setoranService = SetoranService();

  final _beratController = TextEditingController();
  final _tanggalController = TextEditingController();

  List<Nasabah> _nasabahList = [];
  List<JenisSampah> _jenisSampahList = [];

  int? _selectedNasabahId;
  int? _selectedJenisSampahId;
  DateTime _selectedDate = DateTime.now();
  bool _useMasterPrice = false;

  bool _isLoadingOptions = true;
  bool _isSaving = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    final existing = widget.setoran;
    if (existing != null) {
      _selectedNasabahId = existing.nasabahId;
      _selectedJenisSampahId = existing.jenisSampahId;
      _beratController.text = _formatBeratInput(existing.berat);
      _selectedDate = DateTime.tryParse(existing.tanggal) ?? DateTime.now();
      _tanggalController.text = existing.tanggal;
      _useMasterPrice = false;
    } else {
      _tanggalController.text = _toIsoDate(_selectedDate);
    }

    _beratController.addListener(_onBeratChanged);
    _loadOptions();
  }

  @override
  void dispose() {
    _beratController.removeListener(_onBeratChanged);
    _beratController.dispose();
    _tanggalController.dispose();
    super.dispose();
  }

  void _onBeratChanged() {
    setState(() {});
  }

  String _toIsoDate(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  String _formatBeratInput(double value) {
    if (value == value.roundToDouble()) {
      return value.toStringAsFixed(0);
    }
    return value.toString();
  }

  String _formatRupiah(double value) {
    final rounded = value.abs().round().toString();
    final buffer = StringBuffer();
    for (int i = 0; i < rounded.length; i++) {
      final reverseIndex = rounded.length - i;
      buffer.write(rounded[i]);
      if (reverseIndex > 1 && reverseIndex % 3 == 1) {
        buffer.write('.');
      }
    }
    return '${value < 0 ? '-' : ''}Rp$buffer';
  }

  String _formatBeratDisplay(double value) {
    final formatted = value == value.roundToDouble()
        ? value.toStringAsFixed(0)
        : value.toStringAsFixed(2);
    return '$formatted kg';
  }

  double? _parseBerat(String raw) {
    final cleaned = raw.trim().replaceAll(',', '.');
    if (cleaned.isEmpty) return null;
    final parsed = double.tryParse(cleaned);
    if (parsed == null || parsed.isNaN || parsed.isInfinite) {
      return null;
    }
    return parsed;
  }

  Future<void> _loadOptions() async {
    setState(() {
      _isLoadingOptions = true;
      _errorMessage = null;
    });

    try {
      final results = await Future.wait([
        _nasabahService.getAllNasabah(),
        _jenisSampahService.getAllJenisSampah(),
      ]);

      if (!mounted) return;
      final nasabahList = results[0] as List<Nasabah>;
      final jenisList = results[1] as List<JenisSampah>;

      setState(() {
        _nasabahList = nasabahList;
        _jenisSampahList = jenisList;

        if (_selectedNasabahId != null &&
            !nasabahList.any((n) => n.id == _selectedNasabahId)) {
          _selectedNasabahId = null;
        }
        if (_selectedJenisSampahId != null &&
            !jenisList.any((j) => j.id == _selectedJenisSampahId)) {
          _selectedJenisSampahId = null;
        }
        _isLoadingOptions = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Gagal memuat data nasabah/jenis sampah: $e';
        _isLoadingOptions = false;
      });
    }
  }

  Nasabah? get _selectedNasabah {
    if (_selectedNasabahId == null) return null;
    for (final n in _nasabahList) {
      if (n.id == _selectedNasabahId) return n;
    }
    return null;
  }

  JenisSampah? get _selectedJenisSampah {
    if (_selectedJenisSampahId == null) return null;
    for (final j in _jenisSampahList) {
      if (j.id == _selectedJenisSampahId) return j;
    }
    return null;
  }

  bool get _canChooseHistoricalPrice {
    final existing = widget.setoran;
    final jenis = _selectedJenisSampah;
    if (existing == null || jenis == null) return false;
    return existing.jenisSampahId == jenis.id &&
        existing.hasPriceChangedFromMaster;
  }

  double get _effectiveHargaPerKg {
    final existing = widget.setoran;
    final jenis = _selectedJenisSampah;
    if (jenis == null) return 0.0;

    if (existing != null &&
        existing.jenisSampahId == jenis.id &&
        !_useMasterPrice &&
        existing.berat > 0) {
      return existing.hargaPerKgHistoris;
    }
    return jenis.hargaPerKg;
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
        _tanggalController.text = _toIsoDate(picked);
      });
    }
  }

  String? _validateBerat(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return 'Berat sampah wajib diisi';
    }
    final parsed = _parseBerat(trimmed);
    if (parsed == null) {
      return 'Berat sampah harus berupa angka yang valid';
    }
    if (parsed <= 0) {
      return 'Berat sampah harus lebih besar dari nol';
    }
    return null;
  }

  Future<void> _simpanSetoran() async {
    if (_isSaving) return;
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    final berat = _parseBerat(_beratController.text);
    if (berat == null) return;

    setState(() {
      _isSaving = true;
    });

    try {
      final existing = widget.setoran;
      if (existing != null) {
        await _setoranService.updateSetoran(
          id: existing.id,
          nasabahId: _selectedNasabahId,
          jenisSampahId: _selectedJenisSampahId,
          berat: berat,
          tanggal: _tanggalController.text.trim(),
          useMasterPrice: _useMasterPrice,
        );
      } else {
        await _setoranService.insertSetoran(
          nasabahId: _selectedNasabahId,
          jenisSampahId: _selectedJenisSampahId,
          berat: berat,
          tanggal: _tanggalController.text.trim(),
        );
      }

      if (!mounted) return;
      Navigator.of(context).pop(true);
    } on SetoranValidationException catch (e) {
      if (!mounted) return;
      setState(() {
        _isSaving = false;
      });
      _showError(e.message);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isSaving = false;
      });
      _showError('Gagal menyimpan transaksi setoran: $e');
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: Theme.of(context).colorScheme.error,
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final title = widget.isEditMode ? 'Edit Setoran' : 'Tambah Setoran';

    return Scaffold(
      appBar: AppBar(
        title: Text(
          title,
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      body: _isLoadingOptions
          ? const Center(child: CircularProgressIndicator())
          : _errorMessage != null
              ? _buildErrorState()
              : (_nasabahList.isEmpty || _jenisSampahList.isEmpty)
                  ? _buildEmptyPrerequisitesState()
                  : _buildFormBody(),
    );
  }

  Widget _buildErrorState() {
    final colorScheme = Theme.of(context).colorScheme;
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
                Text(_errorMessage!, textAlign: TextAlign.center),
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: _loadOptions,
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

  Widget _buildEmptyPrerequisitesState() {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final missingNasabah = _nasabahList.isEmpty;
    final missingJenis = _jenisSampahList.isEmpty;

    final String pesan;
    if (missingNasabah && missingJenis) {
      pesan =
          'Tambahkan data Nasabah dan Jenis Sampah terlebih dahulu sebelum mencatat transaksi setoran.';
    } else if (missingNasabah) {
      pesan =
          'Tambahkan data Nasabah terlebih dahulu pada menu Nasabah sebelum mencatat transaksi setoran.';
    } else {
      pesan =
          'Tambahkan data Jenis Sampah terlebih dahulu pada menu Sampah sebelum mencatat transaksi setoran.';
    }

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.info_outline, size: 52, color: colorScheme.primary),
                const SizedBox(height: 16),
                Text(
                  'Data Master Belum Lengkap',
                  style: textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  pesan,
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

  Widget _buildFormBody() {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    final nasabah = _selectedNasabah;
    final jenis = _selectedJenisSampah;
    final berat = _parseBerat(_beratController.text) ?? 0.0;
    final hargaPerKg = _effectiveHargaPerKg;
    final totalHarga = berat > 0 && hargaPerKg > 0
        ? SetoranService.hitungTotalHarga(
            berat: berat,
            hargaPerKg: hargaPerKg,
          )
        : 0.0;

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
                      'Informasi Setoran',
                      style: textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 16),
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
                            (item) => DropdownMenuItem<int>(
                              value: item.id,
                              child: Text(
                                item.nama,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          )
                          .toList(),
                      onChanged: (value) {
                        setState(() {
                          _selectedNasabahId = value;
                        });
                      },
                      validator: (value) =>
                          value == null ? 'Nasabah wajib dipilih' : null,
                    ),
                    if (nasabah != null) ...[
                      const SizedBox(height: 8),
                      Text(
                        '${nasabah.nomorHp} • ${nasabah.alamat}',
                        style: textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                    const SizedBox(height: 16),
                    DropdownButtonFormField<int>(
                      initialValue: _selectedJenisSampahId,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'Pilih Jenis Sampah',
                        prefixIcon: Icon(Icons.category_outlined),
                        border: OutlineInputBorder(),
                      ),
                      items: _jenisSampahList
                          .where((j) => j.id != null)
                          .map(
                            (item) => DropdownMenuItem<int>(
                              value: item.id,
                              child: Text(
                                '${item.namaSampah} (${_formatRupiah(item.hargaPerKg)}/kg)',
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          )
                          .toList(),
                      onChanged: (value) {
                        setState(() {
                          _selectedJenisSampahId = value;
                          if (widget.setoran != null &&
                              value != widget.setoran!.jenisSampahId) {
                            _useMasterPrice = true;
                          }
                        });
                      },
                      validator: (value) =>
                          value == null ? 'Jenis sampah wajib dipilih' : null,
                    ),
                    if (jenis != null) ...[
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: colorScheme.primaryContainer
                              .withValues(alpha: 0.45),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Harga per kg dipakai: ${_formatRupiah(hargaPerKg)} / kg',
                              style: textTheme.bodySmall?.copyWith(
                                fontWeight: FontWeight.w700,
                                color: colorScheme.onPrimaryContainer,
                              ),
                            ),
                            if (_canChooseHistoricalPrice) ...[
                              const SizedBox(height: 6),
                              Text(
                                'Harga master terbaru saat ini: ${_formatRupiah(jenis.hargaPerKg)} / kg '
                                '(historis transaksi: ${_formatRupiah(widget.setoran!.hargaPerKgHistoris)} / kg).',
                                style: textTheme.labelSmall?.copyWith(
                                  color: colorScheme.onPrimaryContainer,
                                ),
                              ),
                              SwitchListTile(
                                dense: true,
                                contentPadding: EdgeInsets.zero,
                                title: const Text(
                                  'Gunakan harga terbaru master',
                                  style: TextStyle(fontSize: 13),
                                ),
                                value: _useMasterPrice,
                                onChanged: (value) {
                                  setState(() {
                                    _useMasterPrice = value;
                                  });
                                },
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _beratController,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      textInputAction: TextInputAction.done,
                      decoration: const InputDecoration(
                        labelText: 'Berat Sampah',
                        hintText: 'Contoh: 2.5',
                        prefixIcon: Icon(Icons.scale_outlined),
                        suffixText: 'kg',
                        border: OutlineInputBorder(),
                      ),
                      validator: _validateBerat,
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _tanggalController,
                      readOnly: true,
                      onTap: _pilihTanggal,
                      decoration: InputDecoration(
                        labelText: 'Tanggal Transaksi',
                        prefixIcon: const Icon(Icons.calendar_today_outlined),
                        suffixIcon: IconButton(
                          onPressed: _pilihTanggal,
                          tooltip: 'Pilih tanggal',
                          icon: const Icon(Icons.edit_calendar_outlined),
                        ),
                        border: const OutlineInputBorder(),
                      ),
                      validator: (value) =>
                          (value == null || value.trim().isEmpty)
                              ? 'Tanggal transaksi wajib diisi'
                              : null,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Card(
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
                    _SummaryRow(
                      label: 'Nasabah',
                      value: nasabah?.nama ?? '-',
                    ),
                    _SummaryRow(
                      label: 'Jenis Sampah',
                      value: jenis?.namaSampah ?? '-',
                    ),
                    _SummaryRow(
                      label: 'Harga per kg',
                      value: jenis != null ? _formatRupiah(hargaPerKg) : '-',
                    ),
                    _SummaryRow(
                      label: 'Berat Sampah',
                      value: berat > 0 ? _formatBeratDisplay(berat) : '-',
                    ),
                    const Divider(height: 20),
                    _SummaryRow(
                      label: 'Total Harga',
                      value: _formatRupiah(totalHarga),
                      isBold: true,
                      valueColor: colorScheme.primary,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: _isSaving ? null : _simpanSetoran,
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
              label: Text(
                _isSaving
                    ? 'Menyimpan...'
                    : widget.isEditMode
                        ? 'Simpan Perubahan'
                        : 'Simpan Setoran',
              ),
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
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
              color: isBold ? colorScheme.onSurface : colorScheme.onSurfaceVariant,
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
