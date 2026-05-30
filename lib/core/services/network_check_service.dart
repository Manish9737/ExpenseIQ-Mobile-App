import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:app_settings/app_settings.dart';
import 'package:permission_handler/permission_handler.dart';

/// Handles all runtime permission requests and network connectivity checks.
/// Called at app startup to ensure all required permissions are granted.
class NetworkCheckService {
  static final Connectivity _connectivity = Connectivity();

  // ─────────────────────────────────────────────────────────────
  // 1. CONNECTIVITY CHECK
  // ─────────────────────────────────────────────────────────────

  /// Returns true if device has any active internet connectivity
  static Future<bool> hasInternetConnection() async {
    try {
      final results = await _connectivity.checkConnectivity();
      return results.any((r) =>
          r == ConnectivityResult.mobile ||
          r == ConnectivityResult.wifi ||
          r == ConnectivityResult.ethernet);
    } catch (_) {
      return false;
    }
  }

  /// Shows a blocking dialog if no internet is detected.
  static Future<void> checkAndPromptNetwork(BuildContext context) async {
    final hasNet = await hasInternetConnection();
    if (!hasNet && context.mounted) {
      await _showNoInternetDialog(context);
    }
  }

  // ─────────────────────────────────────────────────────────────
  // 2. RUNTIME PERMISSION REQUESTS
  // ─────────────────────────────────────────────────────────────

  /// Requests all required runtime permissions at app startup.
  /// Shows dialogs for denied permissions and guides user to settings.
  static Future<void> requestAllPermissions(BuildContext context) async {
    // Step 1: Request notification permission (Android 13+)
    await _requestNotificationPermission(context);

    // Step 2: Request storage permission
    await _requestStoragePermission(context);
  }

  static Future<void> _requestNotificationPermission(BuildContext context) async {
    final status = await Permission.notification.status;

    if (status.isDenied) {
      // First time — show rationale then request
      if (context.mounted) {
        await _showPermissionRationaleDialog(
          context,
          icon: Icons.notifications_active_rounded,
          iconColor: const Color(0xFFFFB347),
          title: 'Enable Notifications',
          description:
              'ExpenseIQ needs notification access to alert you about:\n\n'
              '• Budget limit warnings\n'
              '• Monthly spending summaries\n'
              '• Upcoming bill reminders\n'
              '• Account security alerts',
          onAllow: () async {
            Navigator.of(context).pop();
            final result = await Permission.notification.request();
            if (result.isPermanentlyDenied && context.mounted) {
              await _showGoToSettingsDialog(context, 'Notification');
            }
          },
        );
      }
    } else if (status.isPermanentlyDenied && context.mounted) {
      await _showGoToSettingsDialog(context, 'Notification');
    }
  }

  static Future<void> _requestStoragePermission(BuildContext context) async {
    // Android 13+: use READ_MEDIA_IMAGES instead of READ_EXTERNAL_STORAGE
    Permission storagePermission = Permission.photos;

    // For Android < 13, fall back to storage
    try {
      final photosStatus = await Permission.photos.status;
      if (photosStatus.isGranted) return;
      storagePermission = Permission.photos;
    } catch (_) {
      storagePermission = Permission.storage;
    }

    final status = await storagePermission.status;

    if (status.isDenied) {
      if (context.mounted) {
        await _showPermissionRationaleDialog(
          context,
          icon: Icons.folder_rounded,
          iconColor: const Color(0xFF6C63FF),
          title: 'Storage Access',
          description:
              'ExpenseIQ needs storage access to:\n\n'
              '• Upload your profile photo\n'
              '• Export financial reports as PDF\n'
              '• Save receipts and documents\n'
              '• Import transaction data',
          onAllow: () async {
            Navigator.of(context).pop();
            final result = await storagePermission.request();
            if (result.isPermanentlyDenied && context.mounted) {
              await _showGoToSettingsDialog(context, 'Storage');
            }
          },
        );
      }
    } else if (status.isPermanentlyDenied && context.mounted) {
      await _showGoToSettingsDialog(context, 'Storage');
    }
  }

  // ─────────────────────────────────────────────────────────────
  // 3. DIALOG HELPERS
  // ─────────────────────────────────────────────────────────────

