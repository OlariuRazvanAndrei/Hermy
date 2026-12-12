import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../models/chat_message.dart';
import '../services/api_service.dart';
import '../widgets/error_view.dart';
import '../widgets/loading_view.dart';

/// Chat with the mascot. The real AI lives in the backend; here we just send the
/// text through ApiService and show what comes back.
class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key, this.checkinRequests});

  /// Each increase starts the daily check-in right away (hidden "Check-in acum").
  final ValueListenable<int>? checkinRequests;

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final TextEditingController _controller = TextEditingController();
  List<ChatMessage> _messages = [];
  bool _loading = true;
  Object? _loadError;
  bool _sending = false;

  @override
  void initState() {
    super.initState();
    widget.checkinRequests?.addListener(_startCheckin);
    _load();
  }

  @override
  void dispose() {
    widget.checkinRequests?.removeListener(_startCheckin);
    _controller.dispose();
    super.dispose();
  }

  /// The mascot starts the daily check-in. Same path as a typed message.
  void _startCheckin() {
    if (_sending) return;
    _deliver('Check-in acum', restoreOnFail: false);
  }

  Future<void> _load() async {
    if (!_loading || _loadError != null) {
      setState(() {
        _loading = true;
        _loadError = null;
      });
    }
    try {
      final history = await ApiService.instance.getChatHistory();
      if (!mounted) return;
      setState(() => _messages = List.of(history));
    } catch (error) {
      if (!mounted) return;
      // Keep the error inside the Chat tab instead of popping a SnackBar over
      // Acasă on startup (IndexedStack loads all tabs at once).
      setState(() => _loadError = error);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _showError(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _send() async {
    final text = _controller.text.trim();
    if (text.isEmpty || _sending) return;
    _controller.clear();
    await _deliver(text, restoreOnFail: true);
  }

  Future<void> _deliver(String text, {required bool restoreOnFail}) async {
    setState(() => _sending = true);
    var sent = false;
    try {
      await ApiService.instance.sendChatMessage(text);
      sent = true;
      final history = await ApiService.instance.getChatHistory();
      if (!mounted) return;
      setState(() {
        _loadError = null;
        _messages = List.of(history);
      });
    } catch (error) {
      // Give the text back if it never left, unless the user typed something new.
      if (restoreOnFail && mounted && !sent && _controller.text.isEmpty) {
        _controller.text = text;
      }
      _showError(sent
          ? 'Mesajul a plecat, dar nu am putut încărca răspunsul.'
          : 'Mesajul nu a plecat. ${ErrorView.messageFor(error)}');
    } finally {
      // Always unlock the send button, even after a network error.
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Chat')),
      body: Column(
        children: [
          Expanded(
            child: _loading
                ? const LoadingView()
                : _loadError != null
                    ? ErrorView(error: _loadError, onRetry: _load)
                    : ListView.builder(
                        padding: const EdgeInsets.all(12),
                        itemCount: _messages.length,
                        itemBuilder: (context, index) =>
                            _bubble(_messages[index]),
                      ),
          ),
          if (_sending)
            const Padding(
              padding: EdgeInsets.only(bottom: 8),
              child: Text('Mascota scrie...'),
            ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _controller,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => _send(),
                      decoration: const InputDecoration(
                        hintText: 'Scrie-i mascotei...',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    onPressed: _sending ? null : _send,
                    icon: const Icon(Icons.send),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _bubble(ChatMessage message) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Align(
      alignment: message.fromUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        constraints: const BoxConstraints(maxWidth: 280),
        decoration: BoxDecoration(
          color: message.fromUser ? colors.primaryContainer : colors.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (!message.fromUser && message.mascotState != null) ...[
              Text(message.mascotState!.emoji),
              const SizedBox(width: 8),
            ],
            Flexible(child: Text(message.text)),
          ],
        ),
      ),
    );
  }
}
