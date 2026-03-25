import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';
import '../../models/grid_widget.dart';
import '../../providers/app_provider.dart';
import 'add_widget_dialog.dart';
import 'obs_video.dart';

class DashboardGrid extends StatelessWidget {
  const DashboardGrid({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AppProvider>();
    final orientation = MediaQuery.of(context).orientation;
    final bool isLandscape = orientation == Orientation.landscape;
    
    final longSide = provider.longSide;
    final shortSide = provider.shortSide;

    // Determine grid dimensions based on orientation
    final int cols = isLandscape ? longSide : shortSide;
    final int rows = isLandscape ? shortSide : longSide;

    final widgets = provider.gridWidgets;
    
    // Map of (col, row) to widget or null
    final Map<String, GridWidget> occupancyMap = {};
    for (var w in widgets) {
      // In portrait, we swap x and y to keep long-side position relative
      int col = isLandscape ? w.x : w.y;
      int row = isLandscape ? w.y : w.x;
      int wSpan = isLandscape ? w.width : w.height;
      int hSpan = isLandscape ? w.height : w.width;

      for (int i = 0; i < wSpan; i++) {
        for (int j = 0; j < hSpan; j++) {
          occupancyMap['${col + i},${row + j}'] = w;
        }
      }
    }

    final List<Widget> children = [];
    final Set<String> processedWidgetIds = {};

    for (int r = 0; r < rows; r++) {
      for (int c = 0; c < cols; c++) {
        final key = '$c,$r';
        final widgetAtCell = occupancyMap[key];

        if (widgetAtCell != null) {
          if (!processedWidgetIds.contains(widgetAtCell.id)) {
            processedWidgetIds.add(widgetAtCell.id);
            int wSpan = isLandscape ? widgetAtCell.width : widgetAtCell.height;
            int hSpan = isLandscape ? widgetAtCell.height : widgetAtCell.width;
            
            children.add(
              StaggeredGridTile.count(
                crossAxisCellCount: wSpan,
                mainAxisCellCount: hSpan,
                child: _buildWidget(context, widgetAtCell),
              ),
            );
          }
        } else {
          // Empty cell: calculate corresponding (x_long, y_short) for adding
          int xLong = isLandscape ? c : r;
          int yShort = isLandscape ? r : c;
          
          children.add(
            StaggeredGridTile.count(
              crossAxisCellCount: 1,
              mainAxisCellCount: 1,
              child: _buildEmptyCell(context, xLong, yShort),
            ),
          );
        }
      }
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(8),
      child: StaggeredGrid.count(
        crossAxisCount: cols,
        mainAxisSpacing: 8,
        crossAxisSpacing: 8,
        children: children,
      ),
    );
  }

  Widget _buildWidget(BuildContext context, GridWidget widget) {
    return GestureDetector(
      onLongPress: () => _showContextMenu(context, widget),
      child: Card(
        clipBehavior: Clip.antiAlias,
        margin: EdgeInsets.zero,
        child: Stack(
          children: [
            if (widget.type == WidgetType.video)
              ObsVideo(widget: widget)
            else
              _buildButton(context, widget),
            Positioned(
              top: 4,
              right: 4,
              child: Opacity(
                opacity: 0.5,
                child: Text(
                  widget.id.substring(math.max(0, widget.id.length - 4)),
                  style: const TextStyle(fontSize: 10),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildButton(BuildContext context, GridWidget widget) {
    final provider = context.read<AppProvider>();
    final action = widget.data['action'] as String?;
    final isMute = action == 'toggleMute' || action == 'ToggleInputMute';
    
    return InkWell(
      onTap: () {
        if (action == 'setScene' || action == 'SetCurrentProgramScene') {
          provider.obs.setScene(widget.data['scene'] ?? '');
        } else if (action == 'toggleMute' || action == 'ToggleInputMute') {
          provider.obs.toggleInputMute(widget.data['input'] ?? '');
        }
      },
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(isMute ? Icons.mic : Icons.touch_app),
            const SizedBox(height: 4),
            Text(
              widget.data['label'] ?? action ?? 'button',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyCell(BuildContext context, int x, int y) {
    return Card(
      color: Colors.black26,
      margin: EdgeInsets.zero,
      child: InkWell(
        onTap: () => _showAddWidgetDialog(context, x, y),
        child: const Center(
          child: Icon(Icons.add, color: Colors.white24),
        ),
      ),
    );
  }

  void _showAddWidgetDialog(BuildContext context, int x, int y) {
    showDialog(
      context: context,
      builder: (context) => AddWidgetDialog(x: x, y: y),
    );
  }

  void _showContextMenu(BuildContext context, GridWidget widget) {
    showModalBottomSheet(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.edit),
              title: const Text('Edit widget'),
              onTap: () {
                Navigator.pop(context);
                showDialog(
                  context: context,
                  builder: (context) => AddWidgetDialog(
                    x: widget.x,
                    y: widget.y,
                    initialWidget: widget,
                  ),
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.delete, color: Colors.redAccent),
              title: const Text('Delete widget'),
              onTap: () {
                context.read<AppProvider>().removeGridWidget(widget.id);
                Navigator.pop(context);
              },
            ),
          ],
        ),
      ),
    );
  }
}
