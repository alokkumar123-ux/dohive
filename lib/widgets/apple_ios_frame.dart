import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/job_provider.dart';
import '../screens/explore_screen.dart';
import '../screens/home_screen.dart';
import '../screens/job_detail_screen.dart';
import '../screens/profile_screen.dart';

enum DeviceDisplayMode {
  threeScreenShowcase, // Exact reproduction of user's 3-screen image side-by-side
  interactivePhone,    // Single interactive iPhone 16 Pro
  fullWindow,          // Responsive full window
}

class AppleIosFrame extends StatefulWidget {
  final Widget child;

  const AppleIosFrame({super.key, required this.child});

  @override
  State<AppleIosFrame> createState() => _AppleIosFrameState();
}

class _AppleIosFrameState extends State<AppleIosFrame> {
  DeviceDisplayMode _mode = DeviceDisplayMode.fullWindow;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isDesktop = constraints.maxWidth > 950;

        // If on actual mobile device or narrow viewport, render native directly
        if (!isDesktop) {
          return widget.child;
        }

        // On desktop/web, allow switching between 3-Screen Showcase, Interactive Phone, and Full Window
        if (_mode == DeviceDisplayMode.fullWindow) {
          return Stack(
            children: [
              widget.child,
              _buildTopModeSwitcher(),
            ],
          );
        }

        if (_mode == DeviceDisplayMode.interactivePhone) {
          return Container(
            color: const Color(0xFF0F172A),
            child: Stack(
              children: [
                Center(
                  child: _buildPhoneContainer(
                    child: widget.child,
                    width: 395,
                    height: 840,
                  ),
                ),
                _buildTopModeSwitcher(),
              ],
            ),
          );
        }

        // Default Desktop: 3-Screen Side-by-Side Showcase (Matches User's Screenshot Exactly!)
        final provider = Provider.of<JobProvider>(context);
        final featuredJob = provider.featuredJob;

        return Container(
          color: const Color(0xFF0F172A), // Apple graphite backdrop
          child: Stack(
            children: [
              Center(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 40),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      // Screen 1: Home Screen
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _buildPhoneContainer(
                            child: const HomeScreen(),
                            width: 375,
                            height: 800,
                          ),
                          const SizedBox(height: 14),
                          _buildScreenLabel('1. Home Feed & Gigs'),
                        ],
                      ),
                      const SizedBox(width: 32),

                      // Screen 2: Job Details (when a live job exists) or Explore
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _buildPhoneContainer(
                            child: featuredJob != null
                                ? JobDetailScreen(job: featuredJob)
                                : const ExploreScreen(),
                            width: 375,
                            height: 800,
                          ),
                          const SizedBox(height: 14),
                          _buildScreenLabel(
                            featuredJob != null
                                ? '2. Job Details & Apply'
                                : '2. Explore Jobs & Work',
                          ),
                        ],
                      ),
                      const SizedBox(width: 32),

                      // Screen 3: Profile Screen (Arjun Mehta)
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _buildPhoneContainer(
                            child: const ProfileScreen(),
                            width: 375,
                            height: 800,
                          ),
                          const SizedBox(height: 14),
                          _buildScreenLabel('3. Profile & Stats'),
                        ],
                      ),
                    ],
                  ),
                ),
              ),

              _buildTopModeSwitcher(),
            ],
          ),
        );
      },
    );
  }

  Widget _buildScreenLabel(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withValues(alpha: 0.15)),
      ),
      child: Text(
        text,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 12.5,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Widget _buildTopModeSwitcher() {
    return Positioned(
      top: 16,
      right: 24,
      child: Material(
        color: Colors.transparent,
        child: Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: const Color(0xFF1E293B).withValues(alpha: 0.92),
            borderRadius: BorderRadius.circular(30),
            border: Border.all(color: Colors.white.withValues(alpha: 0.18)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.35),
                blurRadius: 16,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildSwitcherButton(
                label: '3-Screen Showcase',
                icon: CupertinoIcons.square_grid_2x2_fill,
                mode: DeviceDisplayMode.threeScreenShowcase,
              ),
              _buildSwitcherButton(
                label: 'Interactive Phone',
                icon: CupertinoIcons.device_phone_portrait,
                mode: DeviceDisplayMode.interactivePhone,
              ),
              _buildSwitcherButton(
                label: 'Full Screen',
                icon: CupertinoIcons.fullscreen,
                mode: DeviceDisplayMode.fullWindow,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSwitcherButton({
    required String label,
    required IconData icon,
    required DeviceDisplayMode mode,
  }) {
    final isSelected = _mode == mode;
    return GestureDetector(
      onTap: () {
        setState(() {
          _mode = mode;
        });
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFF0C5A52) : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 14,
              color: isSelected ? Colors.white : Colors.white70,
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                color: isSelected ? Colors.white : Colors.white70,
                fontSize: 12,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPhoneContainer({
    required Widget child,
    required double width,
    required double height,
  }) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: Colors.black,
        borderRadius: BorderRadius.circular(50),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.55),
            blurRadius: 36,
            spreadRadius: 2,
            offset: const Offset(0, 16),
          ),
          BoxShadow(
            color: const Color(0xFF147D72).withValues(alpha: 0.14),
            blurRadius: 50,
            spreadRadius: 1,
          ),
        ],
        border: Border.all(
          color: const Color(0xFF334155),
          width: 3.5,
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(46),
        child: Stack(
          children: [
            // Internal Screen
            Positioned.fill(
              child: child,
            ),

            // Top Status Bar (9:41, Dynamic Island, Battery, Cellular)
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: 44,
              child: IgnorePointer(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        '9:41',
                        style: TextStyle(
                          color: Color(0xFF0F172A),
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.3,
                        ),
                      ),
                      // Dynamic Island
                      Container(
                        width: 95,
                        height: 25,
                        decoration: BoxDecoration(
                          color: Colors.black,
                          borderRadius: BorderRadius.circular(20),
                        ),
                      ),
                      Row(
                        children: const [
                          Icon(CupertinoIcons.antenna_radiowaves_left_right, size: 13, color: Color(0xFF0F172A)),
                          SizedBox(width: 4),
                          Icon(CupertinoIcons.wifi, size: 14, color: Color(0xFF0F172A)),
                          SizedBox(width: 5),
                          Icon(CupertinoIcons.battery_100, size: 17, color: Color(0xFF0F172A)),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // Apple Bottom Home Indicator Pill
            Positioned(
              bottom: 8,
              left: 0,
              right: 0,
              child: Center(
                child: Container(
                  width: 125,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.3),
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
