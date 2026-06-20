

// import 'package:flutter/material.dart';
// import 'package:http/http.dart' as http;
// import 'package:shared_preferences/shared_preferences.dart';
// import 'dart:convert';
// import 'dart:math';
// import '../config.dart';

// class ChatbotTab extends StatefulWidget {
//   final VoidCallback onBackToHome;
//   const ChatbotTab({super.key, required this.onBackToHome});

//   @override
//   State<ChatbotTab> createState() => _ChatbotTabState();
// }

// class _ChatbotTabState extends State<ChatbotTab> with TickerProviderStateMixin {
//   final TextEditingController _controller = TextEditingController();
//   final ScrollController _scrollCtrl = ScrollController();

//   // ── Uses AppConfig — no more hardcoded IP ─────────────────────────────────
//   String get _chatUrl => '${AppConfig.baseUrl}/ai/chat';

//   final List<Map<String, String>> _history = [];
//   List<Map<String, dynamic>> _messages = [];
//   String _firstName = 'User';
//   bool _isTyping = false;

//   late final List<AnimationController> _dotControllers;
//   late final List<Animation<double>> _dotAnims;

//   @override
//   void initState() {
//     super.initState();
//     _initDots();
//     _setup();
//   }

//   @override
//   void dispose() {
//     for (final c in _dotControllers) c.dispose();
//     _controller.dispose();
//     _scrollCtrl.dispose();
//     super.dispose();
//   }

//   void _initDots() {
//     _dotControllers = List.generate(
//         3,
//         (i) => AnimationController(
//               vsync: this,
//               duration: const Duration(milliseconds: 600),
//             ));
//     _dotAnims = List.generate(
//         3,
//         (i) => Tween<double>(begin: 0.0, end: 1.0).animate(CurvedAnimation(
//             parent: _dotControllers[i], curve: Curves.easeInOut)));
//     for (int i = 0; i < 3; i++) {
//       Future.delayed(Duration(milliseconds: i * 200), () {
//         if (mounted) _dotControllers[i].repeat(reverse: true);
//       });
//     }
//   }

//   Future<void> _setup() async {
//     final prefs = await SharedPreferences.getInstance();
//     final name = (prefs.getString('userName') ?? 'User').split(' ').first;
//     if (!mounted) return;
//     setState(() {
//       _firstName = name;
//       _messages = [
//         {'text': _greeting(name), 'isMe': false}
//       ];
//     });
//   }

//   String _greeting(String name) {
//     final list = [
//       'Hello $name! Nutrigen AI is ready. How can I help you today?',
//       'Welcome back, $name! Ready to talk nutrition?',
//       'Hi $name! Ask me anything about healthy eating or your diet.',
//       'Good to see you, $name! Need a calorie estimate or meal idea?',
//       "Hey $name! I'm here to help you stay on track. What's up?",
//     ];
//     return list[Random().nextInt(list.length)];
//   }

//   Future<void> _sendMessage() async {
//     final text = _controller.text.trim();
//     if (text.isEmpty || _isTyping) return;

//     setState(() {
//       _messages.add({'text': text, 'isMe': true});
//       _isTyping = true;
//     });
//     _controller.clear();
//     _scrollToBottom();

//     try {
//       final res = await http
//           .post(
//             Uri.parse(_chatUrl),
//             headers: {'Content-Type': 'application/json'},
//             body: jsonEncode({
//               'message': text,
//               'userName': _firstName,
//               'history': _history,
//             }),
//           )
//           .timeout(const Duration(seconds: 30));

//       if (!mounted) return;

//       if (res.statusCode == 200) {
//         final data = jsonDecode(res.body) as Map<String, dynamic>;
//         final reply = (data['reply'] as String? ?? '').trim();

//         _history.add({'role': 'user', 'text': text});
//         _history.add({'role': 'model', 'text': reply});
//         if (_history.length > 40) _history.removeRange(0, 2);

