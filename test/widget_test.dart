import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:mocktail/mocktail.dart';
import 'package:stream_companion/main.dart';
import 'package:stream_companion/providers/app_provider.dart';
import 'package:stream_companion/services/obs_service.dart';
import 'package:stream_companion/services/discovery_service.dart';
import 'package:stream_companion/services/storage_service.dart';

class MockObsService extends Mock implements ObsService {}
class MockDiscoveryService extends Mock implements DiscoveryService {}
class MockStorageService extends Mock implements StorageService {}

void main() {
  testWidgets('App initialization test', (WidgetTester tester) async {
    final mockObs = MockObsService();
    final mockDiscovery = MockDiscoveryService();
    final mockStorage = MockStorageService();

    // Mock initial states
    when(() => mockObs.connectionStream).thenAnswer((_) => const Stream.empty());
    when(() => mockObs.isConnected).thenReturn(false);
    when(() => mockDiscovery.discoveredServers).thenAnswer((_) => const Stream.empty());
    when(() => mockStorage.getGridLayout()).thenAnswer((_) async => []);
    when(() => mockStorage.getLongSide()).thenReturn(4);
    when(() => mockStorage.getShortSide()).thenReturn(2);
    when(() => mockStorage.getRtspTemplate()).thenReturn('');
    when(() => mockStorage.getSettings()).thenAnswer((_) async => null);
    when(() => mockStorage.getSelectedAudioInput()).thenReturn('');

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          Provider<StorageService>.value(value: mockStorage),
          Provider<ObsService>.value(value: mockObs),
          Provider<DiscoveryService>.value(value: mockDiscovery),
          ChangeNotifierProvider<AppProvider>(
            create: (_) => AppProvider(
              obsService: mockObs,
              discoveryService: mockDiscovery,
              storageService: mockStorage,
            ),
          ),
        ],
        child: const StreamCompanionApp(),
      ),
    );

    // Verify if it shows the connection screen initially
    expect(find.text('Connect to OBS'), findsOneWidget);
  });
}
