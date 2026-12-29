import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_hbb/common.dart';

/// SFAIT: since macOS 27.3 an app can no longer add itself to the list of apps allowed to
/// control the Mac: the user has to add it, choose the whole-Mac access and confirm.
final bool macNeedsPermissionGuide = () {
  if (!Platform.isMacOS) return false;
  final m = RegExp(r'(\d+)\.(\d+)').firstMatch(Platform.operatingSystemVersion);
  if (m == null) return false;
  final major = int.parse(m.group(1)!);
  return major > 27 || (major == 27 && int.parse(m.group(2)!) >= 3);
}();

/// Steps to follow in System Settings, shown next to it until the access is granted.
class SfaitMacPermissionGuide extends StatelessWidget {
  final VoidCallback onReopenSettings;

  const SfaitMacPermissionGuide({Key? key, required this.onReopenSettings})
      : super(key: key);

  static const _sapphire = Color(0xFF1E1EE2);

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.symmetric(vertical: 14),
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
      color: _sapphire,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            translate('mac_override_title'),
            style: const TextStyle(
                color: Colors.white, fontSize: 16, fontWeight: FontWeight.w600),
          ),
          _step(1, 'mac_override_step_add', _macButton('+')),
          _step(2, 'mac_override_step_app'),
          _step(3, 'mac_override_step_override',
              _macButton(translate('mac_override_button'))),
          _step(4, 'mac_override_step_ok'),
          const SizedBox(height: 8),
          Center(
            child: TextButton(
              onPressed: onReopenSettings,
              child: Text(
                translate('mac_override_reopen'),
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    decoration: TextDecoration.underline,
                    decorationColor: Colors.white),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _step(int number, String text, [Widget? button]) {
    return Padding(
      padding: const EdgeInsets.only(top: 11),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 26,
            height: 26,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
                color: Colors.white, shape: BoxShape.circle),
            child: Text('$number',
                style: const TextStyle(
                    color: _sapphire,
                    fontSize: 15,
                    fontWeight: FontWeight.w700)),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(translate(text),
                    style: const TextStyle(
                        color: Colors.white, fontSize: 15, height: 1.35)),
                if (button != null)
                  Padding(padding: const EdgeInsets.only(top: 5), child: button),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Looks like the button to click in System Settings.
  Widget _macButton(String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
          color: const Color(0xFF3A3A3C),
          borderRadius: BorderRadius.circular(6)),
      child: Text(label,
          style: const TextStyle(
              color: Colors.white, fontSize: 12, fontWeight: FontWeight.w500)),
    );
  }
}
