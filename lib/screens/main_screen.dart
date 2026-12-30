import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:provider/provider.dart';
import '../constants/theme.dart';
import '../providers/job_provider.dart';
import '../services/maps_service.dart';
import '../widgets/bottom_nav_bar.dart';
import 'activity_screen.dart';
import 'explore_screen.dart';
import 'home_screen.dart';
import 'post_job_screen.dart';
import 'profile_screen.dart';

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _detectUserLocationOnStartup();
    });
  }

  Future<void> _detectUserLocationOnStartup() async {
    if (!mounted) return;
    final provider = Provider.of<JobProvider>(context, listen: false);
    if (provider.currentUser.latitude != null &&
        provider.currentUser.longitude != null) {
      return;
    }

    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) return;

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        return;
      }

      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.medium,
          timeLimit: Duration(seconds: 10),
        ),
      );
      final address =
          await MapsService.reverseGeocode(pos.latitude, pos.longitude);
      if (!mounted) return;
      await provider.updateViewerLocation(
        address: address,
        latitude: pos.latitude,
        longitude: pos.longitude,
        overwriteAddress: false,
      );
    } catch (_) {
      // Silently ignore if GPS unavailable on emulator/desktop
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<JobProvider>(context);

    final List<Widget> pages = [
      const HomeScreen(),
      const ExploreScreen(),
      const SizedBox.shrink(),
      const ActivityScreen(),
      const ProfileScreen(),
    ];

    return Scaffold(
      backgroundColor: DohiveTheme.background,
      body: IndexedStack(
        index: provider.currentTabIndex,
        children: [
          for (final (index, page) in pages.indexed)
            HeroMode(enabled: index == provider.currentTabIndex, child: page),
        ],
      ),
      bottomNavigationBar: DohiveBottomNavBar(
        currentIndex: provider.currentTabIndex,
        onTabSelected: (index) {
          provider.setTabIndex(index);
        },
        onPostTap: () => openPostWork(context),
      ),
    );
  }
}
