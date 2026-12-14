import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:khet_khamar/core/config/api_config.dart';
import 'package:khet_khamar/features/settings/screens/server_screen.dart';

void main() {
  tearDown(() => ApiConfig.localServerUrl = null);
  testWidgets('live option is enabled and laptop input survives selection', (
    tester,
  ) async {
    ApiConfig.localServerUrl = 'http://192.168.0.128:5000/api';
    FlutterSecureStorage.setMockInitialValues({});
    await tester.pumpWidget(
      const ProviderScope(child: MaterialApp(home: ServerScreen())),
    );
    await tester.enterText(
      find.byType(TextField),
      'http://192.168.1.10:5000/api',
    );
    await tester.tap(find.byType(DropdownButtonFormField<bool>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Live server').last);
    await tester.pumpAndSettle();
    expect(
      find.text('https://khet-khamar-demo-api.onrender.com/api'),
      findsOneWidget,
    );
    expect(find.byType(TextField), findsNothing);
    await tester.tap(find.byType(DropdownButtonFormField<bool>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Laptop / demo server').last);
    await tester.pumpAndSettle();
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller!.text,
      'http://192.168.1.10:5000/api',
    );
  });
  testWidgets('returning from live restores the remembered laptop URL', (
    tester,
  ) async {
    ApiConfig.localServerUrl = ApiConfig.liveBaseUrl;
    FlutterSecureStorage.setMockInitialValues({
      'laptop_server_url': 'http://192.168.1.20:5000/api',
    });
    await tester.pumpWidget(
      const ProviderScope(child: MaterialApp(home: ServerScreen())),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byType(DropdownButtonFormField<bool>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Laptop / demo server').last);
    await tester.pumpAndSettle();
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller!.text,
      'http://192.168.1.20:5000/api',
    );
  });
}
