import 'package:flutter/material.dart';
import '../core/app_theme.dart';
import '../models/user_session.dart';
import 'account/akun_screen.dart';
import 'adoption/adopsi_screen.dart';
import 'care/perawatan_screen.dart';
import 'donation/donasi_screen.dart';
import 'home/beranda_screen.dart';

class MainNavigation extends StatefulWidget {
  final bool isGuest;
  final UserSession? user;

  const MainNavigation({
    super.key,
    this.isGuest = false,
    this.user,
  });

  @override
  State<MainNavigation> createState() => _MainNavigationState();
}

class _MainNavigationState extends State<MainNavigation> {
  int _currentIndex = 0;
  late UserSession _activeUser;
  late List<Widget> _pages;

  @override
  void initState() {
    super.initState();
    _activeUser = widget.user ??
        (widget.isGuest
            ? UserSession.guest()
            : const UserSession(
                id: 1,
                nama: 'Pecinta Hewan',
                email: 'member@pawlie.id',
                isGuest: false,
              ));
    _pages = _buildPages();
  }

  List<Widget> _buildPages() => [
        BerandaScreen(
          isGuest: widget.isGuest,
          userId: _activeUser.id,
          onSwitchTab: (index) => setState(() => _currentIndex = index),
        ),
        AdopsiScreen(
          isGuest: widget.isGuest,
          userId: _activeUser.id,
          onBackToBeranda: () => setState(() => _currentIndex = 0),
        ),
        PerawatanScreen(
          isGuest: widget.isGuest,
          userId: _activeUser.id,
          onBackToBeranda: () => setState(() => _currentIndex = 0),
        ),
        DonasiScreen(
          isGuest: widget.isGuest,
          userId: _activeUser.id,
          onBackToBeranda: () => setState(() => _currentIndex = 0),
        ),
        AkunScreen(user: _activeUser, onUserUpdated: _updateUser),
      ];

  void _updateUser(UserSession user) {
    setState(() {
      _activeUser = user;
      _pages = _buildPages();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: _pages,
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (index) => setState(() => _currentIndex = index),
        type: BottomNavigationBarType.fixed,
        selectedItemColor: AppTheme.tealActive,
        unselectedItemColor: AppTheme.textMuted,
        selectedFontSize: 11,
        unselectedFontSize: 11,
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.home_outlined),
            activeIcon: Icon(Icons.home),
            label: 'Beranda',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.pets_outlined),
            activeIcon: Icon(Icons.pets),
            label: 'Adopsi',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.medical_services_outlined),
            activeIcon: Icon(Icons.medical_services),
            label: 'Perawatan',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.volunteer_activism_outlined),
            activeIcon: Icon(Icons.volunteer_activism),
            label: 'Donasi',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person_outline),
            activeIcon: Icon(Icons.person),
            label: 'Akun',
          ),
        ],
      ),
    );
  }
}
