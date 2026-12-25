import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

class AppIconSpec {
  final String svg;
  final Color color;
  final Color bgColor;

  const AppIconSpec({
    required this.svg,
    required this.color,
    required this.bgColor,
  });
}

class AppIcons {
  AppIcons._();

  static const String safLogoSvg = '''
<svg viewBox="0 0 48 48" fill="none" xmlns="http://www.w3.org/2000/svg">
  <defs>
    <linearGradient id="safBg" x1="0" y1="0" x2="48" y2="48" gradientUnits="userSpaceOnUse">
      <stop stop-color="#0B3B83"/>
      <stop offset="1" stop-color="#0878E8"/>
    </linearGradient>
  </defs>
  <rect width="48" height="48" rx="13" fill="url(#safBg)"/>
  <path d="M12 20C14.8 14.2 20.1 11 24 11C27.9 11 33.2 14.2 36 20" stroke="#60A5FA" stroke-width="2.5" stroke-linecap="round"/>
  <path d="M29.5 12.2C32.3 13.8 34.6 16.5 36 20" stroke="#FBBF24" stroke-width="2.5" stroke-linecap="round"/>
  <text x="24" y="31" text-anchor="middle" fill="#FFFFFF" font-family="Arial, sans-serif" font-size="13.5" font-weight="800" letter-spacing="0.5">SAF</text>
  <rect x="15" y="35" width="18" height="2.6" rx="1.3" fill="#FBBF24"/>
</svg>
''';

  static const String _users = '''
<svg viewBox="0 0 24 24" fill="none" xmlns="http://www.w3.org/2000/svg">
  <path d="M16 21v-2a4 4 0 0 0-4-4H6a4 4 0 0 0-4 4v2" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"/>
  <circle cx="9" cy="7" r="4" stroke="currentColor" stroke-width="2"/>
  <path d="M22 21v-2a4 4 0 0 0-3-3.87M16 3.13a4 4 0 0 1 0 7.75" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"/>
</svg>
''';

  static const String _car = '''
<svg viewBox="0 0 24 24" fill="none" xmlns="http://www.w3.org/2000/svg">
  <path d="M5 17h14M6 12l2-5h8l2 5m-13 5a1 1 0 0 1-1-1v-3.2a1 1 0 0 1 .4-.8L6 12h12l1.6 1a1 1 0 0 1 .4.8V16a1 1 0 0 1-1 1" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"/>
  <circle cx="7.5" cy="17.5" r="1.5" fill="currentColor"/>
  <circle cx="16.5" cy="17.5" r="1.5" fill="currentColor"/>
</svg>
''';

  static const String _home = '''
<svg viewBox="0 0 24 24" fill="none" xmlns="http://www.w3.org/2000/svg">
  <path d="M3 10.5L12 3l9 7.5V20a1 1 0 0 1-1 1h-5v-6H9v6H4a1 1 0 0 1-1-1v-9.5Z" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"/>
</svg>
''';

  static const String _piggy = '''
<svg viewBox="0 0 24 24" fill="none" xmlns="http://www.w3.org/2000/svg">
  <rect x="3" y="6" width="18" height="12" rx="2" stroke="currentColor" stroke-width="2"/>
  <circle cx="12" cy="12" r="3" stroke="currentColor" stroke-width="2"/>
  <path d="M7 9v.01M17 15v.01" stroke="currentColor" stroke-width="2.2" stroke-linecap="round"/>
</svg>
''';

  static const String _seize = '''
<svg viewBox="0 0 24 24" fill="none" xmlns="http://www.w3.org/2000/svg">
  <path d="M12 22s8-4 8-10V5l-8-3-8 3v7c0 6 8 10 8 10Z" stroke="currentColor" stroke-width="2" stroke-linejoin="round"/>
  <path d="M12 8v4M12 16h.01" stroke="currentColor" stroke-width="2" stroke-linecap="round"/>
</svg>
''';

