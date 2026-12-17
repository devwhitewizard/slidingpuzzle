import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../services/update_service.dart';

class AboutUpdatesScreen extends StatefulWidget {
  const AboutUpdatesScreen({super.key, this.updateService, this.initialInfo});

  final UpdateService? updateService;
  final UpdateInfo? initialInfo;

  @override
  State<AboutUpdatesScreen> createState() => _AboutUpdatesScreenState();
}

class _AboutUpdatesScreenState extends State<AboutUpdatesScreen> {
  late final UpdateService _service;
  UpdateInfo? _info;
  String? _installedVersion;
  bool _loading = true;
  String? _error;

  bool get _isAndroid => !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  @override
  void initState() {
    super.initState();
    _service = widget.updateService ?? UpdateService();
    _info = widget.initialInfo;
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final installed = await _service.getInstalledVersion();
      final info = await _service.checkForUpdate(installedVersion: installed);
      if (!mounted) return;
      setState(() {
        _installedVersion = installed;
        _info = info;
        _loading = false;
      });
    } catch (e) {
      debugPrint('About/Updates check failed: $e');
      final installed = _installedVersion ?? await _safeInstalledVersion();
      if (!mounted) return;
      setState(() {
        _installedVersion = installed;
        _loading = false;
        _error = 'Unable to check for updates';
      });
    }
  }

  Future<String?> _safeInstalledVersion() async {
    try {
      return await _service.getInstalledVersion();
    } catch (_) {
      return null;
    }
  }

  Future<void> _openUrl(String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null) return;
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    final status = _statusText();
    final statusColor = _statusColor();
    final hasUpdate = _info != null;

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFF8F1E5), Color(0xFFEEDCC3), Color(0xFFE6D0AE)],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 700),
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
                    child: Row(
                      children: [
                        IconButton(
                          onPressed: () => Navigator.of(context).maybePop(),
                          icon: const Icon(Icons.arrow_back_rounded, color: Color(0xFF5A3318)),
                        ),
                        const SizedBox(width: 4),
                        const Text(
                          'About & Updates',
                          style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: Color(0xFF4A2C14)),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _card(
                            child: Column(
                              children: [
                                Container(
                                  width: 84,
                                  height: 84,
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(22),
                                    gradient: const LinearGradient(
                                      begin: Alignment.topLeft,
                                      end: Alignment.bottomRight,
                                      colors: [Color(0xFFB8875A), Color(0xFF6F4518)],
                                    ),
                                  ),
                                  child: const Icon(Icons.grid_3x3_rounded, color: Color(0xFFF8ECD8), size: 44),
                                ),
                                const SizedBox(height: 14),
                                const Text('Sliding Puzzle', style: TextStyle(fontSize: 28, fontWeight: FontWeight.w900, color: Color(0xFF4A2C14))),
                                const SizedBox(height: 6),
                                Text(
                                  'Installed version: ${_installedVersion ?? '...'}',
                                  style: const TextStyle(fontSize: 14, color: Color(0xFF7A5A3A), fontWeight: FontWeight.w600),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 16),
                          _card(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Icon(_statusIcon(), color: statusColor),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Text(
                                        status,
                                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: statusColor),
                                      ),
                                    ),
                                    if (_loading)
                                      const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)),
                                  ],
                                ),
                                const SizedBox(height: 10),
                                Text(
                                  _statusDetail(),
                                  style: const TextStyle(color: Color(0xFF5A3A22), height: 1.4),
                                ),
                                if (hasUpdate) ...[
                                  const SizedBox(height: 14),
                                  _versionRow('Current version', _info!.currentVersion),
                                  const SizedBox(height: 8),
                                  _versionRow('Latest version', _info!.latestVersion, highlight: true),
                                  if (_info!.releaseNotes.trim().isNotEmpty) ...[
                                    const SizedBox(height: 14),
                                    const Text('Release notes', style: TextStyle(fontWeight: FontWeight.w700, color: Color(0xFF5A3318))),
                                    const SizedBox(height: 8),
                                    Container(
                                      width: double.infinity,
                                      padding: const EdgeInsets.all(12),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFF6E8D2),
                                        borderRadius: BorderRadius.circular(12),
                                        border: Border.all(color: const Color(0xFFE4D0B3)),
                                      ),
                                      child: Text(_formatNotes(_info!.releaseNotes), style: const TextStyle(color: Color(0xFF5A3A22), height: 1.4)),
                                    ),
                                  ],
                                ],
                                const SizedBox(height: 16),
                                SizedBox(
                                  width: double.infinity,
                                  child: ElevatedButton.icon(
                                    onPressed: hasUpdate ? () => _onUpdatePressed() : null,
                                    icon: const Icon(Icons.system_update_rounded),
                                    label: Text(_updateButtonLabel(hasUpdate)),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: const Color(0xFF8B5A2B),
                                      foregroundColor: const Color(0xFFF8ECD8),
                                      disabledBackgroundColor: const Color(0xFFD8C7AF),
                                      disabledForegroundColor: const Color(0xFFF8ECD8),
                                      padding: const EdgeInsets.symmetric(vertical: 14),
                                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                    ),
                                  ),
                                ),
                                if (kIsWeb && hasUpdate) ...[
                                  const SizedBox(height: 8),
                                  const Text(
                                    'On Web, app updates are delivered by the website. Use the release page to download Android APKs.',
                                    style: TextStyle(fontSize: 12, color: Color(0xFF7A5A3A)),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          const SizedBox(height: 16),
                          _card(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text('Project', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: Color(0xFF4A2C14))),
                                const SizedBox(height: 10),
                                SizedBox(
                                  width: double.infinity,
                                  child: OutlinedButton.icon(
                                    onPressed: () => _openUrl('https://github.com/devwhitewizard/slidingpuzzle'),
                                    icon: const Icon(Icons.code_rounded),
                                    label: const Text('Open GitHub Repository'),
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: const Color(0xFF6F4518),
                                      side: const BorderSide(color: Color(0xFFC9A06A)),
                                      padding: const EdgeInsets.symmetric(vertical: 14),
                                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 10),
                                SizedBox(
                                  width: double.infinity,
                                  child: OutlinedButton.icon(
                                    onPressed: _loading ? null : _load,
                                    icon: const Icon(Icons.refresh_rounded),
                                    label: const Text('Check Again'),
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: const Color(0xFF6F4518),
                                      side: const BorderSide(color: Color(0xFFC9A06A)),
                                      padding: const EdgeInsets.symmetric(vertical: 14),
                                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  String _statusText() {
    if (_loading) return 'Checking for updates...';
    if (_error != null) return _error!;
    if (_info != null) return 'A new version is available!';
    return "You're up to date";
  }

  String _statusDetail() {
    if (_loading) return 'Checking the latest GitHub release for Sliding Puzzle.';
    if (_error != null) return 'Could not reach GitHub right now. Your current app still works normally.';
    if (_info != null) {
      if (_isAndroid) {
        return _info!.hasApkAsset
            ? 'Download the latest Android APK from GitHub Releases.'
            : 'Open the GitHub release page to download the update.';
      }
      return 'Open the GitHub release page for the latest version details.';
    }
    return 'You have the latest available version.';
  }

  IconData _statusIcon() {
    if (_loading) return Icons.sync_rounded;
    if (_error != null) return Icons.cloud_off_rounded;
    if (_info != null) return Icons.system_update_rounded;
    return Icons.check_circle_rounded;
  }

  Color _statusColor() {
    if (_error != null) return const Color(0xFF8A5A1F);
    if (_info != null) return const Color(0xFF6A3F18);
    return const Color(0xFF4E7A3A);
  }

  String _updateButtonLabel(bool hasUpdate) {
    if (!hasUpdate) return 'Up to Date';
    if (_isAndroid) return _info!.hasApkAsset ? 'Download Update' : 'Open Release Page';
    return 'Open Latest Release';
  }

  Future<void> _onUpdatePressed() async {
    final info = _info;
    if (info == null) return;
    if (_isAndroid) {
      await _openUrl(info.downloadUrl);
      return;
    }
    await _openUrl(info.releaseUrl);
  }

  static String _formatNotes(String body) {
    final trimmed = body.trim();
    if (trimmed.isEmpty) return '';
    final lines = trimmed.split('\n').map((l) => l.trim()).where((l) => l.isNotEmpty).take(8).toList();
    final joined = lines.join('\n');
    if (joined.length <= 500) return joined;
    return '${joined.substring(0, 497)}...';
  }

  Widget _versionRow(String label, String value, {bool highlight = false}) {
    return Row(
      children: [
        Expanded(child: Text(label, style: const TextStyle(color: Color(0xFF7A5A3A)))),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: highlight ? const Color(0xFFEEDBC2) : const Color(0xFFF6E8D2),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: const Color(0xFFD8BE9A)),
          ),
          child: Text(value, style: TextStyle(color: const Color(0xFF5A3A22), fontWeight: highlight ? FontWeight.w800 : FontWeight.w600)),
        ),
      ],
    );
  }

  Widget _card({required Widget child}) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFFFFFAF2).withValues(alpha: 0.88),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFE4D0B3)),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.06), blurRadius: 12, offset: const Offset(0, 4))],
      ),
      child: child,
    );
  }
}
