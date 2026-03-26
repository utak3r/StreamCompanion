import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:obs_websocket/obs_websocket.dart';
import 'package:obs_websocket/event.dart';
import '../models/obs_connection_settings.dart';

class ObsService {
  ObsWebSocket? _obs;
  bool _isConnected = false;
  bool _shouldReconnect = false;
  ObsConnectionSettings? _lastSettings;
  Timer? _reconnectTimer;
  StreamSubscription? _listenSubscription;

  ObsService();

  @visibleForTesting
  ObsService.testing(this._obs);

  final _connectionController = StreamController<bool>.broadcast();
  Stream<bool> get connectionStream => _connectionController.stream;
  bool get isConnected => _isConnected;

  @visibleForTesting
  set isConnected(bool value) {
    _isConnected = value;
  }

  bool _isConnectingInternal = false;

  Future<bool> connect(ObsConnectionSettings settings) async {
    if (_isConnectingInternal) return false;
    _isConnectingInternal = true;

    if (kDebugMode) {
      debugPrint('OBS: Connecting to ${settings.host}:${settings.port}...');
    }
    _lastSettings = settings;
    _reconnectTimer?.cancel();
    _listenSubscription?.cancel();

    try {
      // Close old connection if any
      await _obs?.close();

      _obs = await ObsWebSocket.connect(
        'ws://${settings.host}:${settings.port}',
        password: settings.password,
      );

      if (kDebugMode) {
        debugPrint('OBS: Connected to ${settings.host}:${settings.port}');
      }

      // We don't use .listen future directly anymore, we just start it
      // ignore: unawaited_futures
      _obs
          ?.subscribe(EventSubscription.all)
          .then((_) {
            if (kDebugMode) {
              debugPrint('OBS: Subscribed to all events');
            }
            _handleDisconnect();
          })
          .catchError((e) {
            if (kDebugMode) {
              debugPrint('OBS: Error in listen future: $e');
            }
            _handleDisconnect();
          });

      // Simple delay to ensure background tasks are starting
      await Future.delayed(const Duration(milliseconds: 200));

      _isConnected = true;
      _shouldReconnect = true;
      _isConnectingInternal = false;
      _connectionController.add(true);

      return true;
    } catch (e) {
      if (kDebugMode) {
        debugPrint('OBS Connection Error: $e');
      }
      _isConnected = false;
      _isConnectingInternal = false;
      _connectionController.add(false);

      if (_shouldReconnect) {
        if (kDebugMode) {
          debugPrint('OBS: Will retry in 5s because _shouldReconnect is true');
        }
        _startReconnectTimer();
      }
      return false;
    }
  }

  void _handleDisconnect() {
    // If we're already disconnected or connecting, don't trigger another reconnect
    if (!_isConnected || _isConnectingInternal) return;

    if (kDebugMode) {
      debugPrint('OBS: Disconnected from OBS');
    }
    _isConnected = false;
    _connectionController.add(false);

    if (_shouldReconnect) {
      _startReconnectTimer();
    }
  }

  void _startReconnectTimer() {
    _reconnectTimer?.cancel();
    _reconnectTimer = Timer(const Duration(seconds: 5), () {
      if (_shouldReconnect && !_isConnected && _lastSettings != null) {
        if (kDebugMode) {
          debugPrint('OBS: Reconnecting...');
        }
        connect(_lastSettings!);
      }
    });
  }

  Future<void> disconnect() async {
    _shouldReconnect = false;
    _reconnectTimer?.cancel();
    await _obs?.close();
    _isConnected = false;
    _connectionController.add(false);
  }

  // Scene actions
  Future<List<String>> getScenes() async {
    if (!_isConnected) return [];
    try {
      final response = await _obs?.scenes.getSceneList();
      return response?.scenes.map((s) => s.sceneName).cast<String>().toList() ??
          [];
    } catch (e) {
      _handleDisconnect();
      return [];
    }
  }

  Future<void> setScene(String sceneName) async {
    if (!_isConnected) return;
    try {
      await _obs?.scenes.setCurrentProgramScene(sceneName);
    } catch (e) {
      _handleDisconnect();
    }
  }

  // Audio actions
  Future<bool> getInputMute(String inputName) async {
    if (!_isConnected) return false;
    try {
      final response = await _obs?.inputs.getInputMute(inputName);
      return response ?? false;
    } catch (e) {
      _handleDisconnect();
      return false;
    }
  }

  Future<void> toggleInputMute(String inputName) async {
    if (!_isConnected) return;
    try {
      await _obs?.inputs.toggleInputMute(inputName: inputName);
    } catch (e) {
      _handleDisconnect();
    }
  }

  Future<List<String>> getAudioInputs() async {
    if (!_isConnected) return [];
    try {
      final response = await _obs?.inputs.getInputList(null);
      return response?.map((i) => i.inputName).cast<String>().toList() ?? [];
    } catch (e) {
      _handleDisconnect();
      return [];
    }
  }

  // Events handling using addHandler
  void addHandler<T>(Function(T) handler) {
    _obs?.addHandler<T>(handler);
  }

  void addSceneChangedHandler(Function(CurrentProgramSceneChanged) handler) {
    _obs?.addHandler<CurrentProgramSceneChanged>(handler);
  }

  void addMuteChangedHandler(Function(InputMuteStateChanged) handler) {
    _obs?.addHandler<InputMuteStateChanged>(handler);
  }
}
