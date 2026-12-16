import 'package:flutter/material.dart';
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
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (index) => setState(() => _currentIndex = index),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded),
            label: 'Beranda',
          ),
          NavigationDestination(
            icon: Icon(Icons.pets_outlined),
            selectedIcon: Icon(Icons.pets_rounded),
            label: 'Adopsi',
          ),
          NavigationDestination(
            icon: Icon(Icons.medical_services_outlined),
            selectedIcon: Icon(Icons.medical_services_rounded),
            label: 'Perawatan',
          ),
          NavigationDestination(
            icon: Icon(Icons.volunteer_activism_outlined),
            selectedIcon: Icon(Icons.volunteer_activism_rounded),
            label: 'Donasi',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person_rounded),
            label: 'Akun',
          ),
        ],
      ),
    );
  }
}
