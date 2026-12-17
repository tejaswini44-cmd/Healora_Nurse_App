import 'package:flutter/material.dart';
import '../utils/network_utils.dart';
import 'dart:async';

class ConnectionStatusBar extends StatefulWidget {
  final String serverUrl;
  final VoidCallback onRetry;

  const ConnectionStatusBar({
    Key? key,
    required this.serverUrl,
    required this.onRetry,
  }) : super(key: key);

  @override
  State<ConnectionStatusBar> createState() => _ConnectionStatusBarState();
}

class _ConnectionStatusBarState extends State<ConnectionStatusBar> {
  bool _hasInternet = true;
  bool _isServerReachable = true;
  late Timer _checkTimer;

  @override
  void initState() {
    super.initState();
    _checkConnectivity();

    // Check connectivity every 10 seconds
    _checkTimer = Timer.periodic(const Duration(seconds: 10), (timer) {
      _checkConnectivity();
    });
  }

  @override
  void dispose() {
    _checkTimer.cancel();
    super.dispose();
  }

  Future<void> _checkConnectivity() async {
    final hasInternet = await NetworkUtils.hasInternetConnection();
    bool isServerReachable = false;

    if (hasInternet) {
      isServerReachable =
          await NetworkUtils.isServerReachable(widget.serverUrl);
    }

    if (mounted) {
      setState(() {
        _hasInternet = hasInternet;
        _isServerReachable = isServerReachable;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_hasInternet && _isServerReachable) {
      return const SizedBox.shrink(); // No issues, don't show anything
    }

    String message = _hasInternet
        ? 'Cannot connect to server. Please check server status.'
        : 'No internet connection. Please check your network settings.';

    return Container(
      color: Colors.red,
      padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 16),
      child: Row(
        children: [
          Icon(
            _hasInternet ? Icons.cloud_off : Icons.signal_wifi_off,
            color: Colors.white,
            size: 18,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(color: Colors.white, fontSize: 12),
            ),
          ),
          TextButton(
            onPressed: () {
              _checkConnectivity();
              widget.onRetry();
            },
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              minimumSize: const Size(60, 24),
              foregroundColor: Colors.white,
              backgroundColor: Colors.red.shade800,
            ),
            child: const Text('Retry', style: TextStyle(fontSize: 12)),
          ),
        ],
      ),
    );
  }
}
