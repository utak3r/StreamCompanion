import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/app_provider.dart';
import '../../models/grid_widget.dart';

class ObsButton extends StatefulWidget {
  final GridWidget widget;
  const ObsButton({super.key, required this.widget});

  @override
  State<ObsButton> createState() => _ObsButtonState();
}

class _ObsButtonState extends State<ObsButton> {
  bool _isActive = false;
  bool _isConnected = false;
  StreamSubscription? _connectionSubscription;

  @override
  void initState() {
    super.initState();
    final obs = context.read<AppProvider>().obs;
    _isConnected = obs.isConnected;
    _connectionSubscription = obs.connectionStream.listen((isConnected) {
      if (mounted) {
        setState(() {
          _isConnected = isConnected;
        });
        if (isConnected) {
          _checkStatus();
        }
      }
    });
    if (_isConnected) {
      _checkStatus();
    }
  }

  @override
  void dispose() {
    _connectionSubscription?.cancel();
    super.dispose();
  }

  void _checkStatus() async {
    final obs = context.read<AppProvider>().obs;
    final action = widget.widget.data['action'];
    if (action == 'ToggleInputMute') {
      final inputName = widget.widget.data['inputName'];
      final muted = await obs.getInputMute(inputName);
      if (mounted) {
        setState(() => _isActive = !muted);
      }
    }
    // TODO: Other status checks (e.g., current scene)
  }

  void _onPressed() async {
    if (!_isConnected) {
      print('ObsButton: ignored press, not connected.');
      return;
    }

    final obs = context.read<AppProvider>().obs;
    final action = widget.widget.data['action'];

    if (action == 'SetCurrentProgramScene') {
      final sceneName = widget.widget.data['sceneName'];
      if (sceneName is String) {
        print('ObsButton: Changing scene to $sceneName');
        await obs.setScene(sceneName);
      } else {
        print(
          'ObsButton Error: sceneName is null or not a String for SetCurrentProgramScene action.',
        );
      }
    } else if (action == 'ToggleInputMute') {
      final inputName = widget.widget.data['inputName'];
      if (inputName is String) {
        print('ObsButton: Toggling mute for $inputName');
        await obs.toggleInputMute(inputName);
        if (mounted) {
          setState(() => _isActive = !_isActive);
        }
      } else {
        print(
          'ObsButton Error: inputName is null or not a String for ToggleInputMute action.',
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final action = widget.widget.data['action'];
    final label = widget.widget.data['label'] ?? 'Button';
    final isSceneButton = action == 'SetCurrentProgramScene';

    final Color baseColor;
    if (isSceneButton) {
      baseColor = Colors.orangeAccent;
    } else {
      baseColor = _isActive ? Colors.greenAccent : Colors.redAccent;
    }

    final color = !_isConnected
        ? Colors.grey.withAlpha(51)
        : baseColor.withAlpha(51);
    final borderColor = !_isConnected ? Colors.grey : baseColor;

    return InkWell(
      onTap: _onPressed,
      child: Container(
        decoration: BoxDecoration(
          color: color,
          border: Border.all(color: borderColor, width: 0.5),
          borderRadius: BorderRadius.circular(4),
        ),
        child: Center(
          child: FittedBox(
            fit: BoxFit.contain,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
              child: Text(label, style: const TextStyle(height: 1.0)),
            ),
          ),
        ),
      ),
    );
  }
}
