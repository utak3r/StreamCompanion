import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:provider/provider.dart';
import '../../models/obs_connection_settings.dart';
import '../../providers/app_provider.dart';

class ConnectionScreen extends StatefulWidget {
  const ConnectionScreen({super.key});

  @override
  State<ConnectionScreen> createState() => _ConnectionScreenState();
}

class _ConnectionScreenState extends State<ConnectionScreen> {
  final _hostController = TextEditingController();
  final _portController = TextEditingController(text: '4455');
  final _passwordController = TextEditingController();
  bool _initialized = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized) {
      final settings = context.watch<AppProvider>().lastSettings;
      if (settings != null) {
        _hostController.text = settings.host;
        _portController.text = settings.port.toString();
        _passwordController.text = settings.password;
        _initialized = true;
      }
    }
  }

  void _onScanQR() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) => SizedBox(
        height: MediaQuery.of(context).size.height * 0.7,
        child: MobileScanner(
          onDetect: (capture) {
            final List<Barcode> barcodes = capture.barcodes;
            for (final barcode in barcodes) {
              final String? code = barcode.rawValue;
              if (code != null) {
                try {
                  final data = jsonDecode(code);
                  setState(() {
                    _hostController.text = data['address'] ?? '';
                    _portController.text = (data['port'] ?? 4455).toString();
                    _passwordController.text = data['password'] ?? '';
                  });
                } catch (e) {
                  // If not JSON, maybe just password? Or invalid.
                  setState(() => _passwordController.text = code);
                }
                Navigator.pop(context);
                break;
              }
            }
          },
        ),
      ),
    );
  }

  void _onConnect() async {
    final provider = context.read<AppProvider>();
    final settings = ObsConnectionSettings(
      host: _hostController.text,
      port: int.tryParse(_portController.text) ?? 4455,
      password: _passwordController.text,
    );
    
    final success = await provider.connect(settings);
    if (!success && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Failed to connect to OBS')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AppProvider>();

    return Scaffold(
      appBar: AppBar(title: const Text('Connect to OBS')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (provider.isConnecting)
                  const Center(child: CircularProgressIndicator())
                else ...[
                  const Text('Detected Servers:', style: TextStyle(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  SizedBox(
                    height: 120,
                    child: ListView.builder(
                      scrollDirection: Axis.horizontal,
                      itemCount: provider.discoveredServers.length,
                      itemBuilder: (context, index) {
                        final server = provider.discoveredServers[index];
                        return Card(
                          child: InkWell(
                            onTap: () => setState(() => _hostController.text = server.host),
                            child: Container(
                              width: 150,
                              padding: const EdgeInsets.all(8),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  const Icon(Icons.computer),
                                  Text(server.host, overflow: TextOverflow.ellipsis),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 24),
                  TextField(
                    controller: _hostController,
                    decoration: const InputDecoration(labelText: 'Host IP (e.g. 192.168.1.50)'),
                  ),
                  TextField(
                    controller: _portController,
                    decoration: const InputDecoration(labelText: 'Port'),
                    keyboardType: TextInputType.number,
                  ),
                  TextField(
                    controller: _passwordController,
                    decoration: const InputDecoration(labelText: 'Password'),
                    obscureText: true,
                  ),
                  const SizedBox(height: 24),
                  ElevatedButton.icon(
                    onPressed: _onScanQR,
                    icon: const Icon(Icons.qr_code_scanner),
                    label: const Text('Scan OBS QR Code'),
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: _onConnect,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Theme.of(context).colorScheme.primary,
                      foregroundColor: Colors.white,
                    ),
                    child: const Text('Connect'),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
