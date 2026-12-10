import 'package:akademikfc/main.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('AkademikFCApp renders configuration message when unconfigured',
      (tester) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: AkademikFCApp(initError: 'Supabase belum dikonfigurasi'),
      ),
    );

    expect(find.text('Konfigurasi Supabase Diperlukan'), findsOneWidget);
    expect(find.text('Supabase belum dikonfigurasi'), findsOneWidget);
  });
}
