import 'package:flutter/material.dart';

void main() {
  runApp(const ListaDeComprasApp());
}

class ListaDeComprasApp extends StatelessWidget {
  const ListaDeComprasApp({super.key});

  @override
  Widget build(BuildContext context) {
    const branco = Color(0xFFFFFFFF);
    const cinzaClaro = Color(0xFFF4F4F5);
    const cinzaBorda = Color(0xFFD4D4D8);
    const cinzaTexto = Color(0xFF52525B);
    const vermelho = Color(0xFFDC2626);

    return MaterialApp(
      title: 'Lista de Compras',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: branco,
        colorScheme: const ColorScheme.light(
          primary: vermelho,
          onPrimary: branco,
          surface: branco,
          onSurface: Color(0xFF18181B),
          surfaceContainerHighest: cinzaClaro,
          outlineVariant: cinzaBorda,
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: branco,
          foregroundColor: Color(0xFF18181B),
          elevation: 0,
          scrolledUnderElevation: 0,
          shape: Border(bottom: BorderSide(color: cinzaBorda)),
        ),
        navigationBarTheme: NavigationBarThemeData(
          backgroundColor: branco,
          indicatorColor: vermelho.withValues(alpha: 0.12),
          labelTextStyle: WidgetStateProperty.resolveWith((states) {
            final selected = states.contains(WidgetState.selected);
            return TextStyle(
              fontSize: 12,
              fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
              color: selected ? vermelho : cinzaTexto,
            );
          }),
          iconTheme: WidgetStateProperty.resolveWith((states) {
            final selected = states.contains(WidgetState.selected);
            return IconThemeData(
              color: selected ? vermelho : cinzaTexto,
            );
          }),
        ),
      ),
      home: const TelaPrincipal(),
    );
  }
}

class TelaPrincipal extends StatefulWidget {
  const TelaPrincipal({super.key});

  @override
  State<TelaPrincipal> createState() => _TelaPrincipalState();
}

class _TelaPrincipalState extends State<TelaPrincipal> {
  int _indiceAtual = 0;

  static const List<Widget> _abas = [
    Center(child: Text('Lista — em construção')),
    Center(child: Text('Calculadora — em construção')),
    Center(child: Text('Configurações — em construção')),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Lista de Compras',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      body: _abas[_indiceAtual],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _indiceAtual,
        onDestinationSelected: (novoIndice) {
          setState(() => _indiceAtual = novoIndice);
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.checklist_outlined),
            selectedIcon: Icon(Icons.checklist),
            label: 'Lista',
          ),
          NavigationDestination(
            icon: Icon(Icons.calculate_outlined),
            selectedIcon: Icon(Icons.calculate),
            label: 'Calculadora',
          ),
          NavigationDestination(
            icon: Icon(Icons.settings_outlined),
            selectedIcon: Icon(Icons.settings),
            label: 'Configurações',
          ),
        ],
      ),
    );
  }
}
