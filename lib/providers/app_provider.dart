import 'dart:async';
import 'package:flutter/material.dart';
import '../models/obs_connection_settings.dart';
import '../models/grid_widget.dart';
import '../services/obs_service.dart';
import '../services/discovery_service.dart';
import '../services/storage_service.dart';

class AppProvider extends ChangeNotifier {
  final ObsService _obsService;
  final DiscoveryService _discoveryService;
  final StorageService _storageService;

  bool _isConnected = false;
  bool _isConnecting = false;
  List<ObsConnectionSettings> _discoveredServers = [];
  List<GridWidget> _gridWidgets = [];
  int _longSide = 4;
  int _shortSide = 2;
  String _rtspTemplate = '';
  ObsConnectionSettings? _lastSettings;
  List<String> _audioInputs = [];
  String? _selectedAudioInput;

  AppProvider({
    required ObsService obsService,
    required DiscoveryService discoveryService,
    required StorageService storageService,
  }) : _obsService = obsService,
       _discoveryService = discoveryService,
       _storageService = storageService {
    _init();
  }

  bool get isConnected => _isConnected;
  bool get isConnecting => _isConnecting;
  List<ObsConnectionSettings> get discoveredServers => _discoveredServers;
  List<GridWidget> get gridWidgets => _gridWidgets;
  int get longSide => _longSide;
  int get shortSide => _shortSide;
  String get rtspTemplate => _rtspTemplate;
  ObsConnectionSettings? get lastSettings => _lastSettings;
  List<String> get audioInputs => _audioInputs;
  String? get selectedAudioInput => _selectedAudioInput;
  ObsService get obs => _obsService;

  Future<void> _init() async {
    _lastSettings = await _storageService.getSettings();
    _gridWidgets = await _storageService.getGridLayout();
    _longSide = _storageService.getLongSide();
    _shortSide = _storageService.getShortSide();
    _rtspTemplate = _storageService.getRtspTemplate();
    _selectedAudioInput = _storageService.getSelectedAudioInput();
    if (_selectedAudioInput?.isEmpty ?? true) _selectedAudioInput = null;

    _isConnected = _obsService.isConnected;

    _obsService.connectionStream.listen((connected) {
      _isConnected = connected;
      notifyListeners();
    });

    _discoveryService.discoveredServers.listen((servers) {
      _discoveredServers = servers;
      notifyListeners();
    });

    notifyListeners();
  }

  Future<void> startDiscovery() => _discoveryService.startDiscovery();
  Future<void> stopDiscovery() => _discoveryService.stopDiscovery();

  Future<bool> connect(ObsConnectionSettings settings) async {
    _isConnecting = true;
    notifyListeners();

    final success = await _obsService.connect(settings);
    if (success) {
      await _storageService.saveSettings(settings);
      _lastSettings = settings;
    }

    _isConnecting = false;
    notifyListeners();
    return success;
  }

  void _validateWidgetPlacement(GridWidget widget) {
    if (widget.preserveAspectRatio && (widget.y + widget.width > _shortSide)) {
      throw 'Widget is too wide for its position and will not fit when the screen is rotated. Move it to the left or reduce its width.';
    }
  }

  Future<void> addGridWidget(GridWidget widget) async {
    _validateWidgetPlacement(widget);
    _gridWidgets.add(widget);
    await _storageService.saveGridLayout(_gridWidgets);
    notifyListeners();
  }

  Future<void> removeGridWidget(String id) async {
    _gridWidgets.removeWhere((w) => w.id == id);
    await _storageService.saveGridLayout(_gridWidgets);
    notifyListeners();
  }

  Future<void> updateGridWidget(GridWidget widget) async {
    _validateWidgetPlacement(widget);
    final index = _gridWidgets.indexWhere((w) => w.id == widget.id);
    if (index != -1) {
      _gridWidgets[index] = widget;
      await _storageService.saveGridLayout(_gridWidgets);
      notifyListeners();
    }
  }

  Future<void> updateGridConfig(int longSide, int shortSide) async {
    _longSide = longSide;
    _shortSide = shortSide;
    await _storageService.setLongSide(longSide);
    await _storageService.setShortSide(shortSide);
    notifyListeners();
  }

  Future<void> updateRtspTemplate(String template) async {
    _rtspTemplate = template;
    await _storageService.setRtspTemplate(template);
    notifyListeners();
  }

  Future<void> fetchAudioInputs() async {
    if (!_isConnected) return;
    _audioInputs = await _obsService.getAudioInputs();
    notifyListeners();
  }

  Future<void> updateSelectedAudioInput(String? inputName) async {
    _selectedAudioInput = inputName;
    await _storageService.setSelectedAudioInput(inputName ?? '');
    notifyListeners();
  }
}
