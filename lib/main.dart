import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:webview_flutter/webview_flutter.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Color(0xFF030305),
    statusBarIconBrightness: Brightness.light,
    systemNavigationBarColor: Color(0xFF050507),
    systemNavigationBarIconBrightness: Brightness.light,
  ));
  runApp(const DuaKumaylApp());
}

class DuaKumaylApp extends StatelessWidget {
  const DuaKumaylApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'دُعَاءُ كُمَيْل',
      home: DuaKumaylScreen(),
    );
  }
}

class DuaKumaylScreen extends StatefulWidget {
  const DuaKumaylScreen({super.key});

  @override
  State<DuaKumaylScreen> createState() => _DuaKumaylScreenState();
}

class _DuaKumaylScreenState extends State<DuaKumaylScreen> {
  late final WebViewController _controller;

  @override
  void initState() {
    super.initState();
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(const Color(0xFF030305))
      ..loadFlutterAsset('assets/web/index.html');
  }

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: Color(0xFF030305),
      body: SafeArea(
        top: false,
        bottom: false,
        child: _DuaKumaylWebView(),
      ),
    );
  }
}

class _DuaKumaylWebView extends StatelessWidget {
  const _DuaKumaylWebView();

  @override
  Widget build(BuildContext context) {
    final state = context.findAncestorStateOfType<_DuaKumaylScreenState>();
    if (state == null) {
      return const ColoredBox(color: Color(0xFF030305));
    }
    return WebViewWidget(controller: state._controller);
  }
}