  static const String _receipt = '''
<svg viewBox="0 0 24 24" fill="none" xmlns="http://www.w3.org/2000/svg">
  <path d="M5 3h14v18l-2.5-1.5L14 21l-2-1.5L10 21l-2.5-1.5L5 21V3Z" stroke="currentColor" stroke-width="2" stroke-linejoin="round"/>
  <path d="M9 8h6M9 12h6M9 16h3" stroke="currentColor" stroke-width="2" stroke-linecap="round"/>
</svg>
''';

  static const String _clock = '''
<svg viewBox="0 0 24 24" fill="none" xmlns="http://www.w3.org/2000/svg">
  <circle cx="12" cy="12" r="9" stroke="currentColor" stroke-width="2"/>
  <path d="M12 7v5l3 2" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"/>
</svg>
''';

  static const String _key = '''
<svg viewBox="0 0 24 24" fill="none" xmlns="http://www.w3.org/2000/svg">
  <circle cx="7.5" cy="15.5" r="4.5" stroke="currentColor" stroke-width="2"/>
  <path d="M10.7 12.3L21 2M17 6l3 3M14 9l2.5 2.5" stroke="currentColor" stroke-width="2" stroke-linecap="round"/>
</svg>
''';

  static const String _doc = '''
<svg viewBox="0 0 24 24" fill="none" xmlns="http://www.w3.org/2000/svg">
  <path d="M14 2H6a2 2 0 0 0-2 2v16a2 2 0 0 0 2 2h12a2 2 0 0 0 2-2V8l-6-6Z" stroke="currentColor" stroke-width="2" stroke-linejoin="round"/>
  <path d="M14 2v6h6M8 13h8M8 17h5" stroke="currentColor" stroke-width="2" stroke-linecap="round"/>
</svg>
''';

  static const String _map = '''
<svg viewBox="0 0 24 24" fill="none" xmlns="http://www.w3.org/2000/svg">
  <path d="M12 21s-6-5.5-6-10a6 6 0 1 1 12 0c0 4.5-6 10-6 10Z" stroke="currentColor" stroke-width="2" stroke-linejoin="round"/>
  <circle cx="12" cy="11" r="2.2" stroke="currentColor" stroke-width="2"/>
</svg>
''';

  static const String _ban = '''
<svg viewBox="0 0 24 24" fill="none" xmlns="http://www.w3.org/2000/svg">
  <circle cx="12" cy="12" r="9" stroke="currentColor" stroke-width="2"/>
  <path d="M5.6 5.6l12.8 12.8" stroke="currentColor" stroke-width="2" stroke-linecap="round"/>
</svg>
''';

  static const String _ledger = '''
<svg viewBox="0 0 24 24" fill="none" xmlns="http://www.w3.org/2000/svg">
  <path d="M4 19.5A2.5 2.5 0 0 1 6.5 17H20V4H6.5A2.5 2.5 0 0 0 4 6.5v13Z" stroke="currentColor" stroke-width="2" stroke-linejoin="round"/>
  <path d="M8 9h8M8 13h6" stroke="currentColor" stroke-width="2" stroke-linecap="round"/>
</svg>
''';

  static const String _chart = '''
<svg viewBox="0 0 24 24" fill="none" xmlns="http://www.w3.org/2000/svg">
  <path d="M4 20h16M7 16v-5M12 16V7M17 16v-8" stroke="currentColor" stroke-width="2.2" stroke-linecap="round"/>
</svg>
''';

  static const String _badge = '''
<svg viewBox="0 0 24 24" fill="none" xmlns="http://www.w3.org/2000/svg">
  <rect x="4" y="4" width="16" height="16" rx="3" stroke="currentColor" stroke-width="2"/>
  <circle cx="12" cy="10" r="2.5" stroke="currentColor" stroke-width="2"/>
  <path d="M8 16.5c.8-1.6 2.3-2.5 4-2.5s3.2.9 4 2.5" stroke="currentColor" stroke-width="2" stroke-linecap="round"/>
</svg>
''';

