class Empresa {
  final String id;
  final String nome;
  final String plano;
  final String cnpj;
  final int totalEtiquetas;
  final int totalImpressoes;
  final int totalModelos;

  Empresa({
    required this.id,
    required this.nome,
    this.plano = 'Pro',
    this.cnpj = '12.345.678/0001-90',
    this.totalEtiquetas = 0,
    this.totalImpressoes = 0,
    this.totalModelos = 0,
  });

  factory Empresa.fromJson(Map<String, dynamic> json) {
    return Empresa(
      id: json['empresa_id']?.toString() ?? json['cod_empresa']?.toString() ?? '',
      nome: json['empresa_nome']?.toString() ?? 'Minha Empresa',
    );
  }

  String get iniciais {
    final parts = nome.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty) return '?';
    if (parts.length == 1) {
      return parts[0].isNotEmpty ? parts[0].substring(0, 1).toUpperCase() : '?';
    }
    final p1 = parts[0].isNotEmpty ? parts[0].substring(0, 1) : '';
    final p2 = parts.last.isNotEmpty ? parts.last.substring(0, 1) : '';
    return (p1 + p2).toUpperCase();
  }
}