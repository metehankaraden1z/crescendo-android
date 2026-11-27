import 'package:material_ui/material_ui.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../../core/theme/tokens.dart';

/// Cloudflare's "I'm not a robot" check for sign-up. The server requires it when Turnstile is on; a
/// phone app can't render it natively, so this loads the server's own /captcha.html (the site key is
/// only valid on the site's address) and receives the token through a JavaScript channel.
class CaptchaView extends StatefulWidget {
  const CaptchaView({super.key, required this.baseUrl, required this.onToken});

  final String baseUrl;
  final ValueChanged<String> onToken;

  @override
  State<CaptchaView> createState() => _CaptchaViewState();
}

class _CaptchaViewState extends State<CaptchaView> {
  late final WebViewController _controller = WebViewController()
    ..setJavaScriptMode(JavaScriptMode.unrestricted)
    ..setBackgroundColor(CrColors.bg)
    ..addJavaScriptChannel('CrescendoCaptcha', onMessageReceived: (m) => widget.onToken(m.message == 'off' ? '' : m.message))
    ..loadRequest(Uri.parse('${widget.baseUrl}/captcha.html'));

  @override
  Widget build(BuildContext context) {
    return SizedBox(height: 74, child: WebViewWidget(controller: _controller));
  }
}
