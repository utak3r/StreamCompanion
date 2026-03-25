enum WidgetType { button, video }

class GridWidget {
  final String id;
  final WidgetType type;
  final int x;
  final int y;
  final int width;
  final int height;
  final Map<String, dynamic> data;

  GridWidget({
    required this.id,
    required this.type,
    required this.x,
    required this.y,
    this.width = 1,
    this.height = 1,
    this.data = const {},
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'type': type.index,
    'x': x,
    'y': y,
    'width': width,
    'height': height,
    'data': data,
  };

  factory GridWidget.fromJson(Map<String, dynamic> json) => GridWidget(
    id: json['id'],
    type: WidgetType.values[json['type']],
    x: json['x'],
    y: json['y'],
    width: json['width'] ?? 1,
    height: json['height'] ?? 1,
    data: json['data'] ?? {},
  );

  GridWidget copyWith({
    String? id,
    WidgetType? type,
    int? x,
    int? y,
    int? width,
    int? height,
    Map<String, dynamic>? data,
  }) => GridWidget(
    id: id ?? this.id,
    type: type ?? this.type,
    x: x ?? this.x,
    y: y ?? this.y,
    width: width ?? this.width,
    height: height ?? this.height,
    data: data ?? this.data,
  );
}

class ObsWidgetAction {
  final String type; // e.g., 'SetCurrentProgramScene', 'ToggleInputMute'
  final Map<String, dynamic> params;

  ObsWidgetAction({
    required this.type,
    this.params = const {},
  });

  Map<String, dynamic> toJson() => {
    'type': type,
    'params': params,
  };

  factory ObsWidgetAction.fromJson(Map<String, dynamic> json) => ObsWidgetAction(
    type: json['type'],
    params: json['params'] ?? {},
  );
}