  static const String _database = '''
<svg viewBox="0 0 24 24" fill="none" xmlns="http://www.w3.org/2000/svg">
  <ellipse cx="12" cy="6" rx="8" ry="3" stroke="currentColor" stroke-width="2"/>
  <path d="M4 6v6c0 1.66 3.58 3 8 3s8-1.34 8-3V6M4 12v6c0 1.66 3.58 3 8 3s8-1.34 8-3v-6" stroke="currentColor" stroke-width="2"/>
</svg>
''';

  static const String _settings = '''
<svg viewBox="0 0 24 24" fill="none" xmlns="http://www.w3.org/2000/svg">
  <circle cx="12" cy="12" r="3" stroke="currentColor" stroke-width="2"/>
  <path d="M19.4 15a1.65 1.65 0 0 0 .33 1.82l.06.06a2 2 0 1 1-2.83 2.83l-.06-.06a1.65 1.65 0 0 0-1.82-.33 1.65 1.65 0 0 0-1 1.51V21a2 2 0 1 1-4 0v-.09a1.65 1.65 0 0 0-1-1.51 1.65 1.65 0 0 0-1.82.33l-.06.06a2 2 0 1 1-2.83-2.83l.06-.06a1.65 1.65 0 0 0 .33-1.82 1.65 1.65 0 0 0-1.51-1H3a2 2 0 1 1 0-4h.09a1.65 1.65 0 0 0 1.51-1 1.65 1.65 0 0 0-.33-1.82l-.06-.06a2 2 0 1 1 2.83-2.83l.06.06a1.65 1.65 0 0 0 1.82.33h.09a1.65 1.65 0 0 0 1-1.51V3a2 2 0 1 1 4 0v.09a1.65 1.65 0 0 0 1 1.51 1.65 1.65 0 0 0 1.82-.33l.06-.06a2 2 0 1 1 2.83 2.83l-.06.06a1.65 1.65 0 0 0-.33 1.82v.09a1.65 1.65 0 0 0 1.51 1H21a2 2 0 1 1 0 4h-.09a1.65 1.65 0 0 0-1.51 1Z" stroke="currentColor" stroke-width="1.8" stroke-linejoin="round"/>
</svg>
''';

  static const String _logout = '''
<svg viewBox="0 0 24 24" fill="none" xmlns="http://www.w3.org/2000/svg">
  <path d="M9 21H5a2 2 0 0 1-2-2V5a2 2 0 0 1 2-2h4M16 17l5-5-5-5M21 12H9" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"/>
</svg>
''';

  static const String _building = '''
<svg viewBox="0 0 24 24" fill="none" xmlns="http://www.w3.org/2000/svg">
  <path d="M4 21V5a2 2 0 0 1 2-2h8a2 2 0 0 1 2 2v16M16 10h2a2 2 0 0 1 2 2v9M2 21h20M8 7h4M8 11h4M8 15h4" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"/>
</svg>
''';

  static const String _alert = '''
<svg viewBox="0 0 24 24" fill="none" xmlns="http://www.w3.org/2000/svg">
  <path d="M10.3 3.9L1.8 18a2 2 0 0 0 1.7 3h17a2 2 0 0 0 1.7-3L13.7 3.9a2 2 0 0 0-3.4 0Z" stroke="currentColor" stroke-width="2" stroke-linejoin="round"/>
  <path d="M12 9v4M12 17h.01" stroke="currentColor" stroke-width="2" stroke-linecap="round"/>
</svg>
''';

  static const String _phoneApk = '''
<svg viewBox="0 0 24 24" fill="none" xmlns="http://www.w3.org/2000/svg">
  <rect x="6" y="2" width="12" height="20" rx="2.5" stroke="currentColor" stroke-width="2"/>
  <path d="M12 8v6m0 0l-2.5-2.5M12 14l2.5-2.5M11 18h2" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"/>
</svg>
''';