//         _addBot(reply.isNotEmpty ? reply : 'No response. Please try again.');
//       } else {
//         final data = jsonDecode(res.body) as Map<String, dynamic>;
//         _addBot('Error: ${data['error'] ?? 'Server error ${res.statusCode}'}');
//       }
//     } on Exception catch (e) {
//       if (!mounted) return;
//       final err = e.toString().toLowerCase();
//       if (err.contains('timeout')) {
//         _addBot('Request timed out. Please try again.');
//       } else if (err.contains('connection') || err.contains('socket')) {
//         _addBot(
//           'Cannot reach the backend.\n'
//           'Make sure your Node.js server is running on port 8080.',
//         );
//       } else {
//         _addBot('Error: ${e.toString().split('\n').first}');
//       }
//     } finally {
//       if (mounted) setState(() => _isTyping = false);
//     }

//     _scrollToBottom();
//   }

//   void _addBot(String text) {
//     if (!mounted) return;
//     setState(() => _messages.add({'text': text, 'isMe': false}));
//     _scrollToBottom();
//   }

//   void _scrollToBottom() {
//     WidgetsBinding.instance.addPostFrameCallback((_) {
//       if (_scrollCtrl.hasClients) {
//         _scrollCtrl.animateTo(
//           _scrollCtrl.position.maxScrollExtent,
//           duration: const Duration(milliseconds: 300),
//           curve: Curves.easeOut,
//         );
//       }
//     });
//   }

//   void _resetChat() {
//     _history.clear();
//     setState(() {
//       _messages
//         ..clear()
//         ..add({'text': _greeting(_firstName), 'isMe': false});
//     });
//   }

//   @override
//   Widget build(BuildContext context) {
//     final isDark = Theme.of(context).brightness == Brightness.dark;

//     return Scaffold(
//       backgroundColor: Theme.of(context).scaffoldBackgroundColor,
//       appBar: AppBar(
//         backgroundColor: Theme.of(context).scaffoldBackgroundColor,
//         elevation: 0,
//         automaticallyImplyLeading: false,
//         leading: IconButton(
//           icon: Icon(Icons.arrow_back_ios_new,
//               color: isDark ? Colors.white : Colors.black, size: 20),
//           onPressed: widget.onBackToHome,
//         ),
//         title: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
//           Text('Nutrigen AI',
//               style: TextStyle(
//                   color: isDark ? Colors.white : Colors.black,
//                   fontWeight: FontWeight.bold,
//                   fontSize: 22)),
//           const Row(children: [
//             CircleAvatar(radius: 4, backgroundColor: Colors.greenAccent),
//             SizedBox(width: 6),
//             Text('Online & Ready',
//                 style: TextStyle(color: Colors.grey, fontSize: 12)),
//           ]),
//         ]),
//         actions: [
//           Container(
//             margin: const EdgeInsets.only(right: 15),
//             decoration: BoxDecoration(
//               color: isDark
//                   ? Colors.white.withValues(alpha: 0.08)
//                   : Colors.black.withValues(alpha: 0.05),
//               shape: BoxShape.circle,
//             ),
//             child: IconButton(
//               icon: Icon(Icons.refresh_rounded,
//                   color: isDark ? Colors.white : Colors.black, size: 20),
//               onPressed: _resetChat,
//             ),
//           ),
//         ],
//       ),
//       body: Column(children: [
//         Expanded(
//           child: ListView.builder(
//             controller: _scrollCtrl,
//             padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
//             itemCount: _messages.length + (_isTyping ? 1 : 0),
//             itemBuilder: (_, i) {
//               if (i == _messages.length) return _typingIndicator(isDark);
//               return _bubble(
//                 _messages[i]['text'] as String,
//                 _messages[i]['isMe'] as bool,
//                 isDark,
//               );
//             },
//           ),
//         ),
//         _inputBar(isDark),
//       ]),
//     );
//   }

