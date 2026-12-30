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
  }) =>
      Itens(
        id: id,
        nome: nome ?? this.nome,
        categoria: categoria ?? this.categoria,
        tipoQuantidade: tipoQuantidade ?? this.tipoQuantidade,
        quantidade: quantidade ?? this.quantidade,
      );

  Map<String, dynamic> toMap() => {
        'id': id,
        'nome': nome,
        'categoria': categoria,
        'tipoQuantidade': tipoQuantidade,
        'quantidade': quantidade,
      };

  factory Itens.fromMap(Map<String, dynamic> map) {
    final rawId = map['id']?.toString().trim() ?? '';
    final nome = map['nome']?.toString() ?? '';
    final categoria = map['categoria']?.toString() ?? 'Geral';
    final idSeguro = rawId.isNotEmpty
        ? rawId
        : 'item_${categoria.hashCode}_${nome.hashCode}_${map.hashCode}';
    return Itens(
      id: idSeguro,
      nome: nome,
      categoria: categoria,
      tipoQuantidade: map['tipoQuantidade']?.toString() ?? 'UN',
      quantidade: (map['quantidade'] as num?)?.toDouble() ?? 1,
    );
  }
}
