import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/app_provider.dart';
import '../widgets/dashboard_grid.dart';
import 'settings_screen.dart';

class MainScreen extends StatelessWidget {
  const MainScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return OrientationBuilder(
      builder: (context, orientation) {
        final isLandscape = orientation == Orientation.landscape;
        
        return Scaffold(
          body: SafeArea(
            child: isLandscape 
              ? Row(
                  children: [
                    _buildSideToolbar(context),
                    const Expanded(child: DashboardGrid()),
                  ],
                )
              : Column(
                  children: [
                    _buildTopToolbar(context),
                    const Expanded(child: DashboardGrid()),
                  ],
                ),
          ),
        );
      },
    );
  }

  Widget _buildSideToolbar(BuildContext context) {
    final provider = context.watch<AppProvider>();
    
    return Container(
      width: 64,
      color: Colors.black26,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: IconButton(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const SettingsScreen()),
                );
              }, 
              icon: const Icon(Icons.settings, size: 28),
              tooltip: 'Settings',
            ),
          ),
          const Spacer(),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: IconButton(
              onPressed: () {}, 
              icon: Icon(
                provider.isConnected ? Icons.cloud_done : Icons.cloud_off,
                color: provider.isConnected ? Colors.green : Colors.red,
              ),
              tooltip: 'OBS Status',
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTopToolbar(BuildContext context) {
    final provider = context.watch<AppProvider>();

    return Container(
      height: 64,
      color: Colors.black26,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          IconButton(
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const SettingsScreen()),
              );
            }, 
            icon: const Icon(Icons.settings),
          ),
          const Spacer(),
          Padding(
            padding: const EdgeInsets.only(right: 16.0),
            child: Icon(
              provider.isConnected ? Icons.cloud_done : Icons.cloud_off,
              color: provider.isConnected ? Colors.green : Colors.red,
            ),
          ),
        ],
      ),
    );
  }
}
