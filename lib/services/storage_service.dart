import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/obs_connection_settings.dart';
import '../models/grid_widget.dart';

class StorageService {
  static const String _keySettings = 'obs_settings';
  static const String _keyGrid = 'grid_layout';
  static const String _keyAudio = 'selected_audio_source';

  final SharedPreferences _prefs;

  StorageService(this._prefs);

  Future<void> saveSettings(ObsConnectionSettings settings) async {
    await _prefs.setString(_keySettings, jsonEncode(settings.toJson()));
  }

  Future<ObsConnectionSettings?> getSettings() async {
    final data = _prefs.getString(_keySettings);
    if (data == null) return null;
    return ObsConnectionSettings.fromJson(jsonDecode(data));
  }

  // Settings
  int getLongSide() => _prefs.getInt('grid_long') ?? 4;
  Future<void> setLongSide(int count) => _prefs.setInt('grid_long', count);

  int getShortSide() => _prefs.getInt('grid_short') ?? 2;
  Future<void> setShortSide(int count) => _prefs.setInt('grid_short', count);

  String getRtspTemplate() => _prefs.getString('rtsp_template') ?? '';
  Future<void> setRtspTemplate(String template) => _prefs.setString('rtsp_template', template);

  String getSelectedAudioInput() => _prefs.getString(_keyAudio) ?? '';
  Future<void> setSelectedAudioInput(String inputName) => _prefs.setString(_keyAudio, inputName);

  // Layout caching
  Future<void> saveGridLayout(List<GridWidget> widgets) async {
    final data = widgets.map((w) => w.toJson()).toList();
    await _prefs.setString(_keyGrid, jsonEncode(data));
  }

  Future<List<GridWidget>> getGridLayout() async {
    final data = _prefs.getString(_keyGrid);
    if (data == null) return [];
    final list = jsonDecode(data) as List;
    return list.map((json) => GridWidget.fromJson(json)).toList();
  }
}
