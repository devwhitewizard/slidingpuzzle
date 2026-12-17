import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../services/update_service.dart';

/// Shows a wooden-themed update prompt.
Future<void> showUpdateDialog(
  BuildContext context, {
  required UpdateInfo info,
  required Future<void> Function() onLater,
}) async {
  await showDialog<void>(
    context: context,
    barrierDismissible: true,
    builder: (dialogContext) {
      return _UpdateDialog(info: info, onLater: onLater);
    },
  );
}

class _UpdateDialog extends StatelessWidget {
  const _UpdateDialog({
    required this.info,
    required this.onLater,
  });

  final UpdateInfo info;
  final Future<void> Function() onLater;

  @override
  Widget build(BuildContext context) {
    final notes = _formatNotes(info.releaseNotes);

    return AlertDialog(
      backgroundColor: const Color(0xFFFDF6EC),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: const BorderSide(color: Color(0xFFD8BE9A)),
      ),
      titlePadding: const EdgeInsets.fromLTRB(24, 24, 24, 0),
      contentPadding: const EdgeInsets.fromLTRB(24, 16, 24, 8),
      actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      title: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFFB8875A), Color(0xFF7A4A24)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.system_update_rounded,
              color: Color(0xFFF8ECD8),
            ),
          ),
          const SizedBox(width: 14),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Update Available',
                  style: TextStyle(
                    color: Color(0xFF4A2C14),
                    fontWeight: FontWeight.w800,
                    fontSize: 22,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  'A newer version of Sliding Puzzle is ready.',
                  style: TextStyle(
                    color: Color(0xFF7A5A3A),
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _VersionRow(
                label: 'Installed version',
                value: info.currentVersion,
              ),
              const SizedBox(height: 8),
              _VersionRow(
                label: 'Latest version',
                value: info.latestVersion,
                highlight: true,
              ),
              if (notes.isNotEmpty) ...[
                const SizedBox(height: 16),
                const Text(
                  'What\'s new',
                  style: TextStyle(
                    color: Color(0xFF5A3318),
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF6E8D2),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFE4D0B3)),
                  ),
                  child: Text(
                    notes,
                    style: const TextStyle(
                      color: Color(0xFF5A3A22),
                      fontSize: 13,
                      height: 1.4,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 12),
              Text(
                info.hasApkAsset
                    ? 'The APK will be downloaded from GitHub Releases.'
                    : 'The release page will be opened on GitHub.',
                style: const TextStyle(
                  color: Color(0xFF7A5A3A),
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () async {
            await onLater();
            if (context.mounted) Navigator.of(context).pop();
          },
          child: const Text(
            'Later',
            style: TextStyle(
              color: Color(0xFF6F4518),
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        ElevatedButton.icon(
          onPressed: () async {
            await _openDownload(context);
          },
          icon: const Icon(Icons.download_rounded, size: 18),
          label: const Text('Download Update'),
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF8B5A2B),
            foregroundColor: const Color(0xFFF8ECD8),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _openDownload(BuildContext context) async {
    final uri = Uri.tryParse(info.downloadUrl);
    if (uri == null) return;
    try {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (e) {
      debugPrint('Update download launch failed: $e');
      // Fallback to release page if APK URL launch fails.
      final fallback = Uri.tryParse(info.releaseUrl);
      if (fallback != null) {
        try {
          await launchUrl(fallback, mode: LaunchMode.externalApplication);
        } catch (_) {
          // Silent failure; app continues normally.
        }
      }
    }
  }

  static String _formatNotes(String body) {
    final trimmed = body.trim();
    if (trimmed.isEmpty) return '';

    // Keep the dialog compact.
    final lines = trimmed
        .split('\n')
        .map((l) => l.trim())
        .where((l) => l.isNotEmpty)
        .take(6)
        .toList();
    final joined = lines.join('\n');
    if (joined.length <= 320) return joined;
    return '${joined.substring(0, 317)}...';
  }
}

class _VersionRow extends StatelessWidget {
  const _VersionRow({
    required this.label,
    required this.value,
    this.highlight = false,
  });

  final String label;
  final String value;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    final valueColor =
        highlight ? const Color(0xFF6A3F18) : const Color(0xFF5A3A22);
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: const TextStyle(
              color: Color(0xFF7A5A3A),
              fontSize: 14,
            ),
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: highlight ? const Color(0xFFEEDBC2) : const Color(0xFFF6E8D2),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: const Color(0xFFD8BE9A)),
          ),
          child: Text(
            value,
            style: TextStyle(
              color: valueColor,
              fontWeight: FontWeight.w700,
              fontSize: 13,
            ),
          ),
        ),
      ],
    );
  }
}
