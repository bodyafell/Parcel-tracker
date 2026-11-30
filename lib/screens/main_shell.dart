import 'package:flutter/material.dart';

import '../core/widgets/custom_bottom_nav.dart';
import 'home/home_screen.dart';
import 'branches/branches_screen.dart';
import 'profile/profile_screen.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key});
  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _index = 0;
  @override
  Widget build(BuildContext context) => Scaffold(
    body: IndexedStack(
      index: _index,
      children: [
        HomeScreen(onProfile: () => setState(() => _index = 2)),
        const BranchesScreen(),
        ProfileScreen(onBranches: () => setState(() => _index = 1)),
      ],
    ),
    bottomNavigationBar: MediaQuery.viewInsetsOf(context).bottom > 0
        ? null
        : SafeArea(
            top: false,
            child: CustomBottomNav(
              currentIndex: _index,
              onTap: (value) => setState(() => _index = value),
            ),
          ),
  );
}
