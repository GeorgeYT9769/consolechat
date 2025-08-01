import 'dart:async';
import 'dart:io';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:flutter_colorpicker/flutter_colorpicker.dart';

class ChatMessage {
  final String text;
  final bool isSentByMe;
  ChatMessage(this.text, this.isSentByMe);
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Hive.initFlutter();

  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  ThemeMode _themeMode = ThemeMode.light;
  Color _seedColor = Colors.deepPurple;
  String _customIp = ''; // Default IP
  int _customPort = 0; // Default port

  @override
  void initState() {
    super.initState();
    _loadAllSettings();
  }

  void _loadAllSettings() async {
    var box = await Hive.openBox('settings');

    final savedMode = box.get('themeMode', defaultValue: 'light');

    final savedColorValue = box.get('seedColor', defaultValue: Colors.deepPurple.value);

    final savedIp = box.get('customIp', defaultValue: '192.168.100.72');
    final savedPort = box.get('customPort', defaultValue: 3000);

    setState(() {
      _themeMode = savedMode == 'dark' ? ThemeMode.dark : ThemeMode.light;
      _seedColor = Color(savedColorValue);
      _customIp = savedIp;
      _customPort = savedPort;
    });
  }

  void _toggleTheme() async {
    var box = await Hive.openBox('settings');

    final newThemeMode = _themeMode == ThemeMode.light ? ThemeMode.dark : ThemeMode.light;

    await box.put('themeMode', newThemeMode == ThemeMode.dark ? 'dark' : 'light');

    setState(() {
      _themeMode = newThemeMode;
    });
  }

  void _changeSeedColor(Color newColor) async {
    var box = await Hive.openBox('settings');
    await box.put('seedColor', newColor.value);
    setState(() {
      _seedColor = newColor;
    });
  }

