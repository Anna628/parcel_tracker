import 'package:flutter/material.dart';

import '../l10n/strings.dart';
import '../theme/app_palette.dart';
import 'parcel_form_screen.dart';
import 'parcels_screen.dart';
import 'profile_screen.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    return Scaffold(
      backgroundColor: context.palette.background,
      body: Stack(
        children: [
          IndexedStack(index: _tab, children: const [ParcelsScreen(), ProfileScreen()]),
          if (_tab == 0)
            Positioned(
              right: 26,
              bottom: 123 + bottomInset,
              child: _AddButton(
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const ParcelFormScreen()),
                ),
              ),
            ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 26 + bottomInset,
            child: Center(
              child: _BottomNav(
                index: _tab,
                onChanged: (i) => setState(() => _tab = i),
                items: [
                  (Icons.inventory_2_outlined, s.boxes),
                  (Icons.person_outline_rounded, s.profile),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AddButton extends StatelessWidget {
  const _AddButton({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      shape: const CircleBorder(),
      elevation: 3,
      shadowColor: AppPalette.greenDark.withValues(alpha: 0.4),
      child: Ink(
        width: 64,
        height: 64,
        decoration: const BoxDecoration(shape: BoxShape.circle, gradient: AppPalette.fabGradient),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: const Icon(Icons.add_rounded, color: Colors.white, size: 38),
        ),
      ),
    );
  }
}

class _BottomNav extends StatelessWidget {
  const _BottomNav({required this.index, required this.onChanged, required this.items});

  final int index;
  final ValueChanged<int> onChanged;
  final List<(IconData, String)> items;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 342,
      padding: const EdgeInsets.symmetric(horizontal: 60, vertical: 6),
      decoration: BoxDecoration(
        gradient: AppPalette.navGradient,
        borderRadius: BorderRadius.circular(48),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          for (var i = 0; i < items.length; i++)
            GestureDetector(
              onTap: () => onChanged(i),
              behavior: HitTestBehavior.opaque,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                height: 51,
                padding: const EdgeInsets.symmetric(horizontal: 18),
                decoration: BoxDecoration(
                  color: i == index ? Colors.white : Colors.transparent,
                  borderRadius: BorderRadius.circular(100),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(items[i].$1, size: 19, color: i == index ? Colors.black : Colors.white),
                    const SizedBox(height: 4),
                    Text(
                      items[i].$2,
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w500,
                        color: i == index ? Colors.black : Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
