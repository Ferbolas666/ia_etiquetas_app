class Usuario {
  final String id;
  final String nome;
  final String email;
  final String perfil;
  final String? cozinhaId;

  Usuario({
    required this.id,
    required this.nome,
    required this.email,
    required this.perfil,
    this.cozinhaId,
  });

  factory Usuario.fromJson(Map<String, dynamic> json) {
    return Usuario(
      id: json['id']?.toString() ?? '',
      nome: json['nome'] ?? '',
      email: json['email'] ?? '',
      perfil: json['perfil'] ?? 'operador',
      cozinhaId: json['cozinha_id'] as String?,
    );
  }

  String get primeiroNome {
    final parts = nome.trim().split(RegExp(r'\s+'));
    return parts.isNotEmpty ? parts.first : nome;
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
