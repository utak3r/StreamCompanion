import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/grid_widget.dart';
import '../../providers/app_provider.dart';

class AddWidgetDialog extends StatefulWidget {
  final int x;
  final int y;
  final GridWidget? initialWidget;
  
  const AddWidgetDialog({
    super.key, 
    required this.x, 
    required this.y,
    this.initialWidget,
  });

  @override
  State<AddWidgetDialog> createState() => _AddWidgetDialogState();
}

class _AddWidgetDialogState extends State<AddWidgetDialog> {
  late WidgetType _type;
  late int _width;
  late int _height;
  late String _label;
  late String _selectedAction;
  late String _nameParam;
  late TextEditingController _rtspController;

  List<String> _scenes = [];
  List<String> _audioInputs = [];

  @override
  void initState() {
    super.initState();
    final provider = context.read<AppProvider>();
    
    if (widget.initialWidget != null) {
      final w = widget.initialWidget!;
      _type = w.type;
      _width = w.width;
      _height = w.height;
      _label = w.data['label'] ?? '';
      _selectedAction = w.data['action'] ?? 'SetCurrentProgramScene';
      _nameParam = w.data['scene'] ?? w.data['input'] ?? '';
      _rtspController = TextEditingController(text: w.data['rtspUrl'] ?? provider.rtspTemplate);
    } else {
      _type = WidgetType.button;
      _width = 1;
      _height = 1;
      _label = '';
      _selectedAction = 'SetCurrentProgramScene';
      _nameParam = '';
      _rtspController = TextEditingController(text: provider.rtspTemplate);
    }
    
    _fetchObsData();
  }

  @override
  void dispose() {
    _rtspController.dispose();
    super.dispose();
  }

  void _fetchObsData() async {
    final provider = context.read<AppProvider>();
    final scenes = await provider.obs.getScenes();
    final audioInputs = await provider.obs.getAudioInputs();
    
    setState(() {
      _scenes = scenes;
      _audioInputs = audioInputs;
      
      if (_selectedAction == 'SetCurrentProgramScene' && _scenes.isNotEmpty && _nameParam.isEmpty) {
        _nameParam = _scenes.first;
      } else if (_selectedAction == 'ToggleInputMute' && _audioInputs.isNotEmpty && _nameParam.isEmpty) {
        _nameParam = _audioInputs.first;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.initialWidget != null;
    
    return AlertDialog(
      title: Text(isEditing ? 'Edit Widget' : 'Add Widget'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            DropdownButtonFormField<WidgetType>(
              initialValue: _type,
              items: WidgetType.values.map((t) => DropdownMenuItem(value: t, child: Text(t.name.toUpperCase()))).toList(),
              onChanged: (v) => setState(() => _type = v!),
              decoration: const InputDecoration(labelText: 'Widget Type'),
            ),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    initialValue: _width.toString(),
                    decoration: const InputDecoration(labelText: 'Width'),
                    keyboardType: TextInputType.number,
                    onChanged: (v) => _width = int.tryParse(v) ?? 1,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: TextFormField(
                    initialValue: _height.toString(),
                    decoration: const InputDecoration(labelText: 'Height'),
                    keyboardType: TextInputType.number,
                    onChanged: (v) => _height = int.tryParse(v) ?? 1,
                  ),
                ),
              ],
            ),
            if (_type == WidgetType.button) ...[
              TextFormField(
                initialValue: _label,
                decoration: const InputDecoration(labelText: 'Label'),
                onChanged: (v) => _label = v,
              ),
              DropdownButtonFormField<String>(
                initialValue: _selectedAction,
                items: const [
                  DropdownMenuItem(value: 'SetCurrentProgramScene', child: Text('Change Scene')),
                  DropdownMenuItem(value: 'ToggleInputMute', child: Text('Toggle Mute')),
                ],
                onChanged: (v) => setState(() {
                  _selectedAction = v!;
                  if (_selectedAction == 'SetCurrentProgramScene' && _scenes.isNotEmpty) {
                    _nameParam = _scenes.first;
                  } else if (_selectedAction == 'ToggleInputMute' && _audioInputs.isNotEmpty) {
                    _nameParam = _audioInputs.first;
                  }
                }),
                decoration: const InputDecoration(labelText: 'Action'),
              ),
              if (_selectedAction == 'SetCurrentProgramScene')
                DropdownButtonFormField<String>(
                  initialValue: _nameParam.isNotEmpty && _scenes.contains(_nameParam) ? _nameParam : null,
                  items: _scenes.map((s) => DropdownMenuItem(value: s, child: Text(s))).toList(),
                  onChanged: (v) => setState(() => _nameParam = v ?? ''),
                  decoration: const InputDecoration(labelText: 'Select Scene'),
                ),
              if (_selectedAction == 'ToggleInputMute')
                DropdownButtonFormField<String>(
                  initialValue: _nameParam.isNotEmpty && _audioInputs.contains(_nameParam) ? _nameParam : null,
                  items: _audioInputs.map((i) => DropdownMenuItem(value: i, child: Text(i))).toList(),
                  onChanged: (v) => setState(() => _nameParam = v ?? ''),
                  decoration: const InputDecoration(labelText: 'Select Audio Input'),
                ),
            ] else ...[
              TextFormField(
                controller: _rtspController,
                decoration: InputDecoration(
                  labelText: 'RTSP URL',
                  hintText: context.read<AppProvider>().rtspTemplate,
                  suffixIcon: IconButton(
                    icon: const Icon(Icons.auto_fix_high),
                    onPressed: () {
                      _rtspController.text = context.read<AppProvider>().rtspTemplate;
                    },
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        ElevatedButton(
          onPressed: () {
            final data = <String, dynamic>{};
            if (_type == WidgetType.button) {
              data['label'] = _label;
              data['action'] = _selectedAction;
              if (_selectedAction == 'SetCurrentProgramScene') data['scene'] = _nameParam;
              if (_selectedAction == 'ToggleInputMute') data['input'] = _nameParam;
            } else {
              data['rtspUrl'] = _rtspController.text;
            }

            final newWidget = GridWidget(
              id: isEditing ? widget.initialWidget!.id : DateTime.now().millisecondsSinceEpoch.toString(),
              type: _type,
              x: widget.x,
              y: widget.y,
              width: _width,
              height: _height,
              data: data,
            );
            
            final provider = context.read<AppProvider>();
            if (isEditing) {
              provider.updateGridWidget(newWidget);
            } else {
              provider.addGridWidget(newWidget);
            }
            Navigator.pop(context);
          },
          child: Text(isEditing ? 'Save' : 'Add'),
        ),
      ],
    );
  }
}