//   Widget _typingIndicator(bool isDark) => Align(
//         alignment: Alignment.centerLeft,
//         child: Container(
//           margin: const EdgeInsets.only(bottom: 15),
//           padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
//           decoration: BoxDecoration(
//             color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
//             borderRadius: const BorderRadius.only(
//               topLeft: Radius.circular(20),
//               topRight: Radius.circular(20),
//               bottomLeft: Radius.circular(4),
//               bottomRight: Radius.circular(20),
//             ),
//             boxShadow: [
//               BoxShadow(
//                 color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.03),
//                 blurRadius: 10,
//                 offset: const Offset(0, 5),
//               )
//             ],
//           ),
//           child: Row(
//             mainAxisSize: MainAxisSize.min,
//             children: List.generate(
//                 3,
//                 (i) => AnimatedBuilder(
//                       animation: _dotAnims[i],
//                       builder: (_, __) => Container(
//                         margin: const EdgeInsets.symmetric(horizontal: 3),
//                         width: 7,
//                         height: 7,
//                         decoration: BoxDecoration(
//                           color: (isDark ? Colors.white : Colors.grey)
//                               .withValues(
//                                   alpha: 0.3 + _dotAnims[i].value * 0.7),
//                           shape: BoxShape.circle,
//                         ),
//                       ),
//                     )),
//           ),
//         ),
//       );

//   Widget _bubble(String text, bool isMe, bool isDark) => Align(
//         alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
//         child: Container(
//           margin: const EdgeInsets.only(bottom: 15),
//           padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
//           constraints: BoxConstraints(
//               maxWidth: MediaQuery.of(context).size.width * 0.80),
//           decoration: BoxDecoration(
//             gradient: isMe
//                 ? const LinearGradient(
//                     colors: [Color(0xFF4F772D), Color(0xFF31511E)])
//                 : null,
//             color: isMe
//                 ? null
//                 : (isDark ? const Color(0xFF1E1E1E) : Colors.white),
//             borderRadius: BorderRadius.only(
//               topLeft: const Radius.circular(20),
//               topRight: const Radius.circular(20),
//               bottomLeft: Radius.circular(isMe ? 20 : 4),
//               bottomRight: Radius.circular(isMe ? 4 : 20),
//             ),
//             boxShadow: [
//               BoxShadow(
//                 color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.03),
//                 blurRadius: 10,
//                 offset: const Offset(0, 5),
//               )
//             ],
//           ),
//           child: Text(text,
//               style: TextStyle(
//                   color: isMe
//                       ? Colors.white
//                       : (isDark ? Colors.white70 : Colors.black87),
//                   fontSize: 15,
//                   height: 1.4)),
//         ),
//       );

//   Widget _inputBar(bool isDark) => Container(
//         padding: const EdgeInsets.fromLTRB(20, 10, 20, 30),
//         decoration: BoxDecoration(
//           color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
//           borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
//           boxShadow: [
//             BoxShadow(
//               color: Colors.black.withValues(alpha: isDark ? 0.3 : 0.05),
//               blurRadius: 20,
//               offset: const Offset(0, -5),
//             )
//           ],
//         ),
//         child: Row(children: [
//           Expanded(
//             child: Container(
//               padding: const EdgeInsets.symmetric(horizontal: 16),
//               decoration: BoxDecoration(
//                 color: isDark
//                     ? Colors.white.withValues(alpha: 0.05)
//                     : const Color(0xFFF3F4F9),
//                 borderRadius: BorderRadius.circular(25),
//               ),
//               child: TextField(
//                 controller: _controller,
//                 onSubmitted: (_) => _sendMessage(),
//                 style: TextStyle(color: isDark ? Colors.white : Colors.black),
//                 decoration: InputDecoration(
//                   hintText: 'Ask about calories or recipes…',
//                   hintStyle: TextStyle(
//                       color: isDark ? Colors.white30 : Colors.grey,
//                       fontSize: 14),
//                   border: InputBorder.none,
//                 ),
//               ),
//             ),
//           ),
//           const SizedBox(width: 12),
//           GestureDetector(
//             onTap: _sendMessage,
//             child: Container(
//               padding: const EdgeInsets.all(12),
//               decoration: const BoxDecoration(
//                 gradient: LinearGradient(
//                   colors: [Color(0xFF90A955), Color(0xFF4F772D)],
//                 ),
//                 shape: BoxShape.circle,
//               ),
//               child: const Icon(Icons.send_rounded,
//                   color: Colors.white, size: 22),
//             ),
//           ),
//         ]),
//       );
// }













import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import 'dart:math';
import 'dart:ui';
import '../config.dart';

class ChatbotTab extends StatefulWidget {
  final VoidCallback onBackToHome;
  const ChatbotTab({super.key, required this.onBackToHome});

