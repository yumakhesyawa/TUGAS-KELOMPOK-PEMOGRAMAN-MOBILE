import 'package:flutter_test/flutter_test.dart';

import 'package:bank_sampah/services/penarikan_service.dart';
import 'package:bank_sampah/services/saldo_service.dart';
import 'package:bank_sampah/utils/format_helper.dart';

void main() {
  group('SaldoService.hitungSaldo', () {
    test('nasabah belum mempunyai setoran maupun penarikan', () {
      expect(SaldoService.hitungSaldo(totalSetoran: 0, totalPenarikan: 0), 0);
    });

    test('nasabah mempunyai setoran tanpa penarikan', () {
      expect(
        SaldoService.hitungSaldo(totalSetoran: 200000, totalPenarikan: 0),
        200000,
      );
    });

    test('nasabah mempunyai setoran dan penarikan', () {
      expect(
        SaldoService.hitungSaldo(totalSetoran: 200000, totalPenarikan: 50000),
        150000,
      );
    });

    test('penarikan seluruh saldo menghasilkan nol', () {
      expect(
        SaldoService.hitungSaldo(totalSetoran: 100000, totalPenarikan: 100000),
        0,
      );
    });
  });

  group('SaldoNasabah model', () {
    test('fromMap computes saldo and hasTransaksi accurately', () {
      final kosong = SaldoNasabah.fromMap({
        'nasabah_id': 1,
        'nama_nasabah': 'Budi',
        'alamat': 'Jl. A',
        'nomor_hp': '081234567890',
        'total_setoran': 0,
        'jumlah_setoran': 0,
        'total_penarikan': 0,
        'jumlah_penarikan': 0,
      });
      expect(kosong.saldo, 0);
      expect(kosong.hasTransaksi, isFalse);

      final aktif = SaldoNasabah.fromMap({
        'nasabah_id': 2,
        'nama_nasabah': 'Siti',
        'alamat': 'Jl. B',
        'nomor_hp': '081298765432',
        'total_setoran': 200000,
        'jumlah_setoran': 2,
        'total_penarikan': 50000,
        'jumlah_penarikan': 1,
      });
      expect(aktif.saldo, 150000);
      expect(aktif.hasTransaksi, isTrue);
    });
  });

  group('PenarikanService.validatePenarikanInput', () {
    test('menolak jika nasabah belum dipilih', () {
      expect(
        () => PenarikanService.validatePenarikanInput(
          nasabahId: null,
          jumlah: 50000,
          saldoTersedia: 100000,
        ),
        throwsA(
          isA<PenarikanValidationException>().having(
            (e) => e.message,
            'message',
            'Nasabah wajib dipilih.',
          ),
        ),
      );
    });

    test('menolak jika nominal null atau tidak valid', () {
      expect(
        () => PenarikanService.validatePenarikanInput(
          nasabahId: 1,
          jumlah: null,
          saldoTersedia: 100000,
        ),
        throwsA(isA<PenarikanValidationException>()),
      );
      expect(
        () => PenarikanService.validatePenarikanInput(
          nasabahId: 1,
          jumlah: double.nan,
          saldoTersedia: 100000,
        ),
        throwsA(isA<PenarikanValidationException>()),
      );
    });

    test('menolak jika nominal nol atau negatif', () {
      expect(
        () => PenarikanService.validatePenarikanInput(
          nasabahId: 1,
          jumlah: 0,
          saldoTersedia: 100000,
        ),
        throwsA(
          isA<PenarikanValidationException>().having(
            (e) => e.message,
            'message',
            'Nominal penarikan harus lebih besar dari nol.',
          ),
        ),
      );
      expect(
        () => PenarikanService.validatePenarikanInput(
          nasabahId: 1,
          jumlah: -10000,
          saldoTersedia: 100000,
        ),
        throwsA(
          isA<PenarikanValidationException>().having(
            (e) => e.message,
            'message',
            'Nominal penarikan harus lebih besar dari nol.',
          ),
        ),
      );
    });

    test('menolak jika nasabah belum memiliki saldo', () {
      expect(
        () => PenarikanService.validatePenarikanInput(
          nasabahId: 1,
          jumlah: 10000,
          saldoTersedia: 0,
        ),
        throwsA(
          isA<PenarikanValidationException>().having(
            (e) => e.message,
            'message',
            'Nasabah belum memiliki saldo yang dapat ditarik.',
          ),
        ),
      );
    });

    test('menolak jika nominal melebihi saldo tersedia', () {
      expect(
        () => PenarikanService.validatePenarikanInput(
          nasabahId: 1,
          jumlah: 120000,
          saldoTersedia: 100000,
        ),
        throwsA(
          isA<PenarikanValidationException>().having(
            (e) => e.message,
            'message',
            'Saldo tidak mencukupi.',
          ),
        ),
      );
    });

    test('mengizinkan penarikan valid dan penarikan seluruh saldo', () {
      expect(
        () => PenarikanService.validatePenarikanInput(
          nasabahId: 1,
          jumlah: 30000,
          saldoTersedia: 100000,
        ),
        returnsNormally,
      );
      expect(
        () => PenarikanService.validatePenarikanInput(
          nasabahId: 1,
          jumlah: 100000,
          saldoTersedia: 100000,
        ),
        returnsNormally,
      );
    });
  });

  group('FormatHelper', () {
    test('formatRupiah formats consistently without space', () {
      expect(FormatHelper.formatRupiah(0), 'Rp0');
      expect(FormatHelper.formatRupiah(150000), 'Rp150.000');
      expect(FormatHelper.formatRupiah(1250000), 'Rp1.250.000');
      expect(FormatHelper.formatRupiah(-50000), '-Rp50.000');
    });

    test('parseNominal parses common Rupiah inputs', () {
      expect(FormatHelper.parseNominal('50000'), 50000);
      expect(FormatHelper.parseNominal('50.000'), 50000);
      expect(FormatHelper.parseNominal('Rp 100.000'), 100000);
      expect(FormatHelper.parseNominal('abc'), isNull);
      expect(FormatHelper.parseNominal(''), isNull);
    });

    test('toIsoDate and formatTanggalDisplay format dates properly', () {
      final date = DateTime(2026, 12, 5);
      expect(FormatHelper.toIsoDate(date), '2026-12-05');
      expect(FormatHelper.formatTanggalDisplay('2026-12-05'), '05 Des 2026');
    });
  });
}
