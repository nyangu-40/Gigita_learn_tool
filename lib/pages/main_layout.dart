// lib/pages/main_layout.dart (FINAL CORRECTED VERSION)

import 'package:flutter/material.dart';
// Import the actual page files
import 'home_page.dart';
import 'profile_page.dart';
import 'library_page.dart'; // <--- Ensure this import is correct

class MainLayout extends StatefulWidget {
  final int initialIndex;

  const MainLayout({Key? key, this.initialIndex = 0}) : super(key: key);

  @override
  State<MainLayout> createState() => _MainLayoutState();
}

class _MainLayoutState extends State<MainLayout> {
  late int _currentIndex;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
  }

  // The list must use the imported LibraryPage
  final List<Widget> _pages = [
    const HomePage(),
    const LibraryPage(), // <--- This now points to the actual file
    const ProfilePage(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _pages[_currentIndex],
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (index) {
          setState(() {
            _currentIndex = index;
          });
        },
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.home),
            label: 'Home',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.book),
            label: 'Library',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}