  @override
  State<ChatbotTab> createState() => _ChatbotTabState();
}

class _ChatbotTabState extends State<ChatbotTab> with TickerProviderStateMixin {
  final TextEditingController _controller = TextEditingController();
  final ScrollController _scrollCtrl = ScrollController();

  // ── Uses AppConfig — no more hardcoded IP ─────────────────────────────────
  String get _chatUrl => '${AppConfig.baseUrl}/ai/chat';

  final List<Map<String, String>> _history = [];
  List<Map<String, dynamic>> _messages = [];
  String _firstName = 'User';
  bool _isTyping = false;

  late final List<AnimationController> _dotControllers;
  late final List<Animation<double>> _dotAnims;

  @override
  void initState() {
    super.initState();
    _initDots();
    _setup();
  }

  @override
  void dispose() {
    for (final c in _dotControllers) {
      c.dispose();
    }
    _controller.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  void _initDots() {
    _dotControllers = List.generate(
        3,
        (i) => AnimationController(
              vsync: this,
              duration: const Duration(milliseconds: 600),
            ));
    _dotAnims = List.generate(
        3,
        (i) => Tween<double>(begin: 0.0, end: 1.0).animate(CurvedAnimation(
            parent: _dotControllers[i], curve: Curves.easeInOut)));
    for (int i = 0; i < 3; i++) {
      Future.delayed(Duration(milliseconds: i * 200), () {
        if (mounted) {
          _dotControllers[i].repeat(reverse: true);
        }
      });
    }
  }

  Future<void> _setup() async {
    final prefs = await SharedPreferences.getInstance();
    final name = (prefs.getString('userName') ?? 'User').split(' ').first;
    if (!mounted) return;
    setState(() {
      _firstName = name;
      _messages = [
        {'text': _greeting(name), 'isMe': false}
      ];
    });
  }

  String _greeting(String name) {
    final list = [
      'Hello $name! Nutrigen AI is ready. How can I help you today?',
      'Welcome back, $name! Ready to talk nutrition?',
      'Hi $name! Ask me anything about healthy eating or your diet.',
      'Good to see you, $name! Need a calorie estimate or meal idea?',
      "Hey $name! I'm here to help you stay on track. What's up?",
    ];
    return list[Random().nextInt(list.length)];
  }

  Future<void> _sendMessage() async {
    final text = _controller.text.trim();
    if (text.isEmpty || _isTyping) return;

    setState(() {
      _messages.add({'text': text, 'isMe': true});
      _isTyping = true;
    });
    _controller.clear();
    _scrollToBottom();

    try {
      final res = await http
          .post(
            Uri.parse(_chatUrl),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'message': text,
              'userName': _firstName,
              'history': _history,
            }),
          )
          .timeout(const Duration(seconds: 30));

      if (!mounted) return;

      if (res.statusCode == 200) {
        final data = jsonDecode(res.body) as Map<String, dynamic>;
        final reply = (data['reply'] as String? ?? '').trim();

        _history.add({'role': 'user', 'text': text});
        _history.add({'role': 'model', 'text': reply});
        if (_history.length > 40) {
          _history.removeRange(0, 2);
        }

        _addBot(reply.isNotEmpty ? reply : 'No response. Please try again.');
      } else {
        final data = jsonDecode(res.body) as Map<String, dynamic>;
        _addBot('Error: ${data['error'] ?? 'Server error ${res.statusCode}'}');
      }
    } on Exception catch (e) {
      if (!mounted) return;
      final err = e.toString().toLowerCase();
      if (err.contains('timeout')) {
        _addBot('Request timed out. Please try again.');
      } else if (err.contains('connection') || err.contains('socket')) {
        _addBot(
          'Cannot reach the backend.\n'
          'Make sure your Node.js server is running on port 8080.',
        );
      } else {
        _addBot('Error: ${e.toString().split('\n').first}');
      }
    } finally {
      if (mounted) {
        setState(() => _isTyping = false);
      }
    }

