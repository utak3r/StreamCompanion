import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/app_provider.dart';
import 'connection_screen.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late TextEditingController _rowsController;
  late TextEditingController _colsController;
  late TextEditingController _rtspController;

  @override
  void initState() {
    super.initState();
    final provider = context.read<AppProvider>();
    _rowsController = TextEditingController(text: provider.longSide.toString());
    _colsController = TextEditingController(text: provider.shortSide.toString());
    _rtspController = TextEditingController(text: provider.rtspTemplate);
    
    if (provider.isConnected) {
      provider.fetchAudioInputs();
    }
  }

  @override
  void dispose() {
    _rowsController.dispose();
    _colsController.dispose();
    _rtspController.dispose();
    super.dispose();
  }

  void _generateDefaultRtsp() {
    final provider = context.read<AppProvider>();
    final host = provider.lastSettings?.host ?? '192.168.1.x';
    setState(() {
      _rtspController.text = 'rtsp://$host:554/live';
    });
  }

  Future<void> _save() async {
    final provider = context.read<AppProvider>();
    final longSide = int.tryParse(_rowsController.text) ?? provider.longSide;
    final shortSide = int.tryParse(_colsController.text) ?? provider.shortSide;
    
    await provider.updateGridConfig(longSide, shortSide);
    await provider.updateRtspTemplate(_rtspController.text);
    
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Settings saved')),
      );
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings'),
        actions: [
          IconButton(
            onPressed: _save,
            icon: const Icon(Icons.save),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text('Grid Layout', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _rowsController,
                  decoration: const InputDecoration(labelText: 'Dłuższy bok (j.)'),
                  keyboardType: TextInputType.number,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: TextField(
                  controller: _colsController,
                  decoration: const InputDecoration(labelText: 'Krótszy bok (j.)'),
                  keyboardType: TextInputType.number,
                ),
              ),
            ],
          ),
          const SizedBox(height: 32),
          const Text('Video / RTSP', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
          const SizedBox(height: 16),
          TextField(
            controller: _rtspController,
            decoration: const InputDecoration(
              labelText: 'Default RTSP Template',
              hintText: 'rtsp://host:port/path',
            ),
          ),
          const SizedBox(height: 8),
          ElevatedButton.icon(
            onPressed: _generateDefaultRtsp,
            icon: const Icon(Icons.auto_fix_high),
            label: const Text('Generate default from OBS IP'),
          ),
          const SizedBox(height: 32),
          const Text('Audio Monitoring', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
          const SizedBox(height: 16),
          Consumer<AppProvider>(
            builder: (context, provider, child) {
              final inputs = provider.audioInputs;
              if (!provider.isConnected) {
                return const Text('Connect to OBS to see audio sources', style: TextStyle(color: Colors.grey));
              }
              if (inputs.isEmpty) {
                return Row(
                  children: [
                    const Expanded(child: Text('No audio sources found or still loading...')),
                    IconButton(
                      icon: const Icon(Icons.refresh),
                      onPressed: () => provider.fetchAudioInputs(),
                    ),
                  ],
                );
              }
              return DropdownButtonFormField<String>(
                initialValue: provider.selectedAudioInput,
                decoration: const InputDecoration(
                  labelText: 'Main Audio Source',
                  hintText: 'Select a source for volume control',
                ),
                items: [
                  const DropdownMenuItem<String>(
                    value: null,
                    child: Text('None (Default)'),
                  ),
                  ...inputs.map((input) => DropdownMenuItem(
                    value: input,
                    child: Text(input),
                  )),
                ],
                onChanged: (value) {
                  provider.updateSelectedAudioInput(value);
                },
              );
            },
          ),
          const SizedBox(height: 32),
          const Text('Connection', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
          const SizedBox(height: 16),
          ListTile(
            leading: const Icon(Icons.sync_alt),
            title: const Text('Change OBS Connection'),
            subtitle: const Text('IP, Port, Password'),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const ConnectionScreen()),
              );
            },
          ),
        ],
      ),
    );
  }
}
