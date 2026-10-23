import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:parcel_tracker/main.dart';
import 'package:parcel_tracker/state/app_state.dart';

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  testWidgets('login → parcels → profile', (tester) async {
    final state = AppState();
    await tester.pumpWidget(ParcelTrackerApp(state: state));
    expect(find.text('Please login to your account'), findsOneWidget);

    await tester.tap(find.text('Continue with Google'));
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();

    expect(find.text('My Parcels'), findsOneWidget);
    expect(find.text('Nova Poshta - Books'), findsOneWidget);

    await tester.tap(find.text('Profile').last);
    await tester.pumpAndSettle();
    expect(find.text('Anna Kovalchuk'), findsOneWidget);
  });
}
