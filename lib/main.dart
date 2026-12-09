import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';

const Color appBackground = Color(0xFF030305);
const Color appAccent = Color(0xFFD4AF37);
const MethodChannel readerDownloadChannel =
    MethodChannel('com.akaml7143.duakumayl/reader_downloads');

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: appBackground,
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
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'دُعَاءُ كُمَيْل',
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: appBackground,
        colorScheme: const ColorScheme.dark(primary: appAccent),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFF0C0D11),
          foregroundColor: Colors.white,
          centerTitle: true,
        ),
      ),
      home: const DuaKumaylScreen(),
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
      ..addJavaScriptChannel(
        'ReaderDownloads',
        onMessageReceived: (JavaScriptMessage message) {
          final uri = Uri.tryParse(message.message);
          if (uri == null || uri.scheme != 'https') return;
          Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => ReaderBrowserPage(uri: uri),
            ),
          );
        },
      )
      ..setBackgroundColor(appBackground)
      ..loadFlutterAsset('assets/web/index.html');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: appBackground,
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

class ReaderBrowserPage extends StatefulWidget {
  const ReaderBrowserPage({super.key, required this.uri});

  final Uri uri;

  @override
  State<ReaderBrowserPage> createState() => _ReaderBrowserPageState();
}

class _ReaderBrowserPageState extends State<ReaderBrowserPage> {
  late final WebViewController _controller;
  int _progress = 0;

  bool _isAudioDownload(String url) {
    final uri = Uri.tryParse(url);
    if (uri == null || uri.scheme != 'https') return false;
    final path = uri.path.toLowerCase();
    return path.endsWith('.mp3') ||
        path.endsWith('.m4a') ||
        path.endsWith('.aac') ||
        path.endsWith('.ogg') ||
        path.endsWith('.wav') ||
        path.contains('/download-mp3/');
  }

  Future<void> _downloadAudio(String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null || uri.scheme != 'https') return;
    var fileName = uri.pathSegments.isNotEmpty
        ? Uri.decodeComponent(uri.pathSegments.last)
        : 'dua-kumayl-audio.mp3';
    if (!fileName.contains('.')) fileName = '$fileName.mp3';
    try {
      await readerDownloadChannel.invokeMethod<int>('download', {
        'url': url,
        'fileName': fileName,
      });
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('بدأ تنزيل الملف، وستجد إشعاراً بحالة التنزيل.')),
      );
    } on PlatformException {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تعذر بدء التنزيل. حاول مرة أخرى.')),
      );
    }
  }

  @override
  void initState() {
    super.initState();
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(
        NavigationDelegate(
          onProgress: (progress) {
            if (mounted) setState(() => _progress = progress);
          },
          onNavigationRequest: (request) {
            if (_isAudioDownload(request.url)) {
              _downloadAudio(request.url);
              return NavigationDecision.prevent;
            }
            return NavigationDecision.navigate;
          },
        ),
      )
      ..setBackgroundColor(appBackground)
      ..loadRequest(widget.uri);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: appBackground,
      appBar: AppBar(
        title: const Text('تحميل تلاوة دعاء كميل'),
        leading: IconButton(
          tooltip: 'رجوع',
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: Column(
        children: [
          if (_progress < 100)
            LinearProgressIndicator(
              value: _progress / 100,
              color: appAccent,
              backgroundColor: const Color(0xFF202027),
              minHeight: 2,
            ),
          Expanded(child: WebViewWidget(controller: _controller)),
        ],
      ),
    );
  }
}
