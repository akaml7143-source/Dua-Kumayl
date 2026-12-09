import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:just_audio/just_audio.dart';
import 'package:path_provider/path_provider.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';

const Color appBackground = Color(0xFF030305);
const Color appAccent = Color(0xFFD4AF37);

class ReaderSource {
  const ReaderSource({
    required this.id,
    required this.name,
    required this.url,
  });

  final String id;
  final String name;
  final String url;
}

const List<ReaderSource> readerSources = [
  ReaderSource(
    id: 'shibr_maala',
    name: 'الشيخ شبر معله',
    url: 'https://shiavoice.com/play-0nkKR',
  ),
  ReaderSource(
    id: 'basim_karbalaei',
    name: 'باسم الكربلائي',
    url: 'https://shiavoice.com/play-xzu3d',
  ),
  ReaderSource(
    id: 'abather_halawaji',
    name: 'أبا ذر الحلواجي',
    url: 'https://shiavoice.com/play-tds57',
  ),
  ReaderSource(
    id: 'mahdi_samawati',
    name: 'الحاج مهدي سماواتي',
    url: 'https://shiavoice.com/play-cRsCf',
  ),
  ReaderSource(
    id: 'mahdi_mirdamad',
    name: 'القارئ مهدي ميرداماد',
    url: 'https://rafed.net/media/audio/130011',
  ),
  ReaderSource(
    id: 'jumea_hamid',
    name: 'القارئ جمعة حامد',
    url: 'https://shiavoice.com/play-fddfq',
  ),
];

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
          final source = readerSources.cast<ReaderSource?>().firstWhere(
                (item) => item?.url == message.message,
                orElse: () => null,
              );
          if (source == null || !mounted) return;
          Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => ReaderAudioPage(source: source),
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

class ReaderAudioPage extends StatefulWidget {
  const ReaderAudioPage({super.key, required this.source});

  final ReaderSource source;

  @override
  State<ReaderAudioPage> createState() => _ReaderAudioPageState();
}

class _ReaderAudioPageState extends State<ReaderAudioPage> {
  final AudioPlayer _player = AudioPlayer();
  final Dio _dio = Dio();
  InAppWebViewController? _webController;

  String? _audioPath;
  String? _error;
  bool _downloading = false;
  bool _showSource = true;
  double _downloadProgress = 0;
  int _pageProgress = 0;

  Directory? _audioDirectory;

  @override
  void initState() {
    super.initState();
    _prepareLocalAudio();
  }

