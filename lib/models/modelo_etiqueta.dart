class ModeloEtiqueta {
  final String id;
  final String codigo;
  final String nome;
  final double larguraMm;
  final double alturaMm;
  final bool ativo;
  final bool padrao;
  final String? cozinhaId;

  const ModeloEtiqueta({
    required this.id,
    required this.codigo,
    required this.nome,
    required this.larguraMm,
    required this.alturaMm,
    required this.ativo,
    required this.padrao,
    required this.cozinhaId,
  });

  factory ModeloEtiqueta.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final codigo = json['codigo'];
    final nome = json['nome'];
    final largura = json['largura_mm'];
    final altura = json['altura_mm'];
    final ativo = json['ativo'];
    final padrao = json['padrao'];
    final cozinha = json['cozinha_id'];
    if (id is! String ||
        id.isEmpty ||
        codigo is! String ||
        nome is! String ||
        largura is! num ||
        altura is! num ||
        ativo is! bool ||
        padrao is! bool ||
        (cozinha != null && cozinha is! String)) {
      throw const FormatException('Modelo de etiqueta inválido.');
    }
    return ModeloEtiqueta(
      id: id,
      codigo: codigo,
      nome: nome,
      larguraMm: largura.toDouble(),
      alturaMm: altura.toDouble(),
      ativo: ativo,
      padrao: padrao,
      cozinhaId: cozinha as String?,
    );
  }
}
