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

  @override
  void initState() {
    super.initState();
    _checkStatus();
  }

  void _checkStatus() async {
    final obs = context.read<AppProvider>().obs;
    final action = widget.widget.data['action'];
    if (action == 'ToggleInputMute') {
      final inputName = widget.widget.data['inputName'];
      final muted = await obs.getInputMute(inputName);
      setState(() => _isActive = !muted);
    }
    // TODO: Other status checks (e.g., current scene)
  }

  void _onPressed() async {
    final obs = context.read<AppProvider>().obs;
    final action = widget.widget.data['action'];
    
    if (action == 'SetCurrentProgramScene') {
      final sceneName = widget.widget.data['sceneName'];
      print('ObsButton: Changing scene to $sceneName');
      await obs.setScene(sceneName);
    } else if (action == 'ToggleInputMute') {
      final inputName = widget.widget.data['inputName'];
      print('ObsButton: Toggling mute for $inputName');
      await obs.toggleInputMute(inputName);
      setState(() => _isActive = !_isActive);
    }
  }

  @override
  Widget build(BuildContext context) {
    final label = widget.widget.data['label'] ?? 'Button';
    final activeColor = Colors.greenAccent.withAlpha(51);
    final inactiveColor = Colors.redAccent.withAlpha(51);

    return InkWell(
      onTap: _onPressed,
      child: Container(
        decoration: BoxDecoration(
          color: _isActive ? activeColor : inactiveColor,
          border: Border.all(color: _isActive ? Colors.greenAccent : Colors.redAccent, width: 0.5),
          borderRadius: BorderRadius.circular(4),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.touch_app, size: 24),
            Text(label, style: const TextStyle(fontSize: 10), textAlign: TextAlign.center, overflow: TextOverflow.ellipsis),
          ],
        ),
      ),
    );
  }
}
