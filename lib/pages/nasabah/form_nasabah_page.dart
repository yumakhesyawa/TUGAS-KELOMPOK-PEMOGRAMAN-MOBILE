import 'package:material_ui/material_ui.dart';

import '../../models/nasabah.dart';
import '../../services/nasabah_service.dart';

class FormNasabahPage extends StatefulWidget {
  final Nasabah? nasabah;

  const FormNasabahPage({
    super.key,
    this.nasabah,
  });

  bool get isEditMode => nasabah != null;

  @override
  State<FormNasabahPage> createState() => _FormNasabahPageState();
}

class _FormNasabahPageState extends State<FormNasabahPage> {
  final _formKey = GlobalKey<FormState>();
  final _nasabahService = NasabahService();

  late final TextEditingController _namaController;
  late final TextEditingController _alamatController;
  late final TextEditingController _nomorHpController;

  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _namaController = TextEditingController(text: widget.nasabah?.nama ?? '');
    _alamatController = TextEditingController(
      text: widget.nasabah?.alamat ?? '',
    );
    _nomorHpController = TextEditingController(
      text: widget.nasabah?.nomorHp ?? '',
    );
  }

  @override
  void dispose() {
    _namaController.dispose();
    _alamatController.dispose();
    _nomorHpController.dispose();
    super.dispose();
  }

  String? _validateNama(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return 'Nama lengkap wajib diisi';
    }
    if (trimmed.length < 2) {
      return 'Nama lengkap minimal 2 karakter';
    }
    return null;
  }

  String? _validateAlamat(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return 'Alamat wajib diisi';
    }
    if (trimmed.length < 5) {
      return 'Alamat minimal 5 karakter';
    }
    return null;
  }

  String? _validateNomorHp(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return 'Nomor HP wajib diisi';
    }

    final allowedChars = RegExp(r'^\+?[0-9\s\-]+$');
    if (!allowedChars.hasMatch(trimmed)) {
      return 'Nomor HP hanya boleh berisi angka, +, spasi, atau -';
    }

    final digitsOnly = trimmed.replaceAll(RegExp(r'\D'), '');
    if (digitsOnly.length < 9 || digitsOnly.length > 15) {
      return 'Nomor HP harus terdiri dari 9 hingga 15 digit';
    }

    return null;
  }

  Future<void> _simpanNasabah() async {
    if (_isSaving) return;
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    setState(() {
      _isSaving = true;
    });

    final data = Nasabah(
      id: widget.nasabah?.id,
      nama: _namaController.text.trim(),
      alamat: _alamatController.text.trim(),
      nomorHp: _nomorHpController.text.trim(),
    );

    try {
      if (widget.isEditMode) {
        await _nasabahService.updateNasabah(data);
      } else {
        await _nasabahService.insertNasabah(data);
      }

      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isSaving = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal menyimpan data nasabah: $e'),
          backgroundColor: Theme.of(context).colorScheme.error,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final title = widget.isEditMode ? 'Edit Nasabah' : 'Tambah Nasabah';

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
                        ? 'Perbarui informasi nasabah di bawah ini.'
                        : 'Lengkapi data nasabah baru di bawah ini.',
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
                      labelText: 'Nama Lengkap',
                      hintText: 'Contoh: Budi Santoso',
                      prefixIcon: Icon(Icons.person_outline),
                      border: OutlineInputBorder(),
                    ),
                    validator: _validateNama,
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _alamatController,
                    textCapitalization: TextCapitalization.sentences,
                    textInputAction: TextInputAction.next,
                    maxLines: 3,
                    minLines: 2,
                    decoration: const InputDecoration(
                      labelText: 'Alamat',
                      hintText: 'Contoh: Jl. Merdeka No. 10, RT 02/RW 05',
                      prefixIcon: Icon(Icons.location_on_outlined),
                      alignLabelWithHint: true,
                      border: OutlineInputBorder(),
                    ),
                    validator: _validateAlamat,
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _nomorHpController,
                    keyboardType: TextInputType.phone,
                    textInputAction: TextInputAction.done,
                    onFieldSubmitted: (_) => _simpanNasabah(),
                    decoration: const InputDecoration(
                      labelText: 'Nomor HP',
                      hintText: 'Contoh: 081234567890',
                      prefixIcon: Icon(Icons.phone_outlined),
                      border: OutlineInputBorder(),
                    ),
                    validator: _validateNomorHp,
                  ),
                  const SizedBox(height: 24),
                  FilledButton.icon(
                    onPressed: _isSaving ? null : _simpanNasabah,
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
                              : 'Simpan Nasabah',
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
