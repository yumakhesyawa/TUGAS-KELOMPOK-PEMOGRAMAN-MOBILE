import 'package:material_ui/material_ui.dart';

import '../../models/jenis_sampah.dart';
import '../../services/jenis_sampah_service.dart';

class FormJenisSampahPage extends StatefulWidget {
  final JenisSampah? jenisSampah;

  const FormJenisSampahPage({
    super.key,
    this.jenisSampah,
  });

  bool get isEditMode => jenisSampah != null;

  @override
  State<FormJenisSampahPage> createState() => _FormJenisSampahPageState();
}

class _FormJenisSampahPageState extends State<FormJenisSampahPage> {
  final _formKey = GlobalKey<FormState>();
  final _jenisSampahService = JenisSampahService();

  late final TextEditingController _namaController;
  late final TextEditingController _hargaController;

  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _namaController = TextEditingController(
      text: widget.jenisSampah?.namaSampah ?? '',
    );
    final initialHarga = widget.jenisSampah?.hargaPerKg;
    _hargaController = TextEditingController(
      text: initialHarga == null
          ? ''
          : initialHarga == initialHarga.roundToDouble()
              ? initialHarga.toStringAsFixed(0)
              : initialHarga.toString(),
    );
  }

  @override
  void dispose() {
    _namaController.dispose();
    _hargaController.dispose();
    super.dispose();
  }

  double? _parseHarga(String raw) {
    final cleaned = raw
        .trim()
        .replaceAll('Rp', '')
        .replaceAll('rp', '')
        .replaceAll(' ', '')
        .replaceAll('.', '')
        .replaceAll(',', '.');
    if (cleaned.isEmpty) return null;
    final parsed = double.tryParse(cleaned);
    if (parsed == null || parsed.isNaN || parsed.isInfinite) {
      return null;
    }
    return parsed;
  }

  String? _validateNama(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return 'Nama jenis sampah wajib diisi';
    }
    return null;
  }

  String? _validateHarga(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return 'Harga per kilogram wajib diisi';
    }
    final parsed = _parseHarga(trimmed);
    if (parsed == null) {
      return 'Harga harus berupa angka yang valid';
    }
    if (parsed <= 0) {
      return 'Harga harus lebih besar dari nol';
    }
    return null;
  }

  Future<void> _simpanJenisSampah() async {
    if (_isSaving) return;
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    final harga = _parseHarga(_hargaController.text);
    if (harga == null) return;

    setState(() {
      _isSaving = true;
    });

    final data = JenisSampah(
      id: widget.jenisSampah?.id,
      namaSampah: _namaController.text.trim(),
      hargaPerKg: harga,
    );

    try {
      if (widget.isEditMode) {
        await _jenisSampahService.updateJenisSampah(data);
      } else {
        await _jenisSampahService.insertJenisSampah(data);
      }

      if (!mounted) return;
      Navigator.of(context).pop(true);
    } on JenisSampahValidationException catch (e) {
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
      _showError('Gagal menyimpan jenis sampah: $e');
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
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final title =
        widget.isEditMode ? 'Edit Jenis Sampah' : 'Tambah Jenis Sampah';

    return Scaffold(
      appBar: AppBar(
        title: Text(
          title,
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    widget.isEditMode
                        ? 'Perbarui nama dan harga per kilogram jenis sampah.'
                        : 'Tambahkan kategori jenis sampah baru beserta harga per kilogram.',
                    style: textTheme.bodyMedium?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 20),
                  TextFormField(
                    controller: _namaController,
                    textCapitalization: TextCapitalization.words,
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(
                      labelText: 'Nama Jenis Sampah',
                      hintText: 'Contoh: Botol Plastik PET',
                      prefixIcon: Icon(Icons.category_outlined),
                      border: OutlineInputBorder(),
                    ),
                    validator: _validateNama,
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _hargaController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: false,
                    ),
                    textInputAction: TextInputAction.done,
                    onFieldSubmitted: (_) => _simpanJenisSampah(),
                    decoration: const InputDecoration(
                      labelText: 'Harga per Kilogram',
                      hintText: 'Contoh: 3000',
                      prefixText: 'Rp',
                      prefixIcon: Icon(Icons.sell_outlined),
                      suffixText: '/ kg',
                      border: OutlineInputBorder(),
                    ),
                    validator: _validateHarga,
                  ),
                  if (widget.isEditMode) ...[
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: colorScheme.primaryContainer
                            .withValues(alpha: 0.45),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            Icons.info_outline,
                            size: 18,
                            color: colorScheme.onPrimaryContainer,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'Perubahan harga hanya berlaku untuk transaksi setoran baru. Nilai transaksi setoran lama tetap terjaga.',
                              style: textTheme.bodySmall?.copyWith(
                                color: colorScheme.onPrimaryContainer,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 24),
                  FilledButton.icon(
                    onPressed: _isSaving ? null : _simpanJenisSampah,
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
                              : 'Simpan Jenis Sampah',
                    ),
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
