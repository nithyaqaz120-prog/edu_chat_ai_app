import 'package:flutter/material.dart';
import 'one_message_model.dart';
import 'one_ai_service.dart';

// Color palette from user specifications
const Color _primaryPurple = Color(0xFFA98FE1); // Light purple
const Color _darkPurple = Color(0xFF553D81); // Dark purple
const Color _lightBg = Color(0xFFF4EDFC); // Very light purple/white
const Color _white = Color(0xFFFFFFFF); // White
const Color _black = Color(0xFF040404); // Near black

class ChatPage extends StatefulWidget {
  const ChatPage({super.key});

  @override
  State<ChatPage> createState() => _ChatPageState();
}

class _ChatPageState extends State<ChatPage> {
  final TextEditingController _controller = TextEditingController();
  final List<Message> _messages = [];
  final List<String> _users = ['Alice', 'Bob', 'Carol', 'Dave'];
  String _selectedUser = 'Alice';
  late AIService1 _aiService;
  final String _apiKey = 'AIzaSyAzmeI4kGSjtusf_sp-MHBSai4y2AwPnAU';
  bool _apiSet = false;
  final ScrollController _scrollController = ScrollController();
  bool _isTyping = false;
  String _typingUser = '';

  @override
  void initState() {
    super.initState();
    // Use the model you selected. We accept either 'models/...' or the short name.
    _aiService = AIService1(_apiKey, model: 'models/gemini-2.0-flash');
    _apiSet = true;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _lightBg,
      appBar: AppBar(
        elevation: 1,
        backgroundColor: _white,
        automaticallyImplyLeading: false, // we’ll handle the back icon manually
        title: Row(
          children: [
            // Back button
            IconButton(
              color: _black,
              icon: const Icon(Icons.arrow_back),
              onPressed: () {}, // placeholder
            ),
            // Course icon
            CircleAvatar(
              backgroundColor: _darkPurple,
              child: const Icon(Icons.menu_book, color: _white),
            ),
            const SizedBox(width: 8),
            // Title and participants
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text(
                    'PHYS 2125 Group Study',
                    style: TextStyle(
                      color: _black,
                      fontWeight: FontWeight.w600,
                      fontSize: 16,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    _users.join(', '),
                    style: const TextStyle(fontSize: 12, color: _black),
                    overflow: TextOverflow.ellipsis,
                    maxLines: 1,
                    softWrap: false,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              controller: _scrollController,
              itemCount: _messages.length + (_isTyping ? 1 : 0),
              itemBuilder: (context, index) {
                if (_isTyping && index == _messages.length) {
                  // typing indicator row
                  return Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 14,
                          backgroundColor: _darkPurple,
                          child: const Icon(
                            Icons.star,
                            color: _white,
                            size: 14,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '$_typingUser is typing...',
                          style: TextStyle(
                            color: _darkPurple,
                            fontStyle: FontStyle.italic,
                          ),
                        ),
                      ],
                    ),
                  );
                }

                final message = _messages[index];
                return Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  child: _buildMessageBubble(message),
                );
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: Row(
              children: [
                // Sender selector
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  decoration: BoxDecoration(
                    color: _white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: _primaryPurple, width: 1),
                  ),
                  child: DropdownButton<String>(
                    value: _selectedUser,
                    underline: const SizedBox.shrink(),
                    items: _users
                        .map(
                          (u) => DropdownMenuItem(
                            value: u,
                            child: Text(
                              u,
                              style: const TextStyle(color: _black),
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: (v) {
                      if (v == null) return;
                      setState(() {
                        _selectedUser = v;
                      });
                    },
                  ),
                ),
                const SizedBox(width: 8),
                // Message input
                Expanded(
                  child: TextField(
                    controller: _controller,
                    decoration: const InputDecoration(
                      hintText: 'Message or @ai',
                      contentPadding: EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 14,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.all(Radius.circular(16)),
                        borderSide: BorderSide.none,
                      ),
                      filled: true,
                      fillColor: _white,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  decoration: BoxDecoration(
                    color: _primaryPurple,
                    shape: BoxShape.circle,
                  ),
                  child: IconButton(
                    color: _white,
                    icon: const Icon(Icons.send),
                    onPressed: _sendMessage,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

 Widget _buildMessageBubble(Message message) {
  final isAI = message.isAI;
  final isMe = !isAI && message.sender == _selectedUser;

  final bgColor = isAI ? _lightBg : (isMe ? _primaryPurple : _white);
  final textColor = isAI ? _black : (isMe ? _white : _black);

  final borderRadius = BorderRadius.only(
    topLeft: const Radius.circular(16),
    topRight: const Radius.circular(16),
    bottomLeft: Radius.circular(isMe ? 16 : 4),
    bottomRight: Radius.circular(isMe ? 4 : 16),
  );

  final avatar = _buildAvatar(message.sender, isAI, isMe);
  final avatarWithLine = Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      avatar,
      const SizedBox(height: 6),
      Container(
        width: 2,
        height: 32,
        color: _primaryPurple.withOpacity(0.25),
      ),
    ],
  );

  final nameColor = isAI ? _darkPurple : (isMe ? _primaryPurple : _black);

  // *** NEW: different max widths for AI vs user ***
  final maxBubbleWidth = MediaQuery.of(context).size.width *
      (isAI ? 0.75 : 0.55); // <-- AI gets more space

  return Row(
    mainAxisAlignment: isMe ? MainAxisAlignment.end : MainAxisAlignment.start,
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      if (!isMe) avatarWithLine,
      const SizedBox(width: 8),

      ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxBubbleWidth),
        child: Column(
          crossAxisAlignment:
              isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start,
          children: [
            Text(
              message.sender,
              style: TextStyle(
                fontSize: 12,
                color: nameColor,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 4),

            // BUBBLE
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 10,
              ),
              decoration: BoxDecoration(
                color: bgColor,
                borderRadius: borderRadius,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Flexible(
                    child: Text(
                      message.text,
                      style: TextStyle(color: textColor),
                    ),
                  ),

                  // AI FLAG ICON
                  if (isAI) ...[
                    const SizedBox(width: 10), // more spacing
                    IconButton(
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                      iconSize: 20,
                      tooltip: message.isFlagged
                          ? 'Unflag message'
                          : 'Flag message',
                      onPressed: () {
                        setState(() => message.isFlagged = !message.isFlagged);
                      },
                      icon: Icon(
                        message.isFlagged
                            ? Icons.flag
                            : Icons.outlined_flag,
                        color: _darkPurple,
                      ),
                    ),
                  ],
                ],
              ),
            ),

            const SizedBox(height: 4),

            // TIME + FLAG STATUS
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  _formatTime(message.time),
                  style: TextStyle(
                    fontSize: 10,
                    color: Colors.grey.shade500,
                  ),
                ),
                const SizedBox(width: 6),
                if (message.isFlagged)
                  Container(
                    margin: const EdgeInsets.only(right: 6),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: _darkPurple,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Text(
                      'Flagged',
                      style: TextStyle(
                        color: _white,
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                if (isMe) _buildStatusIcon(message.status),
              ],
            ),
          ],
        ),
      ),

      const SizedBox(width: 8),
      if (isMe) avatarWithLine,
    ],
  );
}
  // Build avatar widget; AI gets a unique icon and color
  Widget _buildAvatar(String sender, bool isAI, bool isMe) {
    if (isAI) {
      return CircleAvatar(
        radius: 16,
        backgroundColor: _darkPurple,
        child: const Icon(Icons.star, color: _white, size: 18),
      );
    }

    // All users (including current) use the same person icon per request
    final bgColor = isMe ? _primaryPurple : const Color(0xFF9CA3AF);
    return CircleAvatar(
      radius: 16,
      backgroundColor: bgColor,
      child: const Icon(Icons.person, color: _white, size: 18),
    );
  }

  // _getUserSymbol is no longer used (all users use same icon)

  // Removed per-request: all non-current users share the same appearance

  String _formatTime(DateTime t) {
    final h = t.hour.toString().padLeft(2, '0');
    final m = t.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  // Render a small icon representing delivery/read status
  Widget _buildStatusIcon(DeliveryStatus1 status) {
    switch (status) {
      case DeliveryStatus1.sending:
        return Icon(Icons.access_time, size: 14, color: _darkPurple);
      case DeliveryStatus1.delivered:
        return Icon(Icons.check, size: 14, color: _darkPurple);
      case DeliveryStatus1.read:
        return Icon(Icons.done_all, size: 14, color: _darkPurple);
    }
  }

  /// Remove markdown formatting from text
  String _stripMarkdown(String text) {
    // Remove bold (**text** -> text)
    text = text.replaceAllMapped(
      RegExp(r'\*\*(.+?)\*\*'),
      (match) => match.group(1) ?? '',
    );
    // Remove italic (*text* -> text)
    text = text.replaceAllMapped(
      RegExp(r'\*(.+?)\*'),
      (match) => match.group(1) ?? '',
    );
    text = text.replaceAllMapped(
      RegExp(r'_(.+?)_'),
      (match) => match.group(1) ?? '',
    );
    // Remove code backticks (`code` -> code)
    text = text.replaceAllMapped(
      RegExp(r'`(.+?)`'),
      (match) => match.group(1) ?? '',
    );
    return text;
  }

  // _stripAtMentions removed: AI should not be given or modified to include user mentions.

  Future<void> _sendMessage() async {
    final text = _controller.text.trim();
    if (text.isEmpty) return;

    // Add message and simulate delivery/read progression locally
    setState(() {
      final msg = Message(sender: _selectedUser, text: text);
      _messages.add(msg);
      // auto-scroll after UI updates
      WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToBottom());

      // Simulate delivered after short delay, then read
      Future.delayed(const Duration(milliseconds: 500), () {
        if (!mounted) return;
        setState(() {
          msg.status = DeliveryStatus1.delivered;
        });
      });
      Future.delayed(const Duration(milliseconds: 1200), () {
        if (!mounted) return;
        setState(() {
          msg.status = DeliveryStatus1.read;
        });
      });
    });

    _controller.clear();

    // Detect @ai or @AI call
    if (text.startsWith('@ai') || text.startsWith('@AI')) {
      if (!_apiSet || _apiKey.isEmpty) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('API key not set. Please set your Gemini API key.'),
          ),
        );
        return;
      }

      // Show loading/typing indicator for AI
      if (!mounted) return;
      setState(() {
        _isTyping = true;
        _typingUser = 'Gemini';
        // Optionally add a small placeholder message (we'll rely on typing row)
      });

      // Get AI response
      try {
        // Build conversation history for the AI (excluding the current message and thinking message)
        final conversationHistory = _buildConversationHistory();

        final aiResponse = await _aiService.getAIResponse(
          text,
          conversationHistory: conversationHistory,
        );
        if (!mounted) return;
        setState(() {
          _isTyping = false;
          final aiMsg = Message(
            sender: 'Gemini',
            text: _stripMarkdown(aiResponse),
            isAI: true,
            status: DeliveryStatus1.delivered,
          );
          _messages.add(aiMsg);
          WidgetsBinding.instance.addPostFrameCallback(
            (_) => _scrollToBottom(),
          );
        });
      } catch (e) {
        if (!mounted) return;
        setState(() {
          _isTyping = false;
          _messages.add(
            Message(
              sender: 'AI',
              text: 'Error: $e',
              isAI: true,
              status: DeliveryStatus1.delivered,
            ),
          );
        });
      }
    }
  }

  void _scrollToBottom() {
    if (!_scrollController.hasClients) return;
    final position = _scrollController.position.maxScrollExtent;
    _scrollController.animateTo(
      position,
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOut,
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  /// Builds conversation history in the format expected by the Gemini API
  List<Map<String, dynamic>> _buildConversationHistory() {
    final history = <Map<String, dynamic>>[];

    for (final message in _messages) {
      if (message.isAI) {
        // AI messages have role 'model'
        history.add({
          'role': 'model',
          'parts': [
            {'text': message.text},
          ],
        });
      } else {
        // User messages have role 'user' (plain text only)
        history.add({
          'role': 'user',
          'parts': [
            {'text': message.text},
          ],
        });
      }
    }

    return history;
  }
}
