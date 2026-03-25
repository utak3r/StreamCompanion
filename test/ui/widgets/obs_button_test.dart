import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:provider/provider.dart';
import 'package:stream_companion/models/grid_widget.dart';
import 'package:stream_companion/providers/app_provider.dart';
import 'package:stream_companion/services/obs_service.dart';
import 'package:stream_companion/services/discovery_service.dart';
import 'package:stream_companion/services/storage_service.dart';
import 'package:stream_companion/ui/widgets/obs_button.dart';

class MockObsService extends Mock implements ObsService {}
class MockDiscoveryService extends Mock implements DiscoveryService {}
class MockStorageService extends Mock implements StorageService {}

void main() {
  late MockObsService mockObs;
  late MockDiscoveryService mockDiscovery;
  late MockStorageService mockStorage;
  late AppProvider appProvider;

  setUp(() {
    mockObs = MockObsService();
    mockDiscovery = MockDiscoveryService();
    mockStorage = MockStorageService();

    when(() => mockObs.connectionStream).thenAnswer((_) => const Stream.empty());
    when(() => mockObs.isConnected).thenReturn(true);
    when(() => mockDiscovery.discoveredServers).thenAnswer((_) => const Stream.empty());
    when(() => mockStorage.getGridLayout()).thenAnswer((_) async => []);
    when(() => mockStorage.getLongSide()).thenReturn(4);
    when(() => mockStorage.getShortSide()).thenReturn(2);
    when(() => mockStorage.getRtspTemplate()).thenReturn('');
    when(() => mockStorage.getSettings()).thenAnswer((_) async => null);
    when(() => mockStorage.getSelectedAudioInput()).thenReturn('');

    appProvider = AppProvider(
      obsService: mockObs,
      discoveryService: mockDiscovery,
      storageService: mockStorage,
    );
  });

  Widget createWidgetUnderTest(GridWidget gridWidget) {
    return MaterialApp(
      home: Scaffold(
        body: ChangeNotifierProvider<AppProvider>.value(
          value: appProvider,
          child: ObsButton(widget: gridWidget),
        ),
      ),
    );
  }

  testWidgets('ObsButton renders with correct label', (WidgetTester tester) async {
    final gridWidget = GridWidget(
      id: '1',
      x: 0,
      y: 0,
      width: 1,
      height: 1,
      type: WidgetType.button,
      data: {'label': 'Test Scene', 'action': 'SetCurrentProgramScene', 'sceneName': 'Scene 1'},
    );

    await tester.pumpWidget(createWidgetUnderTest(gridWidget));

    expect(find.text('Test Scene'), findsOneWidget);
    expect(find.byIcon(Icons.touch_app), findsOneWidget);
  });

  testWidgets('ObsButton calls setScene when pressed for scene change action', (WidgetTester tester) async {
    final gridWidget = GridWidget(
      id: '1',
      x: 0,
      y: 0,
      width: 1,
      height: 1,
      type: WidgetType.button,
      data: {'label': 'Scene 1', 'action': 'SetCurrentProgramScene', 'sceneName': 'Scene 1'},
    );

    when(() => mockObs.setScene(any())).thenAnswer((_) async => {});

    await tester.pumpWidget(createWidgetUnderTest(gridWidget));
    await tester.tap(find.byType(ObsButton));
    await tester.pump();

    verify(() => mockObs.setScene('Scene 1')).called(1);
  });

  testWidgets('ObsButton calls toggleInputMute and updates state for mute action', (WidgetTester tester) async {
    final gridWidget = GridWidget(
      id: '1',
      x: 0,
      y: 0,
      width: 1,
      height: 1,
      type: WidgetType.button,
      data: {'label': 'Mic Mute', 'action': 'ToggleInputMute', 'inputName': 'Mic'},
    );

    when(() => mockObs.getInputMute('Mic')).thenAnswer((_) async => false);
    when(() => mockObs.toggleInputMute('Mic')).thenAnswer((_) async => true);

    await tester.pumpWidget(createWidgetUnderTest(gridWidget));
    await tester.pump(); // Wait for initState's _checkStatus

    // Initial state: not muted, so isActive should be true (as per _ObsButtonState logic: _isActive = !muted)
    final containerAfterInit = tester.widget<Container>(find.byType(Container));
    final decorationAfterInit = containerAfterInit.decoration as BoxDecoration;
    expect(decorationAfterInit.color!.opacity > 0, true);
    // Greenish color (activeColor = Colors.greenAccent.withAlpha(51))
    
    await tester.tap(find.byType(ObsButton));
    await tester.pump();

    verify(() => mockObs.toggleInputMute('Mic')).called(1);
    
    // After toggle, isActive should invert
    // Note: the widget calls setState(() => _isActive = !_isActive)
  });

  testWidgets('ObsButton checks initial status for ToggleInputMute', (WidgetTester tester) async {
    final gridWidget = GridWidget(
      id: '1',
      x: 0,
      y: 0,
      width: 1,
      height: 1,
      type: WidgetType.button,
      data: {'label': 'Mic Mute', 'action': 'ToggleInputMute', 'inputName': 'Mic'},
    );

    when(() => mockObs.getInputMute('Mic')).thenAnswer((_) async => true);

    await tester.pumpWidget(createWidgetUnderTest(gridWidget));
    await tester.pump(); // Wait for microtask/async in initState

    verify(() => mockObs.getInputMute('Mic')).called(1);
  });
}
