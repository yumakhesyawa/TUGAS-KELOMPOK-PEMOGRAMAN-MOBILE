import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:bank_sampah/models/nasabah.dart';
import 'package:bank_sampah/pages/nasabah/form_nasabah_page.dart';
import 'package:bank_sampah/services/nasabah_service.dart';

void main() {
  group('Nasabah model', () {
    test('toMap and fromMap preserve fields', () {
      const nasabah = Nasabah(
        id: 1,
        nama: 'Budi Santoso',
        alamat: 'Jl. Merdeka No. 10',
        nomorHp: '081234567890',
      );

      final map = nasabah.toMap();
      expect(map, {
        'id': 1,
        'nama': 'Budi Santoso',
        'alamat': 'Jl. Merdeka No. 10',
        'nomor_hp': '081234567890',
      });

      final restored = Nasabah.fromMap(map);
      expect(restored.id, 1);
      expect(restored.nama, 'Budi Santoso');
      expect(restored.alamat, 'Jl. Merdeka No. 10');
      expect(restored.nomorHp, '081234567890');
    });

    test('toMap omits id when null', () {
      const nasabah = Nasabah(
        nama: 'Siti Aminah',
        alamat: 'Jl. Melati No. 5',
        nomorHp: '081298765432',
      );

      final map = nasabah.toMap();
      expect(map.containsKey('id'), isFalse);
    });

    test('copyWith updates only specified fields', () {
      const nasabah = Nasabah(
        id: 2,
        nama: 'Andi',
        alamat: 'Jl. Kenanga',
        nomorHp: '081111111111',
      );

      final updated = nasabah.copyWith(nama: 'Andi Wijaya');
      expect(updated.id, 2);
      expect(updated.nama, 'Andi Wijaya');
      expect(updated.alamat, 'Jl. Kenanga');
      expect(updated.nomorHp, '081111111111');
    });
  });

  group('NasabahHasTransactionsException', () {
    test('has expected default message', () {
      const exception = NasabahHasTransactionsException();
      expect(
        exception.toString(),
        'Nasabah tidak dapat dihapus karena sudah memiliki riwayat transaksi.',
      );
    });
  });

  group('FormNasabahPage', () {
    testWidgets('validates required fields and phone format', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(home: FormNasabahPage()),
      );

      expect(find.text('Tambah Nasabah'), findsOneWidget);

      await tester.tap(find.text('Simpan Nasabah'));
      await tester.pump();

      expect(find.text('Nama lengkap wajib diisi'), findsOneWidget);
      expect(find.text('Alamat wajib diisi'), findsOneWidget);
      expect(find.text('Nomor HP wajib diisi'), findsOneWidget);

      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(0), 'Budi Santoso');
      await tester.enterText(fields.at(1), 'Jl. Merdeka No. 10');
      await tester.enterText(fields.at(2), 'abc123');
      await tester.tap(find.text('Simpan Nasabah'));
      await tester.pump();

      expect(
        find.text('Nomor HP hanya boleh berisi angka, +, spasi, atau -'),
        findsOneWidget,
      );

      await tester.enterText(fields.at(2), '08123');
      await tester.tap(find.text('Simpan Nasabah'));
      await tester.pump();

      expect(
        find.text('Nomor HP harus terdiri dari 9 hingga 15 digit'),
        findsOneWidget,
      );
    });

    testWidgets('prefills existing data in edit mode', (tester) async {
      const existing = Nasabah(
        id: 7,
        nama: 'Dewi Lestari',
        alamat: 'Jl. Diponegoro No. 22',
        nomorHp: '+62 812-3456-7890',
      );

      await tester.pumpWidget(
        const MaterialApp(home: FormNasabahPage(nasabah: existing)),
      );

      expect(find.text('Edit Nasabah'), findsOneWidget);
      expect(find.text('Dewi Lestari'), findsOneWidget);
      expect(find.text('Jl. Diponegoro No. 22'), findsOneWidget);
      expect(find.text('+62 812-3456-7890'), findsOneWidget);
      expect(find.text('Simpan Perubahan'), findsOneWidget);
    });
  });
}
