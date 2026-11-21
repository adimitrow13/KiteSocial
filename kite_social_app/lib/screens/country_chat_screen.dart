import 'dart:async';
import 'package:flutter/material.dart';
import '../models/models.dart';
import '../services/api_service.dart';
import '../state/app_state.dart';
import '../theme/pwrzone_theme.dart';
import '../widgets/pwrzone_widgets.dart';

class CountryChatScreen extends StatefulWidget {
  final String country;

  const CountryChatScreen({super.key, required this.country});

  @override
  State<CountryChatScreen> createState() => _CountryChatScreenState();
}

class _CountryChatScreenState extends State<CountryChatScreen> {
  final _messageController = TextEditingController();
  final _scrollController = ScrollController();
  List<ChatMessage> _messages = [];
  bool _isLoading = true;
  bool _isSending = false;
  String? _error;
  Timer? _pollTimer;

  @override
  void initState() {
    super.initState();
    _loadMessages();
    _pollTimer = Timer.periodic(
      const Duration(seconds: 8),
      (_) => _loadMessages(silent: true),
    );
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _loadMessages({bool silent = false}) async {
    if (!silent) {
      setState(() {
        _isLoading = true;
        _error = null;
      });
    }
    try {
      final msgs = await ApiService().getCountryChat(widget.country);
      if (mounted) {
        setState(() => _messages = msgs);
      }
    } catch (e) {
      if (mounted && !silent) setState(() => _error = e.toString());
    } finally {
      if (mounted && !silent) setState(() => _isLoading = false);
    }
  }

  Future<void> _send() async {
    final text = _messageController.text.trim();
    if (text.isEmpty || _isSending) return;
    setState(() => _isSending = true);
    try {
      final sent = await ApiService().sendCountryMessage(widget.country, text);
      _messageController.clear();
      if (mounted) {
        setState(() => _messages = [..._messages, sent]);
        if (_scrollController.hasClients) {
          _scrollController.animateTo(
            _scrollController.position.maxScrollExtent + 80,
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOut,
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString())),
        );
      }
    } finally {
      if (mounted) setState(() => _isSending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentUserId = AppState().currentUser?.id;

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Общност: ${widget.country}'),
            const Text(
              'Национален кайт чат канал',
              style: TextStyle(fontSize: 11, color: PwrZoneColors.textMuted),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Обнови',
            icon: const Icon(Icons.refresh),
            onPressed: () => _loadMessages(),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _error != null
                ? EmptyStateView(
                    icon: Icons.forum_outlined,
                    title: 'Грешка при зареждане на чата',
                    subtitle: _error,
                    action: ElevatedButton(
                      onPressed: () => _loadMessages(),
                      child: const Text('Опитай отново'),
                    ),
                  )
                : _messages.isEmpty
                ? EmptyStateView(
                    icon: Icons.forum_outlined,
                    title: 'Все още няма съобщения за ${widget.country}',
                    subtitle: 'Започнете разговора за прогнозата и спотовете.',
                  )
                : ListView.builder(
                    controller: _scrollController,
                    padding: const EdgeInsets.all(14),
                    itemCount: _messages.length,
                    itemBuilder: (context, index) {
                      final msg = _messages[index];
                      final isMe =
                          currentUserId != null && msg.senderId == currentUserId;
                      return Align(
                        alignment: isMe
                            ? Alignment.centerRight
                            : Alignment.centerLeft,
                        child: Container(
                          constraints: const BoxConstraints(maxWidth: 300),
                          margin: const EdgeInsets.only(bottom: 10),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: isMe
                                ? PwrZoneColors.oceanBlue.withValues(alpha: 0.3)
                                : PwrZoneColors.surface,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: isMe
                                  ? PwrZoneColors.primaryCyan.withValues(
                                      alpha: 0.45,
                                    )
                                  : PwrZoneColors.border,
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    msg.senderName,
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: isMe
                                          ? PwrZoneColors.primaryCyan
                                          : PwrZoneColors.clubGold,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    PwrDateUtils.timeOnly(msg.createdAtUtc),
                                    style: const TextStyle(
                                      fontSize: 10,
                                      color: PwrZoneColors.textSubtle,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text(
                                msg.content,
                                style: const TextStyle(fontSize: 14),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
          Container(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
            decoration: const BoxDecoration(
              color: PwrZoneColors.surface,
              border: Border(top: BorderSide(color: PwrZoneColors.border)),
            ),
            child: SafeArea(
              top: false,
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _messageController,
                      decoration: InputDecoration(
                        hintText: 'Съобщение до ${widget.country}...',
                      ),
                      onSubmitted: (_) => _send(),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    style: IconButton.styleFrom(
                      backgroundColor: PwrZoneColors.primaryCyan,
                      foregroundColor: PwrZoneColors.scaffoldBg,
                    ),
                    onPressed: _isSending ? null : _send,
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
}
