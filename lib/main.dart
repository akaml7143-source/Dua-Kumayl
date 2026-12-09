import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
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
      ..addJavaScriptChannel(
        'ExternalLinks',
        onMessageReceived: (JavaScriptMessage message) async {
          final uri = Uri.tryParse(message.message);
          if (uri == null || uri.scheme != 'https') return;
          try {
            await launchUrl(uri, mode: LaunchMode.externalApplication);
          } catch (_) {
            // Keep the app open if the external browser cannot be launched.
          }
        },
      )
      ..setBackgroundColor(const Color(0xFF030305))
      ..loadFlutterAsset('assets/web/index.html');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF030305),
      resizeToAvoidBottomInset: true,
      body: SafeArea(
        minimum: EdgeInsets.zero,
        child: SizedBox.expand(
          child: WebViewWidget(controller: _controller),
        ),
      ),
    );
  }
}
