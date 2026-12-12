import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../config.dart';
import '../models/chat_message.dart';
import '../models/mascot_state.dart';
import '../services/api_service.dart';
import '../theme.dart';
import '../widgets/error_view.dart';
import '../widgets/habitat_scaffold.dart';
import '../widgets/hermes_motion.dart';
import '../widgets/loading_view.dart';
import '../widgets/mascot_view.dart';
import '../widgets/reminder_settings_sheet.dart';
import '../widgets/typing_dots.dart';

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
  final FocusNode _inputFocus = FocusNode();
  List<ChatMessage> _messages = [];
  bool _loading = true;
  Object? _loadError;
  bool _sending = false;

  @override
  void initState() {
    super.initState();
    widget.checkinRequests?.addListener(_startCheckin);
    // The mascot looks at the keyboard while the user types.
    _controller.addListener(_onInputChanged);
    _inputFocus.addListener(_onInputChanged);
    _load();
  }

  bool _typing = false;

  void _onInputChanged() {
    final typing = _inputFocus.hasFocus && _controller.text.isNotEmpty;
    if (typing != _typing) setState(() => _typing = typing);
  }

  @override
  void dispose() {
    widget.checkinRequests?.removeListener(_startCheckin);
    _controller.dispose();
    _inputFocus.dispose();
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

  /// The mascot's mood is the one of its last message: it changes during the
  /// conversation, as the backend decides (`mascot_state` in `/chat`).
  MascotState get _mascotState {
    for (final message in _messages.reversed) {
      if (!message.fromUser && message.mascotState != null) {
        return message.mascotState!;
      }
    }
    return MascotState.neutral;
  }

  MascotExpression get _expression {
    if (_sending) return MascotExpression.thinking;
    if (_typing) return MascotExpression.listening;
    return MascotExpression.normal;
  }

  /// One-tap answers, so the check-in really takes under a minute.
  List<String> get _quickReplies {
    if (_sending || _messages.isEmpty) return const ['Check-in'];
    final last = _messages.last;
    if (!last.fromUser && last.text.trim().endsWith('?')) return const ['Da', 'Nu'];
    return const ['Check-in'];
  }

  @override
  Widget build(BuildContext context) {
    final brightness = Theme.of(context).brightness;
    final tokens = HermesTokens.of(context);
    return Scaffold(
      body: HabitatScaffold(
        state: _mascotState,
        expression: _expression,
        // Each new mascot message makes it talk for a moment.
        speech: _messages.where((message) => !message.fromUser).length,
        skyFraction: 0.3,
        mascotFraction: 0.62,
        overlay: IconButton(
          tooltip: 'Notificarea zilnică și setări',
          color: onSkyFor(_mascotState, brightness: brightness),
          onPressed: () => ReminderSettingsSheet.show(context),
          icon: const PhosphorIcon(
            PhosphorIconsDuotone.slidersHorizontal,
            size: 22,
            duotoneSecondaryOpacity: 0.25,
          ),
        ),
        child: Column(
          children: [
            Expanded(child: _transcript()),
            _quickReplyRow(),
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  HermesSpace.m,
                  0,
                  HermesSpace.s + HermesSpace.xs,
                  HermesSpace.m,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _controller,
                        focusNode: _inputFocus,
                        textInputAction: TextInputAction.send,
                        textCapitalization: TextCapitalization.sentences,
                        onSubmitted: (_) => _send(),
                        decoration: const InputDecoration(
                          hintText: 'Scrie-i lui $kMascotName',
                        ),
                      ),
                    ),
                    const SizedBox(width: HermesSpace.s),
                    HermesPressable(
                      enabled: !_sending,
                      child: IconButton.filled(
                        tooltip: 'Trimite',
                        style: IconButton.styleFrom(
                          backgroundColor: tokens.accentStrong,
                          foregroundColor: tokens.onAccent,
                          minimumSize: const Size.square(48),
                        ),
                        onPressed: _sending ? null : _send,
                        icon: const PhosphorIcon(
                          PhosphorIconsDuotone.paperPlaneTilt,
                          size: 20,
                          duotoneSecondaryOpacity: 0.25,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _transcript() {
    if (_loading) return const LoadingView();
    final loadError = _loadError;
    if (loadError != null) return ErrorView(error: loadError, onRetry: _load);
    if (_messages.isEmpty && !_sending) {
      return SingleChildScrollView(
        padding: const EdgeInsets.all(HermesSpace.l),
        child: Text(
          'Salut! Apasă pe Check-in și facem bilanțul zilei în mai puțin de un minut.',
          style: mascotVoice(),
        ),
      );
    }
    // Reversed: the newest message sits at the bottom, always in view,
    // like in any chat app.
    return ListView.builder(
      reverse: true,
      padding: const EdgeInsets.fromLTRB(20, 14, 16, 14),
      itemCount: _messages.length + (_sending ? 1 : 0),
      itemBuilder: (context, index) {
        if (_sending && index == 0) {
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Align(
              alignment: Alignment.centerLeft,
              child: TypingDots(semanticsLabel: '$kMascotName scrie...'),
            ),
          );
        }
        final fromEnd = _sending ? index - 1 : index;
        return _message(_messages[_messages.length - 1 - fromEnd]);
      },
    );
  }

  /// The mascot speaks in its own typeface, without a bubble; the user's
  /// messages are warm Petrol (day) / Caramel (night) pills on the right.
  Widget _message(ChatMessage message) {
    final tokens = HermesTokens.of(context);
    if (!message.fromUser) {
      return Padding(
        padding: const EdgeInsets.only(top: 10, bottom: 10, right: 40),
        child: Text(
          message.text,
          style: mascotVoice().copyWith(color: tokens.ink),
        ),
      );
    }
    return Align(
      alignment: Alignment.centerRight,
      child: Container(
        margin: const EdgeInsets.only(top: 6, bottom: 6, left: 56),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
        decoration: BoxDecoration(
          color: tokens.action,
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(22),
            topRight: Radius.circular(22),
            bottomLeft: Radius.circular(22),
            bottomRight: Radius.circular(6),
          ),
        ),
        child: Text(
          message.text,
          style: TextStyle(color: tokens.onAction, fontSize: 16, height: 1.35),
        ),
      ),
    );
  }

  Widget _quickReplyRow() {
    final tokens = HermesTokens.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        HermesSpace.m,
        0,
        HermesSpace.m,
        HermesSpace.s,
      ),
      child: Row(
        children: [
          for (final reply in _quickReplies) ...[
            HermesPressable(
              enabled: !_sending,
              child: ActionChip(
                label: Text(reply),
                backgroundColor: tokens.secondarySurface,
                side: BorderSide(color: tokens.outline),
                labelStyle: Theme.of(context).textTheme.labelLarge?.copyWith(
                      color: tokens.ink,
                      fontWeight: FontWeight.w600,
                    ),
                onPressed: _sending
                    ? null
                    : () => _deliver(reply, restoreOnFail: false),
              ),
            ),
            const SizedBox(width: HermesSpace.s),
          ],
        ],
      ),
    );
  }
}
