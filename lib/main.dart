import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'firebase_options.dart';
import 'services/settings_storage.dart';
import 'utils/app_theme.dart';
import 'utils/app_router.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  await SettingsStorage.init();
  runApp(const ProviderScope(child: KakoPosApp()));
}

class KakoPosApp extends StatefulWidget {
  const KakoPosApp({super.key});
  @override
  State<KakoPosApp> createState() => _KakoPosAppState();
}

class _KakoPosAppState extends State<KakoPosApp> {
  bool _isOnline = true;

  @override
  void initState() {
    super.initState();
    Connectivity().onConnectivityChanged.listen((result) {
      final online = result != ConnectivityResult.none;
      if (online != _isOnline && mounted) setState(() => _isOnline = online);
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'KaKo Thai Tea POS',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.dark,
      routerConfig: AppRouter.router,
      builder: (context, child) => Stack(
        children: [
          child ?? const SizedBox.shrink(),
          if (!_isOnline)
            Positioned(
              top: 0, left: 0, right: 0,
              child: Material(
                color: Colors.transparent,
                child: SafeArea(
                  bottom: false,
                  child: Container(
                    color: AppColors.errorContainer,
                    padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 16),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: const [
                        Icon(Icons.wifi_off, size: 14, color: AppColors.error),
                        SizedBox(width: 6),
                        Text('Tidak ada koneksi internet',
                          style: TextStyle(color: AppColors.error, fontSize: 12, fontWeight: FontWeight.w600)),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