  Future<void> _prepareLocalAudio() async {
    try {
      final support = await getApplicationSupportDirectory();
      final directory = Directory('${support.path}/reader_audio');
      await directory.create(recursive: true);
      _audioDirectory = directory;
      final files = await directory.list().where((entity) {
        return entity is File &&
            entity.uri.pathSegments.last.startsWith('${widget.source.id}.');
      }).toList();
      if (files.isNotEmpty && mounted) {
        setState(() {
          _audioPath = files.first.path;
          _showSource = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'تعذر تهيئة مساحة حفظ الصوت داخل التطبيق.');
      }
    }
  }

  String _audioExtension(String url, String? suggestedName, String? mimeType) {
    final candidates = [
      suggestedName ?? '',
      Uri.tryParse(url)?.path ?? '',
    ].map((value) => value.toLowerCase()).toList();

    for (final candidate in candidates) {
      for (final extension in ['.mp3', '.m4a', '.aac', '.ogg', '.wav']) {
        if (candidate.endsWith(extension) || candidate.contains('$extension?')) {
          return extension;
        }
      }
    }

    final mime = (mimeType ?? '').toLowerCase();
    if (mime.contains('mp4') || mime.contains('m4a')) return '.m4a';
    if (mime.contains('aac')) return '.aac';
    if (mime.contains('ogg')) return '.ogg';
    if (mime.contains('wav')) return '.wav';
    return '.mp3';
  }

  Future<void> _downloadAudio(
    String url, {
    String? suggestedName,
    String? mimeType,
  }) async {
    final uri = Uri.tryParse(url);
    if (uri == null || uri.scheme != 'https') {
      setState(() => _error = 'المصدر لم يقدّم رابط تنزيل آمن HTTPS.');
      return;
    }
    if (_downloading) return;

    setState(() {
      _downloading = true;
      _downloadProgress = 0;
      _error = null;
    });

    final directory = _audioDirectory;
    if (directory == null) {
      await _prepareLocalAudio();
    }
    final targetDirectory = _audioDirectory;
    if (targetDirectory == null) {
      setState(() {
        _downloading = false;
        _error = 'تعذر الوصول إلى مساحة التخزين الخاصة بالتطبيق.';
      });
      return;
    }

    final extension = _audioExtension(url, suggestedName, mimeType);
    final targetPath = '${targetDirectory.path}/${widget.source.id}$extension';
    final tempPath = '$targetPath.part';

    try {
      final cookies = await CookieManager.instance().getCookies(
        url: WebUri(url),
      );
      final cookieHeader = cookies
          .map((cookie) => '${cookie.name}=${cookie.value}')
          .join('; ');

      final response = await _dio.download(
        url,
        tempPath,
        options: Options(
          followRedirects: true,
          receiveTimeout: const Duration(minutes: 8),
          validateStatus: (status) =>
              status != null && status >= 200 && status < 400,
          headers: {
            'Referer': widget.source.url,
            if (cookieHeader.isNotEmpty) 'Cookie': cookieHeader,
          },
        ),
        onReceiveProgress: (received, total) {
          if (!mounted) return;
          setState(() {
            _downloadProgress =
                total > 0 ? (received / total).clamp(0.0, 1.0) : 0;
          });
        },
      );

      final contentType =
          (response.headers.value(Headers.contentTypeHeader) ?? '')
              .toLowerCase();
      final tempFile = File(tempPath);
      final length = await tempFile.length();
      if (contentType.contains('text/html') || length < 1024) {
        await tempFile.delete().catchError((_) => tempFile);
        throw Exception('المصدر لم يرسل ملفاً صوتياً قابلاً للحفظ.');
      }

      final existing = File(targetPath);
      if (await existing.exists()) await existing.delete();
      await tempFile.rename(targetPath);

      if (!mounted) return;
      setState(() {
        _audioPath = targetPath;
        _showSource = false;
        _downloading = false;
        _downloadProgress = 1;
      });
      await _player.setFilePath(targetPath);
      _showMessage('اكتمل التنزيل وحُفظ الملف داخل التطبيق.');
    } catch (error) {
      await File(tempPath).delete().catchError((_) => File(tempPath));
      if (!mounted) return;
      setState(() {
        _downloading = false;
        _error = 'تعذر تنزيل الملف الصوتي من المصدر. ${error.toString()}';
      });
    }
  }

  Future<void> _playLocal() async {
    final path = _audioPath;
    if (path == null) return;
    try {
      if (_player.processingState == ProcessingState.idle) {
        await _player.setFilePath(path);
      }
      if (_player.playing) {
        await _player.pause();
      } else {
        if (_player.processingState == ProcessingState.completed) {
          await _player.seek(Duration.zero);
        }
        await _player.play();
      }
    } catch (_) {
      _showMessage('تعذر تشغيل الملف المحفوظ.');
    }
  }

  Future<void> _deleteLocal() async {
    final path = _audioPath;
    if (path == null) return;
    await _player.stop();
    await File(path).delete().catchError((_) => File(path));
    if (!mounted) return;
    setState(() {
      _audioPath = null;
      _showSource = true;
    });
    _showMessage('حُذف التسجيل من مساحة التطبيق.');
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  String _formatTime(Duration? duration) {
    if (duration == null) return '00:00';
    final minutes = duration.inMinutes.remainder(60).toString().padLeft(2, '0');
    final seconds = duration.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final hasLocalAudio = _audioPath != null;
    return Scaffold(
      backgroundColor: appBackground,
      appBar: AppBar(
        title: Text(widget.source.name),
        leading: IconButton(
          tooltip: 'رجوع',
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFF11131A),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: appAccent.withValues(alpha: .35)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      hasLocalAudio
                          ? 'التسجيل محفوظ داخل التطبيق'
                          : 'تنزيل التسجيل من المصدر',
                      style: const TextStyle(
                        color: appAccent,
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 7),
                    Text(
                      hasLocalAudio
                          ? 'يمكنك الاستماع الآن دون إنترنت. الملف محفوظ في مساحة التطبيق الخاصة.'
                          : 'من صفحة المصدر أدناه اضغط زر التحميل الأصلي. سيحفظ التطبيق الملف داخلياً بعد استلامه.',
                      style: const TextStyle(
                        color: Colors.white70,
                        height: 1.6,
                      ),
                    ),
                    if (hasLocalAudio) ...[
                      const SizedBox(height: 12),
                      StreamBuilder<PlayerState>(
                        stream: _player.playerStateStream,
                        builder: (context, snapshot) {
                          final playing = snapshot.data?.playing ?? false;
                          return Row(
                            children: [
                              IconButton.filled(
                                onPressed: _playLocal,
                                icon: Icon(
                                  playing ? Icons.pause : Icons.play_arrow,
                                ),
                                style: IconButton.styleFrom(
                                  backgroundColor: appAccent,
                                  foregroundColor: Colors.black,
                                ),
                              ),
                              const SizedBox(width: 8),
                              const Expanded(
                                child: Text(
                                  'استماع دون إنترنت',
                                  style: TextStyle(color: Colors.white),
                                ),
                              ),
                              IconButton(
                                tooltip: 'حذف التسجيل',
                                onPressed: _deleteLocal,
                                icon: const Icon(
                                  Icons.delete_outline,
                                  color: Colors.redAccent,
                                ),
                              ),
                            ],
                          );
                        },
                      ),
                      StreamBuilder<Duration?>(
                        stream: _player.durationStream,
                        builder: (context, durationSnapshot) {
                          final duration = durationSnapshot.data ??
                              Duration.zero;
                          return StreamBuilder<Duration>(
                            stream: _player.positionStream,
                            builder: (context, positionSnapshot) {
                              final position = positionSnapshot.data ??
                                  Duration.zero;
                              final maxMs = duration.inMilliseconds
                                  .clamp(1, 1 << 31);
                              final value = position.inMilliseconds
                                  .clamp(0, maxMs)
                                  .toDouble();
                              return Column(
                                children: [
                                  Slider(
                                    value: value,
                                    max: maxMs.toDouble(),
                                    activeColor: appAccent,
                                    onChanged: (next) => _player.seek(
                                      Duration(milliseconds: next.round()),
                                    ),
                                  ),
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        _formatTime(position),
                                        style: const TextStyle(
                                            color: Colors.white60,
                                            fontSize: 11),
                                      ),
                                      Text(
                                        _formatTime(duration),
                                        style: const TextStyle(
                                            color: Colors.white60,
                                            fontSize: 11),
                                      ),
                                    ],
                                  ),
                                ],
                              );
                            },
                          );
                        },
                      ),
                    ],
                    if (_downloading) ...[
                      const SizedBox(height: 12),
                      LinearProgressIndicator(
                        value: _downloadProgress > 0
                            ? _downloadProgress
                            : null,
                        color: appAccent,
                        backgroundColor: Colors.white12,
                      ),
                      const SizedBox(height: 5),
                      Text(
                        _downloadProgress > 0
                            ? 'جارٍ التنزيل: ${(_downloadProgress * 100).round()}٪'
                            : 'جارٍ بدء التنزيل…',
                        style: const TextStyle(
                            color: Colors.white70, fontSize: 12),
                      ),
                    ],
                    if (_error != null) ...[
                      const SizedBox(height: 8),
                      Text(
                        _error!,
                        style: const TextStyle(
                            color: Colors.orangeAccent, height: 1.5),
                      ),
                    ],
                    if (hasLocalAudio && !_showSource)
                      TextButton.icon(
                        onPressed: () => setState(() => _showSource = true),
                        icon: const Icon(Icons.refresh),
                        label: const Text('إظهار صفحة المصدر مجدداً'),
                        style: TextButton.styleFrom(
                            foregroundColor: appAccent),
                      ),
                  ],
                ),
              ),
            ),
            if (_showSource) ...[
              if (_pageProgress < 100)
                LinearProgressIndicator(
                  value: _pageProgress / 100,
                  color: appAccent,
                  backgroundColor: const Color(0xFF202027),
                  minHeight: 2,
                ),
              Expanded(
                child: InAppWebView(
                  initialUrlRequest: URLRequest(
                    url: WebUri(widget.source.url),
                  ),
                  initialSettings: InAppWebViewSettings(
                    javaScriptEnabled: true,
                    useOnDownloadStart: true,
                    allowsInlineMediaPlayback: true,
                    mediaPlaybackRequiresUserGesture: true,
                    supportZoom: false,
                  ),
                  onWebViewCreated: (controller) {
                    _webController = controller;
                  },
                  onProgressChanged: (controller, progress) {
                    if (mounted) setState(() => _pageProgress = progress);
                  },
                  onDownloadStartRequest: (controller, request) async {
                    await _downloadAudio(
                      request.url.toString(),
                      suggestedName: request.suggestedFilename,
                      mimeType: request.mimeType,
                    );
                  },
                  onCreateWindow: (controller, action) async => false,
                ),
              ),
            ] else
              const Expanded(
                child: Center(
                  child: Text(
                    'التسجيل جاهز للاستماع دون إنترنت.',
                    style: TextStyle(color: Colors.white70),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
