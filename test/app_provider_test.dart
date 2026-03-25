import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:stream_companion/models/obs_connection_settings.dart';
import 'package:stream_companion/models/grid_widget.dart';
import 'package:stream_companion/providers/app_provider.dart';
import 'package:stream_companion/services/obs_service.dart';
import 'package:stream_companion/services/discovery_service.dart';
import 'package:stream_companion/services/storage_service.dart';

class MockObsService extends Mock implements ObsService {}
class MockDiscoveryService extends Mock implements DiscoveryService {}
class MockStorageService extends Mock implements StorageService {}

void main() {
  late AppProvider provider;
  late MockObsService mockObs;
  late MockDiscoveryService mockDiscovery;
  late MockStorageService mockStorage;

  late StreamController<bool> connectionStreamController;
  late StreamController<List<ObsConnectionSettings>> discoveryStreamController;

  setUpAll(() {
    registerFallbackValue(ObsConnectionSettings(host: '', port: 0, password: ''));
  });

  setUp(() {
    mockObs = MockObsService();
    mockDiscovery = MockDiscoveryService();
    mockStorage = MockStorageService();

    connectionStreamController = StreamController<bool>.broadcast();
    discoveryStreamController = StreamController<List<ObsConnectionSettings>>.broadcast();

    // Default mock behaviors
    when(() => mockObs.connectionStream).thenAnswer((_) => connectionStreamController.stream);
    when(() => mockObs.isConnected).thenReturn(false);
    
    when(() => mockDiscovery.discoveredServers).thenAnswer((_) => discoveryStreamController.stream);
    
    when(() => mockStorage.getGridLayout()).thenAnswer((_) async => []);
    when(() => mockStorage.getLongSide()).thenReturn(4);
    when(() => mockStorage.getShortSide()).thenReturn(2);
    when(() => mockStorage.getRtspTemplate()).thenReturn('');
    when(() => mockStorage.getSelectedAudioInput()).thenReturn('');
    when(() => mockStorage.getSettings()).thenAnswer((_) async => null);
  });

  tearDown(() {
    connectionStreamController.close();
    discoveryStreamController.close();
  });

  test('Initialization loads layout and settings', () async {
    final settings = ObsConnectionSettings(host: '1.2.3.4', port: 4455, password: 'pw');
    final widgets = [GridWidget(id: '1', x: 0, y: 0, width: 1, height: 1, type: WidgetType.button, data: {})];
    
    when(() => mockStorage.getGridLayout()).thenAnswer((_) async => widgets);
    when(() => mockStorage.getSettings()).thenAnswer((_) async => settings);

    provider = AppProvider(
      obsService: mockObs,
      discoveryService: mockDiscovery,
      storageService: mockStorage,
    );

    // Wait for _init to complete
    await Future.delayed(Duration.zero);

    expect(provider.gridWidgets, widgets);
    expect(provider.lastSettings, settings);
    verify(() => mockStorage.getGridLayout()).called(1);
    verify(() => mockStorage.getSettings()).called(1);
  });

  test('Connect success updates state and saves settings', () async {
    final settings = ObsConnectionSettings(host: '1.2.3.4', port: 4455, password: 'pw');
    when(() => mockObs.connect(any())).thenAnswer((_) async => true);
    when(() => mockStorage.saveSettings(any())).thenAnswer((_) async => {});

    provider = AppProvider(
      obsService: mockObs,
      discoveryService: mockDiscovery,
      storageService: mockStorage,
    );

    final success = await provider.connect(settings);

    expect(success, true);
    expect(provider.isConnecting, false);
    verify(() => mockObs.connect(settings)).called(1);
    verify(() => mockStorage.saveSettings(settings)).called(1);
  });

  test('Connect failure does not save settings', () async {
    final settings = ObsConnectionSettings(host: '1.2.3.4', port: 4455, password: 'pw');
    when(() => mockObs.connect(any())).thenAnswer((_) async => false);

    provider = AppProvider(
      obsService: mockObs,
      discoveryService: mockDiscovery,
      storageService: mockStorage,
    );

    final success = await provider.connect(settings);

    expect(success, false);
    verify(() => mockObs.connect(settings)).called(1);
    verifyNever(() => mockStorage.saveSettings(any()));
  });

  test('Add widget updates grid and saves to storage', () async {
    when(() => mockStorage.saveGridLayout(any())).thenAnswer((_) async => {});
    
    provider = AppProvider(
      obsService: mockObs,
      discoveryService: mockDiscovery,
      storageService: mockStorage,
    );
    
    final widget = GridWidget(id: 'new', x: 1, y: 1, width: 1, height: 1, type: WidgetType.video, data: {});
    await provider.addGridWidget(widget);

    expect(provider.gridWidgets.contains(widget), true);
    verify(() => mockStorage.saveGridLayout(any())).called(1);
  });

  test('Disconnect from OBS updates state', () async {
    provider = AppProvider(
      obsService: mockObs,
      discoveryService: mockDiscovery,
      storageService: mockStorage,
    );

    // Initial state is disconnected
    expect(provider.isConnected, false);

    // Simulate connection
    when(() => mockObs.isConnected).thenReturn(true);
    connectionStreamController.add(true);
    
    // Check if provider updated (using microtask for stream processing)
    await Future.delayed(Duration.zero);
    expect(provider.isConnected, true);

    // Simulate disconnection
    when(() => mockObs.isConnected).thenReturn(false);
    connectionStreamController.add(false);

    await Future.delayed(Duration.zero);
    expect(provider.isConnected, false);
  });

  test('Audio inputs management', () async {
    when(() => mockStorage.getSelectedAudioInput()).thenReturn('Mic');
    when(() => mockObs.getAudioInputs()).thenAnswer((_) async => ['Mic', 'Aux']);
    when(() => mockStorage.setSelectedAudioInput(any())).thenAnswer((_) async => {});

    provider = AppProvider(
      obsService: mockObs,
      discoveryService: mockDiscovery,
      storageService: mockStorage,
    );
    await Future.delayed(Duration.zero);

    // Initial load
    expect(provider.selectedAudioInput, 'Mic');

    // Fetch inputs
    when(() => mockObs.isConnected).thenReturn(true);
    connectionStreamController.add(true);
    await Future.delayed(Duration.zero);
    
    await provider.fetchAudioInputs();
    expect(provider.audioInputs, ['Mic', 'Aux']);

    // Update selection
    await provider.updateSelectedAudioInput('Aux');
    expect(provider.selectedAudioInput, 'Aux');
    verify(() => mockStorage.setSelectedAudioInput('Aux')).called(1);
  });
}
