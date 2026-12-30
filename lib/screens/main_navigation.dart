import 'package:material_ui/material_ui.dart';
import 'home_screen.dart';
import 'book_list_screen.dart';
import 'book_form_screen.dart';

class MainNavigation extends StatefulWidget {
  const MainNavigation({super.key});

  @override
  State<MainNavigation> createState() => _MainNavigationState();
}

class _MainNavigationState extends State<MainNavigation> {
  static const Color _brandOrange = Color(0xFFD8795D);
  static const Color _orangeDeep = Color(0xFFB85D43);
  static const Color _brandBlack = Color(0xFF141312);
  static const Color _bgWhite = Color(0xFFFFFFFF);
  static const Color _inactiveGrey = Color(0xFF8E9299);

  int _selectedIndex = 0;
  int _refreshCounter = 0;

  void _pilihTab(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  Future<void> _bukaFormTambah() async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const BookFormScreen(),
      ),
    );

    if (result == true && mounted) {
      setState(() {
        _refreshCounter++;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bgWhite,
      extendBody: true, // Supaya navbar benar-benar mengambang di atas konten
      body: _selectedIndex == 0
          ? HomeScreen(key: ValueKey('home_$_refreshCounter'))
          : BookListScreen(
              key: ValueKey('list_$_refreshCounter'),
              onEdit: bukaFormEdit,
            ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Container(
            padding: const EdgeInsets.fromLTRB(8, 8, 8, 8),
            decoration: BoxDecoration(
              color: _brandBlack,
              borderRadius: BorderRadius.circular(100),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x26000000),
                  blurRadius: 18,
                  offset: Offset(0, 8),
                ),
              ],
            ),
            child: Row(
              children: [
                // Tab Home & Bacaan mengisi ruang kiri secara merata
                Expanded(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      _buildNavItem(
                        icon: Icons.home_outlined,
                        activeIcon: Icons.home_outlined,
                        label: 'Home',
                        isSelected: _selectedIndex == 0,
                        onTap: () => _pilihTab(0),
                      ),
                      _buildNavItem(
                        icon: Icons.menu_book_outlined,
                        activeIcon: Icons.menu_book_outlined,
                        label: 'Bacaan',
                        isSelected: _selectedIndex == 1,
                        onTap: () => _pilihTab(1),
                      ),
                    ],
                  ),
                ),

                // Tombol pil "+ Tambah" di sisi kanan
                Material(
                  color: _brandOrange,
                  borderRadius: BorderRadius.circular(100),
                  child: InkWell(
                    onTap: _bukaFormTambah,
                    borderRadius: BorderRadius.circular(100),
                    splashColor: _orangeDeep,
                    highlightColor: _orangeDeep,
                    child: const Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 12,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.add,
                            color: _bgWhite,
                            size: 20,
                          ),
                          SizedBox(width: 6),
                          Text(
                            'Tambah',
                            style: TextStyle(
                              color: _bgWhite,
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildNavItem({
    required IconData icon,
    required IconData activeIcon,
    required String label,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    final color = isSelected ? _bgWhite : _inactiveGrey;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(100),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                isSelected ? activeIcon : icon,
                color: color,
                size: 22,
              ),
              const SizedBox(width: 7),
              Text(
                label,
                style: TextStyle(
                  color: color,
                  fontSize: 15,
                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}