  static Future<void> _showPermissionRationaleDialog(
    BuildContext context, {
    required IconData icon,
    required Color iconColor,
    required String title,
    required String description,
    required VoidCallback onAllow,
  }) async {
    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        backgroundColor: const Color(0xFF1E1E2E),
        title: Row(
          children: [
            Icon(icon, color: iconColor, size: 28),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                title,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 17,
                ),
              ),
            ),
          ],
        ),
        content: Text(
          description,
          style: const TextStyle(color: Color(0xFFB0B0C8), fontSize: 14, height: 1.5),
        ),
        actionsAlignment: MainAxisAlignment.spaceBetween,
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            style: TextButton.styleFrom(foregroundColor: Colors.white54),
            child: const Text('Not Now'),
          ),
          ElevatedButton(
            onPressed: onAllow,
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF6C63FF),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: const Text('Allow'),
          ),
        ],
      ),
    );
  }

  static Future<void> _showGoToSettingsDialog(
      BuildContext context, String permissionName) async {
    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        backgroundColor: const Color(0xFF1E1E2E),
        title: Row(
          children: [
            const Icon(Icons.settings_rounded, color: Colors.orangeAccent),
            const SizedBox(width: 10),
            Text(
              '$permissionName Permission Blocked',
              style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
            ),
          ],
        ),
        content: Text(
          '$permissionName permission was permanently denied. '
          'Please open App Settings to enable it manually:\n\n'
          'Settings → Apps → ExpenseIQ → Permissions → Enable $permissionName',
          style: const TextStyle(color: Color(0xFFB0B0C8), fontSize: 13, height: 1.6),
        ),
        actionsAlignment: MainAxisAlignment.spaceBetween,
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            style: TextButton.styleFrom(foregroundColor: Colors.white54),
            child: const Text('Skip'),
          ),
          ElevatedButton.icon(
            icon: const Icon(Icons.open_in_new_rounded, size: 16),
            label: const Text('Open Settings'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.orangeAccent,
              foregroundColor: Colors.black,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            onPressed: () {
              Navigator.of(ctx).pop();
              AppSettings.openAppSettings();
            },
          ),
        ],
      ),
    );
  }

  static Future<void> _showNoInternetDialog(BuildContext context) async {
    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => _NoInternetDialog(),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// NO INTERNET DIALOG WIDGET
// ─────────────────────────────────────────────────────────────────────────────

class _NoInternetDialog extends StatefulWidget {
  @override
  State<_NoInternetDialog> createState() => _NoInternetDialogState();
}

class _NoInternetDialogState extends State<_NoInternetDialog> {
  bool _checking = false;
  bool _showRealmeGuide = false;

  Future<void> _retry() async {
    setState(() => _checking = true);
    final hasNet = await NetworkCheckService.hasInternetConnection();
    if (!mounted) return;
    setState(() => _checking = false);
    if (hasNet) {
      Navigator.of(context).pop();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Still no internet. Follow the Realme guide below.'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      backgroundColor: const Color(0xFF1E1E2E),
      titlePadding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
      title: Row(
        children: const [
          Icon(Icons.signal_wifi_connected_no_internet_4_rounded, color: Colors.redAccent, size: 28),
          SizedBox(width: 10),
          Expanded(
            child: Text(
              'No Internet Access',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 17,
              ),
            ),
          ),
        ],
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'ExpenseIQ cannot reach Supabase. On Realme/ColorOS devices, network access must be manually enabled.',
              style: TextStyle(color: Color(0xFFB0B0C8), fontSize: 13, height: 1.5),
            ),
            const SizedBox(height: 14),

            // ── Realme-specific guide ──
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFF2A1F3D),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFF6C63FF).withOpacity(0.4)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: const [
                      Icon(Icons.phone_android_rounded, color: Color(0xFF6C63FF), size: 16),
                      SizedBox(width: 6),
                      Text(
                        'Realme / ColorOS Fix',
                        style: TextStyle(
                          color: Color(0xFF6C63FF),
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  const _StepPoint('1', 'Open phone Settings'),
                  const _StepPoint('2', 'Go to  App Management  (or "Apps")'),
                  const _StepPoint('3', 'Find and tap  ExpenseIQ'),
                  const _StepPoint('4', 'Tap  Data Usage'),
                  const _StepPoint('5', 'Enable  "Allow background data usage"'),
                  const _StepPoint('6', 'Enable  "Allow data usage while roaming"  (if needed)'),
                  const Divider(color: Colors.white12, height: 16),
                  const _StepPoint('7', 'Back → tap  Battery'),
                  const _StepPoint('8', 'Set to  "No restrictions"  (not Optimized)'),
                  const Divider(color: Colors.white12, height: 16),
                  const _StepPoint('9', 'Back → tap  Permissions'),
                  const _StepPoint('10', 'Confirm  "Network access"  is set to  Allow'),
                ],
              ),
            ),

            const SizedBox(height: 12),
            const Text(
              'Also check: WiFi / Mobile Data is ON · Data Saver is OFF',
              style: TextStyle(color: Colors.white38, fontSize: 11),
            ),
          ],
        ),
      ),
      actionsAlignment: MainAxisAlignment.spaceBetween,
      actions: [
        TextButton.icon(
          icon: const Icon(Icons.settings_rounded, size: 16),
          label: const Text('App Settings'),
          style: TextButton.styleFrom(foregroundColor: Colors.cyanAccent),
          onPressed: () => AppSettings.openAppSettings(),
        ),
        ElevatedButton.icon(
          icon: _checking
              ? const SizedBox(
                  width: 14, height: 14,
                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                )
              : const Icon(Icons.refresh_rounded, size: 16),
          label: Text(_checking ? 'Checking...' : 'Retry'),
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF6C63FF),
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
          onPressed: _checking ? null : _retry,
        ),
      ],
    );
  }
}

class _StepPoint extends StatelessWidget {
  final String step;
  final String text;
  const _StepPoint(this.step, this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 18,
            height: 18,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              color: Color(0xFF6C63FF),
              shape: BoxShape.circle,
            ),
            child: Text(
              step,
              style: const TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.bold),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(color: Color(0xFFB0B0C8), fontSize: 12, height: 1.4),
            ),
          ),
        ],
      ),
    );
  }
}

