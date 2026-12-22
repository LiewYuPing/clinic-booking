import 'package:flutter_test/flutter_test.dart';

import 'package:clinic_app/main.dart';

void main() {
  testWidgets('App opens on the Services tab', (tester) async {
    await tester.pumpWidget(const ClinicApp());

    expect(find.text('Clinic Services'), findsOneWidget);
    expect(find.text('My Bookings'), findsOneWidget);
    expect(find.text('Clinic Admin'), findsOneWidget);
  });
}
