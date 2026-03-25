import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:obs_websocket/obs_websocket.dart';
import 'package:obs_websocket/request.dart';
import 'package:obs_websocket/event.dart';
import 'package:stream_companion/services/obs_service.dart';
import 'dart:async';

// Mocks
class MockObsWebSocket extends Mock implements ObsWebSocket {}
class MockScenes extends Mock implements Scenes {}
class MockInputs extends Mock implements Inputs {}
class MockSceneListResponse extends Mock implements SceneListResponse {}

class MockSceneItem extends Mock implements SceneItem {}
class MockInput extends Mock implements Input {}

void main() {
  late ObsService obsService;
  late MockObsWebSocket mockObsWebSocket;
  late MockScenes mockScenes;
  late MockInputs mockInputs;

  setUp(() {
    mockObsWebSocket = MockObsWebSocket();
    mockScenes = MockScenes();
    mockInputs = MockInputs();
    obsService = ObsService.testing(mockObsWebSocket);
    obsService.isConnected = true; // Assume connected for most tests

    when(() => mockObsWebSocket.scenes).thenReturn(mockScenes);
    when(() => mockObsWebSocket.inputs).thenReturn(mockInputs);
    when(() => mockObsWebSocket.close()).thenAnswer((_) async => {});
    when(() => mockObsWebSocket.subscribe(any())).thenAnswer((_) => Completer<void>().future);
  });

  /* final testSettings = ObsConnectionSettings(
    host: 'localhost',
    port: 4455,
    password: 'password',
  ); */

  group('ObsService', () {
    group('connection', () {
      test('disconnect should close connection', () async {
        await obsService.disconnect();
        verify(() => mockObsWebSocket.close()).called(1);
        expect(obsService.isConnected, isFalse);
      });
    });

    group('scene actions', () {
      test('getScenes returns a list of scene names on success', () async {
        final mockResponse = MockSceneListResponse();
        final scene1 = MockSceneItem();
        when(() => scene1.sceneName).thenReturn('Scene 1');
        final scene2 = MockSceneItem();
        when(() => scene2.sceneName).thenReturn('Scene 2');

        when(() => mockResponse.scenes).thenReturn([scene1, scene2]);
        when(() => mockScenes.getSceneList()).thenAnswer((_) async => mockResponse);

        final scenes = await obsService.getScenes();

        expect(scenes, ['Scene 1', 'Scene 2']);
        verify(() => mockScenes.getSceneList()).called(1);
      });

      test('getScenes returns empty list on failure', () async {
        when(() => mockScenes.getSceneList()).thenThrow(Exception('error'));

        final scenes = await obsService.getScenes();

        expect(scenes, []);
        verify(() => mockScenes.getSceneList()).called(1);
      });

      test('setScene calls the correct method on the websocket', () async {
        when(() => mockScenes.setCurrentProgramScene(any())).thenAnswer((_) async {});
        await obsService.setScene('Scene 1');
        verify(() => mockScenes.setCurrentProgramScene('Scene 1')).called(1);
      });
    });

    group('audio actions', () {
      test('getInputMute returns mute state', () async {
        when(() => mockInputs.getInputMute(any())).thenAnswer((_) async => true);
        final isMuted = await obsService.getInputMute('Mic/Aux');
        expect(isMuted, isTrue);
        verify(() => mockInputs.getInputMute('Mic/Aux')).called(1);
      });

      test('toggleInputMute calls the correct method', () async {
        when(() => mockInputs.toggleInputMute(inputName: any(named: 'inputName'))).thenAnswer((_) async => true);
        await obsService.toggleInputMute('Mic/Aux');
        verify(() => mockInputs.toggleInputMute(inputName: 'Mic/Aux')).called(1);
      });

      test('getAudioInputs returns a list of inputs', () async {
        final input1 = MockInput();
        when(() => input1.inputName).thenReturn('Mic/Aux');
        final input2 = MockInput();
        when(() => input2.inputName).thenReturn('Desktop Audio');

        when(() => mockInputs.getInputList(null)).thenAnswer((_) async => [input1, input2]);


        final inputs = await obsService.getAudioInputs();

        expect(inputs, ['Mic/Aux', 'Desktop Audio']);
        verify(() => mockInputs.getInputList(null)).called(1);
      });
    });

    group('event handlers', () {
      test('addHandler registers a handler', () {
        void handler(dynamic event) {}
        obsService.addHandler(handler);
        verify(() => mockObsWebSocket.addHandler<dynamic>(handler)).called(1);
      });

      test('addSceneChangedHandler registers a handler for CurrentProgramSceneChanged', () {
        void handler(CurrentProgramSceneChanged event) {}
        obsService.addSceneChangedHandler(handler);
        verify(() => mockObsWebSocket.addHandler<CurrentProgramSceneChanged>(handler)).called(1);
      });

      test('addMuteChangedHandler registers a handler for InputMuteStateChanged', () {
        void handler(InputMuteStateChanged event) {}
        obsService.addMuteChangedHandler(handler);
        verify(() => mockObsWebSocket.addHandler<InputMuteStateChanged>(handler)).called(1);
      });
    });
  });
}
