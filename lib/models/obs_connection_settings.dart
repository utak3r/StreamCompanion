class ObsConnectionSettings {
  final String host;
  final int port;
  final String password;

  ObsConnectionSettings({
    required this.host,
    required this.port,
    required this.password,
  });

  Map<String, dynamic> toJson() => {
    'host': host,
    'port': port,
    'password': password,
  };

  factory ObsConnectionSettings.fromJson(Map<String, dynamic> json) => ObsConnectionSettings(
    host: json['host'] ?? '',
    port: json['port'] ?? 4455,
    password: json['password'] ?? '',
  );

  @override
  String toString() => 'ObsConnectionSettings(host: $host, port: $port)';
}
