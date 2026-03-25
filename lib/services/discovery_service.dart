import 'dart:async';
import 'package:bonsoir/bonsoir.dart';
import '../models/obs_connection_settings.dart';

class DiscoveryService {
  BonsoirDiscovery? _discovery;
  final _controller = StreamController<List<ObsConnectionSettings>>.broadcast();

  Stream<List<ObsConnectionSettings>> get discoveredServers => _controller.stream;
  final List<ObsConnectionSettings> _servers = [];

  Future<void> startDiscovery() async {
    _servers.clear();
    _discovery = BonsoirDiscovery(type: '_obswebsocket._tcp');
    await _discovery!.initialize();

    _discovery!.eventStream!.listen((event) {
      if (event is BonsoirDiscoveryServiceFoundEvent || 
          event is BonsoirDiscoveryServiceResolvedEvent) {
        final service = event.service;
        if (service != null) {
          _addService(service);
        }
      }
    });

    await _discovery!.start();
  }

  void _addService(BonsoirService service) {
    final Map<String, dynamic> json = service.toJson();
    final String host = json['host'] ?? service.name;
    final int port = json['port'] ?? 4455;
    
    final exists = _servers.any((s) => s.host == host && s.port == port);
    if (!exists && host.isNotEmpty) {
      _servers.add(ObsConnectionSettings(host: host, port: port, password: ''));
      _controller.add(List.from(_servers));
    }
  }

  Future<void> stopDiscovery() async {
    await _discovery?.stop();
    _discovery = null;
  }

  void dispose() {
    _controller.close();
  }
}
