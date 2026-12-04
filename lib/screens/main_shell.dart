import 'package:flutter/material.dart';

import '../models/sessao.dart';
import '../services/modelos_service.dart';
import 'home/home_screen.dart';
import 'templates/templates_tab.dart';
import 'scanner/scanner_tab.dart';
import 'perfil/perfil_tab.dart';

const _bg = Color(0xFF0A0E17);
const _surface = Color(0xFF11161F);
const _border = Color(0xFF222A38);
const _text = Color(0xFFF8FAFC);
const _muted = Color(0xFF7C8899);

class MainShell extends StatefulWidget {
  final Sessao sessao;
  final ModelosService? modelosService;
  const MainShell({super.key, required this.sessao, this.modelosService});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _index = 0;
  int? _totalModelos;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      body: IndexedStack(
        index: _index,
        children: [
          HomeScreen(sessao: widget.sessao, totalModelos: _totalModelos),
          TemplatesTab(
            sessao: widget.sessao,
            ativo: _index == 1,
            service: widget.modelosService,
            onCarregado: (total) => setState(() => _totalModelos = total),
          ),
          const ScannerTab(),
          PerfilTab(sessao: widget.sessao),
        ],
      ),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: _surface,
          border: Border(top: BorderSide(color: _border, width: 1)),
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
            child: Row(
              children: [
                _NavItem(
                  icon: Icons.home_outlined,
                  activeIcon: Icons.home_rounded,
                  label: 'Início',
                  active: _index == 0,
                  onTap: () => setState(() => _index = 0),
                ),
                _NavItem(
                  icon: Icons.dashboard_customize_outlined,
                  activeIcon: Icons.dashboard_customize,
                  label: 'Modelos',
                  active: _index == 1,
                  onTap: () => setState(() => _index = 1),
                ),
                _NavItem(
                  icon: Icons.qr_code_scanner,
                  activeIcon: Icons.qr_code_scanner,
                  label: 'Scanner',
                  active: _index == 2,
                  onTap: () => setState(() => _index = 2),
                ),
                _NavItem(
                  icon: Icons.person_outline,
                  activeIcon: Icons.person,
                  label: 'Perfil',
                  active: _index == 3,
                  onTap: () => setState(() => _index = 3),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  final IconData icon;
  final IconData activeIcon;
  final String label;
  final bool active;
  final VoidCallback onTap;

  const _NavItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = active ? _text : _muted;
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(active ? activeIcon : icon, color: color, size: 22),
              const SizedBox(height: 3),
              Text(
                label,
                style: TextStyle(
                  color: color,
                  fontSize: 11,
                  fontWeight: active ? FontWeight.w600 : FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