    _scrollToBottom();
  }

  void _addBot(String text) {
    if (!mounted) return;
    setState(() => _messages.add({'text': text, 'isMe': false}));
    _scrollToBottom();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollCtrl.hasClients) {
        _scrollCtrl.animateTo(
          _scrollCtrl.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _resetChat() {
    _history.clear();
    setState(() {
      _messages
        ..clear()
        ..add({'text': _greeting(_firstName), 'isMe': false});
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        elevation: 0,
        automaticallyImplyLeading: false,
        leading: Container(
          margin: const EdgeInsets.only(left: 12, top: 8, bottom: 8),
          decoration: BoxDecoration(
            color: isDark ? Colors.white.withValues(alpha: 0.05) : Colors.black.withValues(alpha: 0.03),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: isDark ? Colors.white10 : Colors.black.withValues(alpha: 0.04)),
          ),
          child: IconButton(
            icon: Icon(Icons.arrow_back_ios_new_rounded,
                color: isDark ? Colors.white70 : Colors.black87, size: 16),
            onPressed: widget.onBackToHome,
          ),
        ),
        title: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Nutrigen AI',
              style: TextStyle(
                  color: isDark ? Colors.white : const Color(0xFF1E2229),
                  fontWeight: FontWeight.w900,
                  fontSize: 22,
                  letterSpacing: -0.5)),
          Row(children: [
            const CircleAvatar(radius: 3.5, backgroundColor: Color(0xFF4F772D)),
            const SizedBox(width: 6),
            Text('Online & Ready',
                style: TextStyle(
                    color: isDark ? Colors.white38 : Colors.black45, 
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.2)),
          ]),
        ]),
        actions: [
          Container(
            margin: const EdgeInsets.only(right: 20, top: 6, bottom: 6),
            decoration: BoxDecoration(
              color: isDark
                  ? Colors.white.withValues(alpha: 0.06)
                  : Colors.black.withValues(alpha: 0.04),
              shape: BoxShape.circle,
              border: Border.all(color: isDark ? Colors.white10 : Colors.black.withValues(alpha: 0.02)),
            ),
            child: IconButton(
              icon: Icon(Icons.refresh_rounded,
                  color: isDark ? Colors.white : Colors.black, size: 18),
              onPressed: _resetChat,
            ),
          ),
        ],
      ),
      body: Stack(
        children: [
          // Cyber Ambient Radial Illumination Drops
          Positioned(
            top: 40,
            left: -80,
            child: _blurOrb(
              const Color(0xFF4F772D).withValues(alpha: isDark ? 0.12 : 0.15),
              280,
            ),
          ),
          Positioned(
            bottom: 120,
            right: -90,
            child: _blurOrb(
              const Color(0xFF90A955).withValues(alpha: isDark ? 0.08 : 0.12),
              260,
            ),
          ),
          Column(children: [
            Expanded(
              child: ListView.builder(
                controller: _scrollCtrl,
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                itemCount: _messages.length + (_isTyping ? 1 : 0),
                itemBuilder: (_, i) {
                  if (i == _messages.length) {
                    return _typingIndicator(isDark);
                  }
                  return _bubble(
                    _messages[i]['text'] as String,
                    _messages[i]['isMe'] as bool,
                    isDark,
                  );
                },
              ),
            ),
            _inputBar(isDark),
          ]),
        ],
      ),
    );
  }

  Widget _typingIndicator(bool isDark) => Align(
        alignment: Alignment.centerLeft,
        child: Container(
          margin: const EdgeInsets.only(bottom: 20, left: 42),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(24),
              topRight: Radius.circular(24),
              bottomLeft: Radius.circular(6),
              bottomRight: Radius.circular(24),
            ),
            border: Border.all(color: isDark ? Colors.white.withValues(alpha: 0.04) : Colors.black.withValues(alpha: 0.04)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? 0.25 : 0.04),
                blurRadius: 14,
                offset: const Offset(0, 6),
              )
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: List.generate(
                3,
                (i) => AnimatedBuilder(
                      animation: _dotAnims[i],
                      builder: (_, __) => Container(
                        margin: const EdgeInsets.symmetric(horizontal: 3.5),
                        width: 7.5,
                        height: 7.5,
                        decoration: BoxDecoration(
                          color: (isDark ? const Color(0xFF90A955) : const Color(0xFF4F772D))
                              .withValues(alpha: 0.25 + _dotAnims[i].value * 0.75),
                          shape: BoxShape.circle,
                        ),
                      ),
                    )),
          ),
        ),
      );

  Widget _bubble(String text, bool isMe, bool isDark) => Container(
        margin: const EdgeInsets.only(bottom: 20),
        width: double.infinity,
        child: Row(
          mainAxisAlignment: isMe ? MainAxisAlignment.end : MainAxisAlignment.start,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            if (!isMe) ...[
              Container(
                margin: const EdgeInsets.only(right: 10),
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: const Color(0xFF4F772D).withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.auto_awesome_rounded, size: 14, color: Color(0xFF4F772D)),
              ),
            ],
            Flexible(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                constraints: BoxConstraints(
                    maxWidth: MediaQuery.of(context).size.width * 0.72),
                decoration: BoxDecoration(
                  gradient: isMe
                      ? const LinearGradient(
                          colors: [Color(0xFF4F772D), Color(0xFF31511E)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        )
                      : null,
                  color: isMe
                      ? null
                      : (isDark ? const Color(0xFF1E1E1E) : Colors.white),
                  borderRadius: BorderRadius.only(
                    topLeft: const Radius.circular(24),
                    topRight: const Radius.circular(24),
                    bottomLeft: Radius.circular(isMe ? 24 : 6),
                    bottomRight: Radius.circular(isMe ? 6 : 24),
                  ),
                  border: Border.all(
                    color: isMe 
                        ? Colors.transparent 
                        : (isDark ? Colors.white.withValues(alpha: 0.04) : Colors.black.withValues(alpha: 0.04))
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: isMe
                          ? const Color(0xFF31511E).withValues(alpha: isDark ? 0.3 : 0.15)
                          : Colors.black.withValues(alpha: isDark ? 0.25 : 0.04),
                      blurRadius: 14,
                      offset: const Offset(0, 6),
                    )
                  ],
                ),
                child: Text(text,
                    style: TextStyle(
                        color: isMe
                            ? Colors.white
                            : (isDark ? Colors.white.withValues(alpha: 0.85) : const Color(0xFF2D3142)),
                        fontSize: 15,
                        fontWeight: isMe ? FontWeight.w600 : FontWeight.w500,
                        height: 1.5)),
              ),
            ),
          ],
        ),
      );

  Widget _inputBar(bool isDark) => Container(
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 36),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF141414) : Colors.white,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(36)),
          border: Border.all(color: isDark ? Colors.white.withValues(alpha: 0.03) : Colors.black.withValues(alpha: 0.02)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? 0.35 : 0.06),
              blurRadius: 24,
              offset: const Offset(0, -6),
            )
          ],
        ),
        child: Row(children: [
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              height: 54,
              decoration: BoxDecoration(
                color: isDark
                    ? Colors.white.withValues(alpha: 0.05)
                    : const Color(0xFFF3F4F9),
                borderRadius: BorderRadius.circular(28),
                border: Border.all(color: isDark ? Colors.white.withValues(alpha: 0.02) : Colors.transparent),
              ),
              child: Center(
                child: TextField(
                  controller: _controller,
                  onSubmitted: (_) => _sendMessage(),
                  style: TextStyle(
                      color: isDark ? Colors.white : Colors.black,
                      fontWeight: FontWeight.w600,
                      fontSize: 15),
                  decoration: InputDecoration(
                    hintText: 'Ask about calories or recipes…',
                    hintStyle: TextStyle(
                        color: isDark ? Colors.white30 : Colors.grey,
                        fontSize: 14,
                        fontWeight: FontWeight.w500),
                    border: InputBorder.none,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 14),
          GestureDetector(
            onTap: _sendMessage,
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF90A955), Color(0xFF4F772D)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF4F772D).withValues(alpha: 0.3),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  )
                ]
              ),
              child: const Icon(Icons.send_rounded,
                  color: Colors.white, size: 20),
            ),
          ),
        ]),
      );

  Widget _blurOrb(Color color, double size) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color, 
        shape: BoxShape.circle,
      ),
      child: ImageFiltered(
        imageFilter: ImageFilter.blur(sigmaX: 70, sigmaY: 70),
        child: Container(color: Colors.transparent),
      ),
    );
  }
}