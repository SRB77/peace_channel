import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

/// Centralized helper for launching external URLs, email/phone intents, and
/// the native OS share sheet with graceful error feedback.
abstract final class ExternalLinkService {
  static const String websiteUrl = 'https://peacechannel.in';
  static const String playStoreUrl =
      'https://play.google.com/store/apps/details?id=peace.channel.nagaland';

  static Future<void> openWebsite(
    BuildContext context, {
    String url = websiteUrl,
  }) async {
    await openUrl(context, url);
  }

  static Future<void> openUrl(BuildContext context, String rawUrl) async {
    final trimmed = rawUrl.trim();
    final uri = Uri.tryParse(trimmed);
    if (uri == null || !uri.hasScheme) {
      _showError(context, 'Invalid link.');
      return;
    }

    final isWebUrl = uri.isScheme('http') || uri.isScheme('https');
    var launched = false;

    if (isWebUrl) {
      try {
        launched = await launchUrl(
          uri,
          mode: LaunchMode.inAppWebView,
          webViewConfiguration: const WebViewConfiguration(
            enableJavaScript: true,
            enableDomStorage: true,
          ),
        );
      } catch (_) {
        launched = false;
      }
    }

    if (!launched) {
      try {
        launched = await launchUrl(
          uri,
          mode: LaunchMode.externalApplication,
        );
      } catch (_) {
        launched = false;
      }
    }

    if (!launched && context.mounted) {
      _showError(context, 'Could not open $trimmed');
    }
  }

  static Future<void> openEmail(BuildContext context, String email) async {
    final trimmed = email.trim();
    if (trimmed.isEmpty) return;
    final uri = Uri(scheme: 'mailto', path: trimmed);
    await _launchUri(context, uri, 'Could not open email app for $trimmed');
  }

  static Future<void> openPhone(BuildContext context, String phone) async {
    final trimmed = phone.trim();
    if (trimmed.isEmpty) return;
    final uri = Uri(scheme: 'tel', path: trimmed);
    await _launchUri(context, uri, 'Could not open dialer for $trimmed');
  }

  static Future<void> shareApp(BuildContext context) async {
    try {
      await SharePlus.instance.share(
        ShareParams(
          text:
              'Check out the Peace Channel app — connecting youth and communities for peace:\n$playStoreUrl',
          subject: 'Peace Channel App',
        ),
      );
    } catch (_) {
      if (context.mounted) {
        _showError(context, 'Unable to open share sheet.');
      }
    }
  }

  static Future<void> _launchUri(
    BuildContext context,
    Uri uri,
    String fallbackMessage,
  ) async {
    try {
      final launched = await launchUrl(uri);
      if (!launched && context.mounted) {
        _showError(context, fallbackMessage);
      }
    } catch (_) {
      if (context.mounted) {
        _showError(context, fallbackMessage);
      }
    }
  }

  static void _showError(BuildContext context, String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }
}
