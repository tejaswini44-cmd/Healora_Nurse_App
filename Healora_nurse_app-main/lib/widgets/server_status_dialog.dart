import 'package:flutter/material.dart';
import 'package:healora/utils/server_config.dart';
import 'package:healora/services/api_service.dart';
import 'package:http/http.dart' as http;

class ServerStatusDialog extends StatefulWidget {
  const ServerStatusDialog({super.key});

  @override
  State<ServerStatusDialog> createState() => _ServerStatusDialogState();
}

class _ServerStatusDialogState extends State<ServerStatusDialog> {
  final _formKey = GlobalKey<FormState>();
  final _serverUrlController = TextEditingController();
  bool _isLoading = false;
  String _statusMessage = '';
  bool _isConnected = false;
  int _currentTimeoutSeconds = 15;
  final List<int> _timeoutOptions = [5, 10, 15, 30, 60];

  // Common server presets for quick selection
  final List<Map<String, String>> _serverPresets = [
    {'name': 'Local Windows/Mac', 'url': 'http://localhost:3000'},
    {'name': 'Local Web', 'url': 'http://localhost:5000'},
    {'name': 'Android Emulator', 'url': 'http://10.0.2.2:3000'},
    {'name': 'Local Network', 'url': 'http://192.168.1.100:3000'},
  ];

  @override
  void initState() {
    super.initState();
    _loadServerUrl();
  }

  Future<void> _loadServerUrl() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final url = await ServerConfig.getBaseUrl();
      _serverUrlController.text = url;

      // Test connection
      _testConnection(url);
    } catch (e) {
      setState(() {
        _statusMessage = 'Error loading server URL: $e';
        _isLoading = false;
      });
    }
  }

  Future<void> _testConnection(String url) async {
    setState(() {
      _isLoading = true;
      _statusMessage =
          'Testing connection (${_currentTimeoutSeconds}s timeout)...';
    });

    try {
      final isReachable = await ServerConfig.isServerReachable(url,
          timeout: Duration(seconds: _currentTimeoutSeconds));

      setState(() {
        _isConnected = isReachable;
        _statusMessage = isReachable
            ? 'Connected successfully!'
            : 'Could not connect to server. Try increasing timeout or check if server is running.';
      });
    } catch (e) {
      setState(() {
        _isConnected = false;
        _statusMessage = 'Error testing connection: $e';
      });
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _saveServerUrl() async {
    if (_formKey.currentState!.validate()) {
      final url = _serverUrlController.text.trim();

      setState(() {
        _isLoading = true;
        _statusMessage = 'Saving server URL...';
      });

      try {
        // Test connection first
        final isReachable = await ServerConfig.isServerReachable(url,
            timeout: Duration(seconds: _currentTimeoutSeconds));

        if (isReachable) {
          // Save using direct HTTP to avoid shared_preferences
          try {
            // Save URL directly to memory
            ApiService.serverUrl = url;
            ApiService.baseUrl = '$url/api';

            // Also try to save to storage service
            await ServerConfig.saveServerUrl(url);

            setState(() {
              _isConnected = true;
              _statusMessage = 'Server URL saved successfully!';
            });

            // Close dialog after a short delay
            Future.delayed(const Duration(seconds: 1), () {
              if (mounted) {
                Navigator.of(context).pop(true);
              }
            });
          } catch (e) {
            debugPrint('Error saving server URL: $e');
            // Still consider it a success if we can set it in memory
            setState(() {
              _isConnected = true;
              _statusMessage =
                  'Server URL set in memory (could not save permanently).';
            });

            // Close dialog after a short delay
            Future.delayed(const Duration(seconds: 1), () {
              if (mounted) {
                Navigator.of(context).pop(true);
              }
            });
          }
        } else {
          setState(() {
            _isConnected = false;
            _statusMessage =
                'Could not connect to server. Please check the URL.';
          });
        }
      } catch (e) {
        setState(() {
          _isConnected = false;
          _statusMessage = 'Error: $e';
        });
      } finally {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _autoDiscoverServer() async {
    setState(() {
      _isLoading = true;
      _statusMessage = 'Auto-discovering server...';
    });

    try {
      final url = await ServerConfig.autoDiscoverServer();

      if (url != null) {
        _serverUrlController.text = url;

        setState(() {
          _isConnected = true;
          _statusMessage = 'Server found at: $url';
        });

        // Update API service
        ApiService.serverUrl = url;
        ApiService.baseUrl = '$url/api';
      } else {
        setState(() {
          _isConnected = false;
          _statusMessage = 'Could not auto-discover server.';
        });
      }
    } catch (e) {
      setState(() {
        _isConnected = false;
        _statusMessage = 'Error auto-discovering server: $e';
      });
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  void _selectServerPreset(String url) {
    _serverUrlController.text = url;
    _testConnection(url);
  }

  @override
  void dispose() {
    _serverUrlController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Server Configuration'),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Server presets for quick selection
              Container(
                padding: const EdgeInsets.symmetric(vertical: 8),
                width: double.infinity,
                child: const Text(
                  'Quick Select:',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _serverPresets.map((preset) {
                  return ActionChip(
                    label: Text(preset['name']!),
                    onPressed: () => _selectServerPreset(preset['url']!),
                  );
                }).toList(),
              ),
              const SizedBox(height: 16),

              // URL input field
              TextFormField(
                controller: _serverUrlController,
                decoration: const InputDecoration(
                  labelText: 'Server URL',
                  hintText: 'http://localhost:3000',
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please enter a server URL';
                  }
                  if (!value.startsWith('http://') &&
                      !value.startsWith('https://')) {
                    return 'URL must start with http:// or https://';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // Timeout selector
              Row(
                children: [
                  const Text('Timeout: '),
                  DropdownButton<int>(
                    value: _currentTimeoutSeconds,
                    items: _timeoutOptions.map((seconds) {
                      return DropdownMenuItem<int>(
                        value: seconds,
                        child: Text('$seconds seconds'),
                      );
                    }).toList(),
                    onChanged: (value) {
                      if (value != null) {
                        setState(() {
                          _currentTimeoutSeconds = value;
                        });
                      }
                    },
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Action buttons
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  ElevatedButton(
                    onPressed: _isLoading
                        ? null
                        : () => _testConnection(_serverUrlController.text),
                    child: const Text('Test Connection'),
                  ),
                  ElevatedButton(
                    onPressed: _isLoading ? null : _autoDiscoverServer,
                    child: const Text('Auto Discover'),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Status message
              if (_isLoading)
                const CircularProgressIndicator()
              else if (_statusMessage.isNotEmpty)
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: _isConnected
                        ? Colors.green.withOpacity(0.1)
                        : Colors.red.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: _isConnected ? Colors.green : Colors.red,
                    ),
                  ),
                  child: Text(
                    _statusMessage,
                    style: TextStyle(
                      color: _isConnected ? Colors.green[800] : Colors.red[800],
                    ),
                  ),
                ),

              // Helper text
              const SizedBox(height: 16),
              const Text(
                'Tip: If you\'re running on Windows, try "localhost:3000" first.',
                style: TextStyle(fontStyle: FontStyle.italic, fontSize: 12),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: _isLoading ? null : _saveServerUrl,
          child: const Text('Save'),
        ),
      ],
    );
  }
}
