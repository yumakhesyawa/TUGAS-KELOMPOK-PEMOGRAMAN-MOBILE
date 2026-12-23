import 'penarikan_service.dart';
import 'setoran_service.dart';

/// Menghitung saldo secara dinamis dari total setoran dikurangi total penarikan.
/// Tidak menggunakan tabel saldo terpisah.
class SaldoService {
  final SetoranService _setoranService;
  final PenarikanService _penarikanService;

  SaldoService({
    SetoranService? setoranService,
    PenarikanService? penarikanService,
  })  : _setoranService = setoranService ?? SetoranService(),
        _penarikanService = penarikanService ?? PenarikanService();

  Future<double> getTotalSaldo() async {
    final totalSetoran = await _setoranService.getTotalNilaiSetoran();
    final totalPenarikan = await _penarikanService.getTotalPenarikan();
    return totalSetoran - totalPenarikan;
  }

  Future<double> getSaldoByNasabah(int nasabahId) async {
    final totalSetoran =
        await _setoranService.getTotalNilaiSetoranByNasabah(nasabahId);
    final totalPenarikan =
        await _penarikanService.getTotalPenarikanByNasabah(nasabahId);
    return totalSetoran - totalPenarikan;
  }
}
