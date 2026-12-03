import 'package:flutter/material.dart';

class MenuConfig extends StatelessWidget {
  final List<String> tiposQuantidade;
  final TextEditingController controladorNovoTipo;
  final VoidCallback aoAdicionarTipo;

  const MenuConfig({
    super.key,
    required this.tiposQuantidade,
    required this.controladorNovoTipo,
    required this.aoAdicionarTipo,
  });

  @override
  Widget build(BuildContext context) {
    const branco = Color(0xFFFFFFFF);
    const cinzaClaro = Color(0xFFF4F4F5);
    const cinzaBorda = Color(0xFFD4D4D8);
    const cinzaTexto = Color(0xFF52525B);
    const vermelho = Color(0xFFDC2626);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: branco,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: cinzaBorda),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Tipos de quantidade',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 4),
              const Text(
                'Unidades disponíveis ao adicionar itens na lista.',
                style: TextStyle(fontSize: 13, color: cinzaTexto),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: tiposQuantidade
                    .map(
                      (tipo) => Chip(
                        label: Text(
                          tipo,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        backgroundColor: cinzaClaro,
                        side: const BorderSide(color: cinzaBorda),
                      ),
                    )
                    .toList(),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: controladorNovoTipo,
                      textCapitalization: TextCapitalization.characters,
                      decoration: InputDecoration(
                        labelText: 'Novo tipo',
                        hintText: 'Ex.: FD, LT, ML',
                        isDense: true,
                        filled: true,
                        fillColor: cinzaClaro,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: const BorderSide(color: cinzaBorda),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    onPressed: aoAdicionarTipo,
                    style: FilledButton.styleFrom(
                      backgroundColor: vermelho,
                      foregroundColor: branco,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: const Text('Adicionar'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}