  void _changeConnectionSettings(String ip, int port) async {
    var box = await Hive.openBox('settings');
    await box.put('customIp', ip);
    await box.put('customPort', port);
    setState(() {
      _customIp = ip;
      _customPort = port;
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'ConsoleChat',
      themeMode: _themeMode,
      theme: ThemeData(
        brightness: Brightness.light,
        colorScheme: ColorScheme.fromSeed(
          seedColor: _seedColor,
          brightness: Brightness.light,
        ),
        useMaterial3: true,
      ),
      darkTheme: ThemeData(
        brightness: Brightness.dark,
        colorScheme: ColorScheme.fromSeed(
          seedColor: _seedColor,
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
      ),
      home: ChatClient(
        toggleTheme: _toggleTheme,
        isDarkMode: _themeMode == ThemeMode.dark,
        onColorChanged: _changeSeedColor,
        currentSeedColor: _seedColor,
        onConnectionSettingsChanged: _changeConnectionSettings,
        currentIp: _customIp,
        currentPort: _customPort,
      ),
    );
  }
}

class ChatClient extends StatefulWidget {
  final VoidCallback toggleTheme;
  final bool isDarkMode;
  final Function(Color) onColorChanged;
  final Color currentSeedColor;
  final Function(String, int) onConnectionSettingsChanged;
  final String currentIp;
  final int currentPort;

  const ChatClient({
    super.key,
    required this.toggleTheme,
    required this.isDarkMode,
    required this.onColorChanged,
    required this.currentSeedColor,
    required this.onConnectionSettingsChanged,
    required this.currentIp,
    required this.currentPort,
  });

  @override
  State<ChatClient> createState() => _ChatClientState();
}

class _ChatClientState extends State<ChatClient> {
  final List<ChatMessage> _messages = [];
  final TextEditingController _textController = TextEditingController();
  Socket? _socket;
  StreamSubscription? _socketSubscription;

  @override
  void initState() {
    super.initState();
    _connectToServer();
  }

  Future<void> _connectToServer() async {
    if (_socket != null) {
      return;
    }

    _logMessage(ChatMessage('Attempting to connect to ${widget.currentIp}:${widget.currentPort}...', false));

    try {
      _socket = await Socket.connect(widget.currentIp, widget.currentPort);
      _logMessage(ChatMessage('Connected to server!', false));

      _socketSubscription = _socket!.listen(
            (data) {
          final message = utf8.decode(data);
          _logMessage(ChatMessage(message, false));
        },
        onError: (error) {
          _showSnackBar('Connection Error: $error');
          _logMessage(ChatMessage('Error: $error', false));
          _disconnect();
        },
        onDone: () {
          _showSnackBar('Connection closed by server.');
          _logMessage(ChatMessage('Connection closed by server.', false));
          _disconnect();
        },
      );
    } catch (e) {
      _showSnackBar('Connection failed: $e');
      _logMessage(ChatMessage('Connection failed: $e', false));
      _disconnect();
    }
  }

  void _sendMessage() {
    final message = _textController.text;
    if (message.isEmpty) {
      return;
    }

    _logMessage(ChatMessage(message, true));

    if (_socket != null) {
      try {
        _socket!.write(message);
      } catch (e) {
        _showSnackBar('Failed to send message: $e');
        _logMessage(ChatMessage('Failed to send message: $e', false));
        _disconnect();
      }
    } else {
      _showSnackBar('Error: Not connected to the server. Please check settings and refresh.');
      _logMessage(ChatMessage('Error: Not connected to the server. Please check settings and refresh.', false));
    }

    _textController.clear();
  }

  void _showSnackBar(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Theme.of(context).colorScheme.error,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _logMessage(ChatMessage message) {
    if (!mounted) return;
    setState(() {
      _messages.add(message);
    });
  }

  void _disconnect() {
    _socketSubscription?.cancel();
    _socket?.destroy();
    _socket = null;
    _socketSubscription = null;
  }

  Future<void> _handleRefresh() async {
    _messages.clear();
    _disconnect();
    await _connectToServer();
  }

  void _showColorPicker(BuildContext context) {
    Color tempColor = widget.currentSeedColor;

    showDialog(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          title: const Text('Pick a Color'),
          content: SingleChildScrollView(
            child: ColorPicker(
              pickerColor: tempColor,
              onColorChanged: (color) {
                tempColor = color;
              },
              paletteType: PaletteType.hueWheel,
              enableAlpha: false,
              pickerAreaBorderRadius: BorderRadius.circular(20.0),
            ),
          ),
          actions: <Widget>[
            TextButton(
              child: const Text('Cancel'),
              onPressed: () {
                Navigator.of(dialogContext).pop();
              },
            ),
            TextButton(
              child: const Text('OK'),
              onPressed: () {
                widget.onColorChanged(tempColor);
                Navigator.of(dialogContext).pop();
              },
            ),
          ],
        );
      },
    );
  }

  void _showConnectionSettingsDialog(BuildContext context) {
    final ipController = TextEditingController(text: widget.currentIp);
    final portController = TextEditingController(text: widget.currentPort.toString());

    showDialog(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          title: const Text('Connection Settings'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: ipController,
                decoration: const InputDecoration(labelText: 'IP Address'),
                keyboardType: TextInputType.url,
              ),
              TextField(
                controller: portController,
                decoration: const InputDecoration(labelText: 'Port'),
                keyboardType: TextInputType.number,
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () {
                final newIp = ipController.text;
                final newPort = int.tryParse(portController.text);

                if (newIp.isNotEmpty && newPort != null) {
                  widget.onConnectionSettingsChanged(newIp, newPort);
                  Navigator.of(dialogContext).pop();
                } else {
                  _showSnackBar('Invalid IP or Port entered.');
                  Navigator.of(dialogContext).pop();
                }
              },
              child: const Text('Set'),
            ),
          ],
        );
      },
    );
  }

  @override
  void dispose() {
    _disconnect();
    _textController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Chat Client'),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings),
            onPressed: () => _showConnectionSettingsDialog(context),
            tooltip: 'Connection settings',
          ),
          IconButton(
            icon: const Icon(Icons.color_lens),
            onPressed: () => _showColorPicker(context),
            tooltip: 'Change theme color',
          ),
          IconButton(
            icon: Icon(
              widget.isDarkMode ? Icons.wb_sunny : Icons.nightlight_round,
            ),
            onPressed: widget.toggleTheme,
            tooltip: 'Toggle theme',
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(8.0),
        child: Column(
          children: [
            Expanded(
              child: RefreshIndicator(
                onRefresh: _handleRefresh,
                child: ListView.builder(
                  itemCount: _messages.length,
                  itemBuilder: (context, index) {
                    final message = _messages[index];
                    return Card(
                      margin: const EdgeInsets.symmetric(vertical: 4.0),
                      shape: message.isSentByMe
                          ? RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                        side: BorderSide(
                          color: Theme.of(context).colorScheme.primary,
                          width: 2,
                        ),
                      )
                          : null, 
                      child: Padding(
                        padding: const EdgeInsets.all(12.0),
                        child: Text(message.text),
                      ),
                    );
                  },
                ),
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _textController,
                    decoration: InputDecoration(
                      hintText: 'Enter your message...',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onSubmitted: (_) => _sendMessage(),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton(
                  icon: const Icon(Icons.send),
                  onPressed: _sendMessage,
                  style: IconButton.styleFrom(
                    backgroundColor: Theme.of(context).colorScheme.primary,
                    foregroundColor: Theme.of(context).colorScheme.onPrimary,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
