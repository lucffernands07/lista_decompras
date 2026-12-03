class Itens {
  final String id;
  final String nome;
  final String categoria;
  final String tipoQuantidade;
  final double quantidade;

  const Itens({
    required this.id,
    required this.nome,
    required this.categoria,
    required this.tipoQuantidade,
    required this.quantidade,
  });

  Itens copyWith({
    String? nome,
    String? categoria,
    String? tipoQuantidade,
    double? quantidade,
  }) {
    return Itens(
      id: id,
      nome: nome ?? this.nome,
      categoria: categoria ?? this.categoria,
      tipoQuantidade: tipoQuantidade ?? this.tipoQuantidade,
      quantidade: quantidade ?? this.quantidade,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'nome': nome,
        'categoria': categoria,
        'tipoQuantidade': tipoQuantidade,
        'quantidade': quantidade,
      };

  factory Itens.fromMap(Map<String, dynamic> map) => Itens(
        id: map['id']?.toString() ?? '',
        nome: map['nome']?.toString() ?? '',
        categoria: map['categoria']?.toString() ?? 'Geral',
        tipoQuantidade: map['tipoQuantidade']?.toString() ?? 'UN',
        quantidade: (map['quantidade'] as num?)?.toDouble() ?? 1,
      );
}
