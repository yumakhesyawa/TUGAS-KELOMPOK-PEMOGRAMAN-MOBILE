import 'package:flutter_test/flutter_test.dart';

import 'package:bank_sampah/main.dart';

void main() {
  testWidgets('App renders main navigation and dashboard', (WidgetTester tester) async {
    await tester.pumpWidget(const BankSampahApp());

    expect(find.text('Bank Sampah'), findsOneWidget);
    expect(find.text('Dashboard'), findsOneWidget);
    expect(find.text('Nasabah'), findsOneWidget);
    expect(find.text('Sampah'), findsOneWidget);
    expect(find.text('Setoran'), findsOneWidget);
    expect(find.text('Saldo'), findsOneWidget);
  });
}
