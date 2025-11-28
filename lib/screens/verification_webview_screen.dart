import 'dart:async';
import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_flutter_android/webview_flutter_android.dart';
import 'package:webview_flutter_wkwebview/webview_flutter_wkwebview.dart';
import 'package:permission_handler/permission_handler.dart';
import '../models/user.dart';
import '../models/verification_result.dart';
import '../services/webhook_service.dart';
import 'verification_result_screen.dart';

class VerificationWebViewScreen extends StatefulWidget {
  final String verificationUrl;
  final User user;
  final String sessionId;

  const VerificationWebViewScreen({
    super.key,
    required this.verificationUrl,
    required this.user,
    required this.sessionId,
  });

  @override
  State<VerificationWebViewScreen> createState() => _VerificationWebViewScreenState();
}

class _VerificationWebViewScreenState extends State<VerificationWebViewScreen> {
  WebViewController? _controller;
  bool _isLoading = true;
  bool _isInitializing = true;
  Timer? _pollingTimer;
  final WebhookService _webhookService = WebhookService();
  bool _isPolling = false;
  bool _hasNavigated = false;
  final DateTime _sessionStartTime = DateTime.now();

  @override
  void initState() {
    super.initState();
    _initializeWebView();
    _startPolling();
  }

  @override
  void dispose() {
    _pollingTimer?.cancel();
    _hasNavigated = true;
    super.dispose();
  }

  void _startPolling() {
    // Start polling after a delay to allow webview to load
    Future.delayed(const Duration(seconds: 5), () {
      if (mounted && widget.sessionId.isNotEmpty) {
        _pollingTimer = Timer.periodic(const Duration(seconds: 3), (timer) {
          _checkVerificationStatus();
        });
      }
    });
  }

  Future<void> _checkVerificationStatus() async {
    if (_isPolling || !mounted || _hasNavigated) {
      _pollingTimer?.cancel();
      return;
    }

    setState(() {
      _isPolling = true;
    });

    try {
      final event = await _webhookService.getEventBySessionId(widget.sessionId);
      
      if (event != null && mounted && !_hasNavigated) {
        final result = VerificationResult.fromMap(event);
        
        if (result.isCompleted) {
          // Only process events that were completed after this session started
          bool isRecentEvent = false;
          
          if (result.completedAt != null) {
            try {
              final completedTime = DateTime.parse(result.completedAt!);
              // Event is recent if it was completed after session started (with 1 minute buffer)
              isRecentEvent = completedTime.isAfter(
                _sessionStartTime.subtract(const Duration(minutes: 1))
              );
            } catch (e) {
              debugPrint('Error parsing completedAt: $e');
              // If we can't parse, don't process it
              isRecentEvent = false;
            }
          } else {
            // If no completed_at timestamp, check if event has a created_at or timestamp
            // For now, we'll only process if it has a completedAt timestamp
            isRecentEvent = false;
          }
          
          if (isRecentEvent && !_hasNavigated) {
            _pollingTimer?.cancel();
            _hasNavigated = true;
            _showVerificationBanner(result);
            _navigateToResultScreen(result);
          }
        }
      }
    } catch (e) {
      debugPrint('Error checking verification status: $e');
    } finally {
      if (mounted && !_hasNavigated) {
        setState(() {
          _isPolling = false;
        });
      }
    }
  }

  void _showVerificationBanner(VerificationResult result) {
    if (!mounted) return;

    final color = result.isPassed ? Colors.green : Colors.red;
    final icon = result.isPassed ? Icons.check_circle : Icons.error;
    final message = result.isPassed 
        ? 'Verification Passed! ✅' 
        : 'Verification Failed ❌';

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(icon, color: Colors.white),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                message,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
            ),
          ],
        ),
        backgroundColor: color,
        duration: const Duration(seconds: 4),
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.all(16),
      ),
    );
  }

  void _navigateToResultScreen(VerificationResult result) {
    if (!mounted || _hasNavigated) return;
    
    _hasNavigated = true;
    _pollingTimer?.cancel();

    Future.delayed(const Duration(milliseconds: 500), () {
      if (mounted && _hasNavigated) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (context) => VerificationResultScreen(
              result: result,
              user: widget.user,
            ),
          ),
        );
      }
    });
  }

  Future<void> _requestPermissions() async {
    // Request camera permission
    final cameraStatus = await Permission.camera.request();
    if (cameraStatus.isDenied || cameraStatus.isPermanentlyDenied) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Camera permission is required for verification. Please enable it in settings.'),
            backgroundColor: Colors.orange,
            duration: Duration(seconds: 5),
          ),
        );
      }
      if (cameraStatus.isPermanentlyDenied) {
        await openAppSettings();
      }
    }
    // Request microphone permission (often needed with camera)
    await Permission.microphone.request();
  }

  Future<void> _initializeWebView() async {
    // Request permissions first
    await _requestPermissions();
    
    // Small delay to ensure permissions are processed
    await Future.delayed(const Duration(milliseconds: 500));
    
    late final PlatformWebViewControllerCreationParams params;
    if (WebViewPlatform.instance is WebKitWebViewPlatform) {
      params = WebKitWebViewControllerCreationParams(
        allowsInlineMediaPlayback: true,
        mediaTypesRequiringUserAction: const <PlaybackMediaTypes>{},
      );
    } else if (WebViewPlatform.instance is AndroidWebViewPlatform) {
      params = AndroidWebViewControllerCreationParams();
    } else {
      params = const PlatformWebViewControllerCreationParams();
    }

    final WebViewController controller =
        WebViewController.fromPlatformCreationParams(params);

    controller
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..enableZoom(true)
      ..setBackgroundColor(Colors.white)
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageStarted: (String url) {
            if (mounted) {
              setState(() {
                _isLoading = true;
              });
            }
          },
          onPageFinished: (String url) async {
            if (mounted) {
              setState(() {
                _isLoading = false;
              });
            }
            // Inject JavaScript to ensure camera permissions are properly handled
            try {
              await controller.runJavaScript('''
                if (navigator.mediaDevices && navigator.mediaDevices.getUserMedia) {
                  console.log('getUserMedia is available');
                } else {
                  console.error('getUserMedia is not available');
                }
              ''');
            } catch (e) {
              debugPrint('Error injecting JavaScript: $e');
            }
          },
          onWebResourceError: (WebResourceError error) {
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('Error loading page: ${error.description}'),
                  backgroundColor: Colors.red,
                ),
              );
            }
          },
        ),
      );

    // Platform-specific settings for camera access
    if (controller.platform is AndroidWebViewController) {
      AndroidWebViewController.enableDebugging(true);
      (controller.platform as AndroidWebViewController)
        ..setMediaPlaybackRequiresUserGesture(false);
    } else if (controller.platform is WebKitWebViewController) {
      (controller.platform as WebKitWebViewController)
        ..setAllowsBackForwardNavigationGestures(true);
    }

    if (mounted) {
      setState(() {
        _controller = controller;
        _isInitializing = false;
      });
      _controller!.loadRequest(Uri.parse(widget.verificationUrl));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Identity Verification'),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
      ),
      body: _isInitializing || _controller == null
          ? const Center(
              child: CircularProgressIndicator(),
            )
          : Stack(
              children: [
                WebViewWidget(controller: _controller!),
                if (_isLoading)
                  const Center(
                    child: CircularProgressIndicator(),
                  ),
              ],
            ),
    );
  }
}

