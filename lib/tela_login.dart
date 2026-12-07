import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'auth_google.dart';

class TelaLogin extends StatefulWidget {
  final AuthGoogle authGoogle;
  final VoidCallback? aoEntrar;

  const TelaLogin({
    super.key,
    required this.authGoogle,
    this.aoEntrar,
  });

  @override
  State<TelaLogin> createState() => _TelaLoginState();
}

class _TelaLoginState extends State<TelaLogin> {
  User? _usuarioAtual;
  bool _carregandoLogin = false;

  @override
  void initState() {
    super.initState();
    _usuarioAtual = widget.authGoogle.usuarioAtual;
  }

  Future<void> _aoClicarEntrar() async {
    if (_carregandoLogin) return;
    setState(() => _carregandoLogin = true);
    try {
      final user = await widget.authGoogle.entrarComGoogle();
      if (!mounted) return;
      setState(() => _usuarioAtual = user);
      if (user != null) {
        widget.aoEntrar?.call();
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Falha ao entrar com Google: $e')),
      );
    } finally {
      if (mounted) {
        setState(() => _carregandoLogin = false);
      }
    }
  }

  Future<void> _aoClicarSair() async {
    if (_carregandoLogin) return;
    setState(() => _carregandoLogin = true);
    try {
      await widget.authGoogle.sairDaConta();
      if (!mounted) return;
      setState(() => _usuarioAtual = null);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erro ao sair da conta: $e')),
      );
    } finally {
      if (mounted) {
        setState(() => _carregandoLogin = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final logado = _usuarioAtual != null;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Entrar com Google'),
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 400),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  logado ? Icons.verified_user : Icons.account_circle_outlined,
                  size: 72,
                  color: tema.colorScheme.primary,
                ),
                const SizedBox(height: 16),
                Text(
                  logado
                      ? (_usuarioAtual!.displayName ?? 'Conta conectada')
                      : 'Acesse sua conta Google',
                  style: tema.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Text(
                  logado
                      ? (_usuarioAtual!.email ?? '')
                      : 'Sincronize e identifique sua sessão na Lista de Compras.',
                  style: tema.textTheme.bodyMedium,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 28),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: FilledButton.icon(
                    onPressed: _carregandoLogin
                        ? null
                        : (logado ? _aoClicarSair : _aoClicarEntrar),
                    icon: _carregandoLogin
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Icon(logado ? Icons.logout : Icons.login),
                    label: Text(
                      _carregandoLogin
                          ? 'Aguarde...'
                          : (logado ? 'Sair da conta' : 'Continuar com Google'),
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
}