  static AppIconSpec forId(String id) {
    switch (id) {
      // Main modules
      case 'customers':
        return const AppIconSpec(svg: _users, color: Color(0xFF2563EB), bgColor: Color(0xFFEFF6FF));
      case 'loans':
        return const AppIconSpec(svg: _car, color: Color(0xFF4F46E5), bgColor: Color(0xFFEEF2FF));
      case 'billing':
        return const AppIconSpec(svg: _receipt, color: Color(0xFF059669), bgColor: Color(0xFFECFDF5));
      case 'pending':
        return const AppIconSpec(svg: _clock, color: Color(0xFFD97706), bgColor: Color(0xFFFFFBEB));
      case 'accounts':
        return const AppIconSpec(svg: _ledger, color: Color(0xFF7C3AED), bgColor: Color(0xFFF5F3FF));
      case 'reports':
        return const AppIconSpec(svg: _chart, color: Color(0xFF0284C7), bgColor: Color(0xFFF0F9FF));
      case 'staff':
        return const AppIconSpec(svg: _badge, color: Color(0xFF0D9488), bgColor: Color(0xFFF0FDFA));
      case 'masters':
        return const AppIconSpec(svg: _database, color: Color(0xFF475569), bgColor: Color(0xFFF1F5F9));
      case 'settings':
        return const AppIconSpec(svg: _settings, color: Color(0xFFEA580C), bgColor: Color(0xFFFFF7ED));
      case 'logout':
        return const AppIconSpec(svg: _logout, color: Color(0xFFDC2626), bgColor: Color(0xFFFEF2F2));

      // Loans sub-modules
      case 'loan-vehicle':
        return const AppIconSpec(svg: _car, color: Color(0xFF2563EB), bgColor: Color(0xFFEFF6FF));
      case 'loan-mortgage':
        return const AppIconSpec(svg: _home, color: Color(0xFF7C3AED), bgColor: Color(0xFFF5F3FF));
      case 'loan-fd':
        return const AppIconSpec(svg: _piggy, color: Color(0xFF059669), bgColor: Color(0xFFECFDF5));
      case 'loan-seizing':
        return const AppIconSpec(svg: _seize, color: Color(0xFFDC2626), bgColor: Color(0xFFFEF2F2));

      // Pending sub-modules
      case 'pending-vehicle':
        return const AppIconSpec(svg: _car, color: Color(0xFFD97706), bgColor: Color(0xFFFFFBEB));
      case 'pending-mortgage':
        return const AppIconSpec(svg: _home, color: Color(0xFFD97706), bgColor: Color(0xFFFFFBEB));
      case 'pending-keys':
        return const AppIconSpec(svg: _key, color: Color(0xFFB45309), bgColor: Color(0xFFFEF3C7));
      case 'pending-docs':
        return const AppIconSpec(svg: _doc, color: Color(0xFF2563EB), bgColor: Color(0xFFEFF6FF));
      case 'pending-map':
        return const AppIconSpec(svg: _map, color: Color(0xFF059669), bgColor: Color(0xFFECFDF5));
      case 'pending-expiry':
        return const AppIconSpec(svg: _alert, color: Color(0xFFEA580C), bgColor: Color(0xFFFFF7ED));
      case 'pending-blacklist':
        return const AppIconSpec(svg: _ban, color: Color(0xFFDC2626), bgColor: Color(0xFFFEF2F2));
      case 'pending-bounces':
        return const AppIconSpec(svg: _alert, color: Color(0xFFBE123C), bgColor: Color(0xFFFFF1F2));

      // Accounts sub-modules
      case 'accounts-ledger':
      case 'accounts-trial-balance':
      case 'accounts-balance-sheet':
        return const AppIconSpec(svg: _ledger, color: Color(0xFF7C3AED), bgColor: Color(0xFFF5F3FF));
      case 'accounts-voucher':
      case 'accounts-cash-tally':
        return const AppIconSpec(svg: _receipt, color: Color(0xFF059669), bgColor: Color(0xFFECFDF5));
      case 'accounts-pnl':
      case 'accounts-branch-pnl':
        return const AppIconSpec(svg: _chart, color: Color(0xFF0284C7), bgColor: Color(0xFFF0F9FF));
      case 'accounts-investors':
        return const AppIconSpec(svg: _piggy, color: Color(0xFF4F46E5), bgColor: Color(0xFFEEF2FF));

      // Reports sub-modules
      case 'reports-demand-collection':
        return const AppIconSpec(svg: _receipt, color: Color(0xFF059669), bgColor: Color(0xFFECFDF5));

      // Masters sub-modules
      case 'master-branches':
        return const AppIconSpec(svg: _building, color: Color(0xFF2563EB), bgColor: Color(0xFFEFF6FF));
      case 'master-locations':
        return const AppIconSpec(svg: _map, color: Color(0xFF059669), bgColor: Color(0xFFECFDF5));
      case 'master-vehicles':
        return const AppIconSpec(svg: _car, color: Color(0xFF4F46E5), bgColor: Color(0xFFEEF2FF));
      case 'master-agents':
      case 'master-dealers':
        return const AppIconSpec(svg: _users, color: Color(0xFF0D9488), bgColor: Color(0xFFF0FDFA));

      // Settings sub-modules
      case 'settings-company':
        return const AppIconSpec(svg: _building, color: Color(0xFF2563EB), bgColor: Color(0xFFEFF6FF));
      case 'settings-mobile-apk':
        return const AppIconSpec(svg: _phoneApk, color: Color(0xFF059669), bgColor: Color(0xFFECFDF5));
      case 'settings-receipt':
        return const AppIconSpec(svg: _receipt, color: Color(0xFF7C3AED), bgColor: Color(0xFFF5F3FF));
      case 'settings-templates':
        return const AppIconSpec(svg: _doc, color: Color(0xFFD97706), bgColor: Color(0xFFFFFBEB));

      default:
        if (id.startsWith('reports-')) {
          return const AppIconSpec(svg: _chart, color: Color(0xFF0284C7), bgColor: Color(0xFFF0F9FF));
        }
        if (id.startsWith('staff-')) {
          return const AppIconSpec(svg: _badge, color: Color(0xFF0D9488), bgColor: Color(0xFFF0FDFA));
        }
        if (id.startsWith('accounts-')) {
          return const AppIconSpec(svg: _ledger, color: Color(0xFF7C3AED), bgColor: Color(0xFFF5F3FF));
        }
        if (id.startsWith('settings-')) {
          return const AppIconSpec(svg: _settings, color: Color(0xFFEA580C), bgColor: Color(0xFFFFF7ED));
        }
        return const AppIconSpec(svg: _doc, color: Color(0xFF2563EB), bgColor: Color(0xFFEFF6FF));
    }
  }
}

class SvgIconBadge extends StatelessWidget {
  final String iconId;
  final double size;
  final double iconSize;

  const SvgIconBadge({
    super.key,
    required this.iconId,
    this.size = 42,
    this.iconSize = 22,
  });

  @override
  Widget build(BuildContext context) {
    final spec = AppIcons.forId(iconId);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: spec.bgColor,
        borderRadius: BorderRadius.circular(size * 0.3),
        border: Border.all(
          color: spec.color.withValues(alpha: 0.16),
        ),
      ),
      alignment: Alignment.center,
      child: SvgPicture.string(
        spec.svg,
        width: iconSize,
        height: iconSize,
        colorFilter: ColorFilter.mode(spec.color, BlendMode.srcIn),
      ),
    );
  }
}

class SafLogo extends StatelessWidget {
  final double size;
  const SafLogo({super.key, this.size = 40});

  @override
  Widget build(BuildContext context) {
    return SvgPicture.string(
      AppIcons.safLogoSvg,
      width: size,
      height: size,
    );
  }
}
