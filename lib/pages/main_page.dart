import 'package:flutter/material.dart';
import 'game_page.dart';
import 'dashboard_page.dart';
import '../widgets/settings_popup.dart';
import '../controllers/music_controller.dart';
import '../controllers/sound_controller.dart';
import '../services/backend.dart';
import '../utils/pin_dialog_utils.dart';
import 'login_page.dart';

class MainPage extends StatefulWidget {
  const MainPage({super.key});

  @override
  State<MainPage> createState() => _MainPageState();
}

class _MainPageState extends State<MainPage> {
  bool _showSettingsPanel = false;

  final SoundController _soundController = SoundController();

  void _playClickSound() {
    _soundController.playSfx(SoundController.clickSfx);
  }

  void _openSettings() {
    _playClickSound();
    setState(() {
      _showSettingsPanel = true;
    });
  }

  void _closeSettingsPanel() {
    setState(() {
      _showSettingsPanel = false;
    });
  }

  void _onLogoutRequested() async {
    await Backend.auth.signOut();
    MusicController().pauseMusic();
    if (!mounted) return;
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (context) => const LoginPage()),
          (Route<dynamic> route) => false,
    );
  }

  void _navigateToGamePage() {
    _playClickSound();
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const GamePage()),
    );
  }

  Future<void> _navigateToDashboardPage() async {
    _playClickSound();
    final bool isParent = await showPinPrompt(context);
    if (!isParent || !mounted) return;
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const DashboardPage()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFD6EAF8),
      body: SafeArea(
        child: Stack(
          fit: StackFit.expand,
          children: [
            SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: 42),
                  Center(
                    child: Image.asset(
                      'assets/images/ui/logo.png',
                      width: 280,
                      height: 95,
                      fit: BoxFit.contain,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Center(
                    child: SizedBox(
                      width: MediaQuery.of(context).size.width * 0.75,
                      child: _menuButton(
                        imageAsset: 'assets/images/ui/game icon.png',
                        text: 'GAME',
                        onPressed: _navigateToGamePage,
                      ),
                    ),
                  ),
                  Center(
                    child: SizedBox(
                      width: MediaQuery.of(context).size.width * 0.75,
                      child: _menuButton(
                        imageAsset: 'assets/images/ui/dashboard icon.png',
                        text: 'DASHBOARD',
                        onPressed: _navigateToDashboardPage,
                      ),
                    ),
                  ),
                  Center(
                    child: SizedBox(
                      width: MediaQuery.of(context).size.width * 0.75,
                      child: _menuButton(
                        icon: Icons.lock,
                        text: 'LOCKED FEATURE',
                        onPressed: () {
                          _playClickSound();
                        },
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    InkWell(
                      onTap: () {
                        _playClickSound();
                        Navigator.pop(context);
                      },
                      child: Image.asset(
                        'assets/images/ui/back button.png',
                        width: 50,
                        height: 50,
                      ),
                    ),
                    _iconButton(onPressed: _openSettings),
                  ],
                ),
              ),
            ),
            if (_showSettingsPanel)
              Positioned.fill(
                child: GestureDetector(
                  onTap: _closeSettingsPanel,
                  child: Container(
                    color: Colors.black.withAlpha((255 * 0.5).round()),
                    child: Align(
                      alignment: Alignment.topCenter,
                      child: Padding(
                        padding: const EdgeInsets.only(top: 80.0),
                        // Only a tap outside the panel closes it
                        child: GestureDetector(
                          onTap: () {},
                          child: SettingsPopup(
                            onClose: _closeSettingsPanel,
                            onLogout: _onLogoutRequested,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _iconButton({required VoidCallback onPressed}) {
    return Container(
      decoration: const BoxDecoration(
        color: Color(0xFFACCEF7),
        shape: BoxShape.circle,
      ),
      padding: const EdgeInsets.all(6),
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(30),
        child: ClipOval(
          child: Image.asset(
            'assets/images/ui/setting icon.png',
            width: 50,
            height: 50,
            fit: BoxFit.cover,
          ),
        ),
      ),
    );
  }

  Widget _menuButton({
    IconData? icon,
    String? imageAsset,
    required String text,
    required VoidCallback? onPressed,
  }) {
    return Padding(
      // Closer together on small phones, so all three buttons fit
      padding: EdgeInsets.symmetric(vertical: MediaQuery.of(context).size.height < 400 ? 5 : 12),
      child: GestureDetector(
        onTap: onPressed,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 18),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Colors.white, Color(0xFFF0F0F0)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withAlpha((255 * 0.2).round()),
                blurRadius: 6,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (imageAsset != null)
                Image.asset(
                  imageAsset,
                  width: 24,
                  height: 24,
                )
              else if (icon != null)
                Icon(icon, size: 24, color: Colors.black87),
              const SizedBox(width: 8),
              Text(
                text,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  fontFamily: 'Inter',
                  color: Colors.black87,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
