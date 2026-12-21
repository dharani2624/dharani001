import 'package:flutter/material.dart';
import '../providers/urbania_controller.dart';
import 'directory_screen.dart';
import 'home_screen.dart';
import 'procedures_screen.dart';
import 'reference_screen.dart';
import 'saved_screen.dart';

class ShellScreen extends StatelessWidget {
  final UrbaniaController controller;

  const ShellScreen({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    final screens = [
      HomeScreen(controller: controller),
      ProceduresScreen(controller: controller),
      SavedScreen(controller: controller),
      DirectoryScreen(controller: controller),
      ReferenceScreen(controller: controller),
    ];

    return Scaffold(
      body: IndexedStack(
        index: controller.selectedTabIndex,
        children: screens,
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: controller.selectedTabIndex,
        onDestinationSelected: controller.setTab,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.menu_book_outlined),
            selectedIcon: Icon(Icons.menu_book),
            label: 'Procedures',
          ),
          NavigationDestination(
            icon: Icon(Icons.bookmark_border),
            selectedIcon: Icon(Icons.bookmark),
            label: 'Saved',
          ),
          NavigationDestination(
            icon: Icon(Icons.apartment_outlined),
            selectedIcon: Icon(Icons.apartment),
            label: 'Directory',
          ),
          NavigationDestination(
            icon: Icon(Icons.help_outline),
            selectedIcon: Icon(Icons.help),
            label: 'Reference',
          ),
        ],
      ),
    );
  }
}
