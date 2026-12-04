import 'dart:math' as math;

import '../models/modelo_etiqueta.dart';

class CampoEtiqueta {
  final String chave;
  final String rotulo;
  final String valorInicial;

  const CampoEtiqueta({
    required this.chave,
    required this.rotulo,
    required this.valorInicial,
  });
}

Map<String, dynamic>? _mapa(Object? value) =>
    value is Map ? Map<String, dynamic>.from(value) : null;

List<Map<String, dynamic>> _elementos(ModeloEtiqueta modelo) {
  final raw = modelo.layoutJson?['elementos'];
  if (raw is! List) return [];
  return raw.map(_mapa).whereType<Map<String, dynamic>>().toList();
}

String _chaveCampo(Map<String, dynamic> elemento, int index) {
  switch (elemento['type']) {
    case 'system':
      return elemento['field'] is String ? elemento['field'] as String : '';
    case 'custom':
      return 'custom_${index + 1}';
    case 'qr':
      return 'qrcode';
    default:
      return 'texto_${index + 1}';
  }
}

String _rotuloSistema(String field) =>
    const {
      'product': 'Produto',
      'lot': 'Lote',
      'handling': 'Manipulação',
      'expiry': 'Validade',
      'storage': 'Conservação',
      'owner': 'Resp.',
    }[field] ??
    field;

List<CampoEtiqueta> camposEditaveisModelo(ModeloEtiqueta modelo) {
  final campos = <CampoEtiqueta>[];
  final elementos = _elementos(modelo);
  for (var index = 0; index < elementos.length; index++) {
    final elemento = elementos[index];
    final type = elemento['type'];
    if (type != 'text' &&
        type != 'system' &&
        type != 'custom' &&
        type != 'qr') {
      continue;
    }
    final key = _chaveCampo(elemento, index);
    if (key.isEmpty) continue;
    final label = switch (type) {
      'system' => _rotuloSistema(key),
      'custom' =>
        '${elemento['label'] is String ? elemento['label'] : 'Campo'}',
      'qr' => 'Conteúdo do QR Code',
      _ => 'Texto ${index + 1}',
    };
    campos.add(
      CampoEtiqueta(
        chave: key,
        rotulo: label,
        valorInicial: elemento['text'] is String
            ? elemento['text'] as String
            : '',
      ),
    );
  }
  return campos;
}

double _numero(Object? value, [double fallback = 0]) =>
    value is num ? value.toDouble() : fallback;

({double start, double end}) _insets(double start, double end, double length) {
  final total = start + end;
  if (total <= 0) return (start: 0, end: 0);
  final scale = math.min(1, math.max(0, length - 0.125) / total);
  return (start: start * scale, end: end * scale);
}

String _zplEscape(Object? value) {
  var text = (value ?? '').toString();
  const replacements = {
    'á': 'a',
    'à': 'a',
    'â': 'a',
    'ã': 'a',
    'ä': 'a',
    'Á': 'A',
    'À': 'A',
    'Â': 'A',
    'Ã': 'A',
    'Ä': 'A',
    'é': 'e',
    'è': 'e',
    'ê': 'e',
    'ë': 'e',
    'É': 'E',
    'È': 'E',
    'Ê': 'E',
    'Ë': 'E',
    'í': 'i',
    'ì': 'i',
    'î': 'i',
    'ï': 'i',
    'Í': 'I',
    'Ì': 'I',
    'Î': 'I',
    'Ï': 'I',
    'ó': 'o',
    'ò': 'o',
    'ô': 'o',
    'õ': 'o',
    'ö': 'o',
    'Ó': 'O',
    'Ò': 'O',
    'Ô': 'O',
    'Õ': 'O',
    'Ö': 'O',
    'ú': 'u',
    'ù': 'u',
    'û': 'u',
    'ü': 'u',
    'Ú': 'U',
    'Ù': 'U',
    'Û': 'U',
    'Ü': 'U',
    'ç': 'c',
    'Ç': 'C',
  };
  for (final entry in replacements.entries) {
    text = text.replaceAll(entry.key, entry.value);
  }
  return text.replaceAll(RegExp(r'[\^~\\]'), '');
}

String gerarZpl(ModeloEtiqueta modelo, Map<String, String> valores) {
  final elementos = _elementos(modelo);
  if (elementos.isEmpty) {
    throw const FormatException('Este modelo não possui elementos de layout.');
  }

  final widthMm = modelo.larguraMm;
  final heightMm = modelo.alturaMm;
  final cortes = _mapa(modelo.layoutJson?['cortes_mm']) ?? const {};
  final left = _numero(cortes['left']);
  final right = _numero(cortes['right']);
  final top = _numero(cortes['top']);
  final bottom = _numero(cortes['bottom']);
  final horizontal = _insets(left, right, widthMm);
  final vertical = _insets(top, bottom, heightMm);
  const dotsPerMm = 8.0;
  final pw = (widthMm * dotsPerMm).round();
  final ll = (heightMm * dotsPerMm).round();
  final leftInset = math.min((horizontal.start * dotsPerMm).round(), pw - 1);
  final rightInset = math.min(
    (horizontal.end * dotsPerMm).round(),
    pw - leftInset - 1,
  );
  final topInset = math.min((vertical.start * dotsPerMm).round(), ll - 1);
  final bottomInset = math.min(
    (vertical.end * dotsPerMm).round(),
    ll - topInset - 1,
  );
  final printableW = math.max(1, pw - leftInset - rightInset);
  final printableH = math.max(1, ll - topInset - bottomInset);
  final parts = <String>['^XA', '^CI0', '^PW$pw', '^LL$ll', '^LH0,0'];

  for (var index = 0; index < elementos.length; index++) {
    final elemento = elementos[index];
    final type = elemento['type'];
    final x = leftInset + (_numero(elemento['x']) / 100 * printableW).round();
    final y = topInset + (_numero(elemento['y']) / 100 * printableH).round();
    final boxW = math.max(
      1,
      math.min(
        (_numero(elemento['w']) / 100 * printableW).round(),
        pw - rightInset - x,
      ),
    );
    final boxH = math.max(
      1,
      math.min(
        (_numero(elemento['h']) / 100 * printableH).round(),
        ll - bottomInset - y,
      ),
    );

    if (type == 'line') {
      parts.add('^FO$x,${y + (boxH / 2).round()}^GB$boxW,2,2^FS');
      continue;
    }
    if (type == 'rect') {
      parts.add('^FO$x,$y^GB$boxW,$boxH,2^FS');
      continue;
    }
    if (type == 'qr') {
      final magnitude = math.max(1, math.min(10, math.min(boxW, boxH) ~/ 29));
      final content = _zplEscape(
        valores[_chaveCampo(elemento, index)] ?? elemento['text'] ?? 'SANTAFE',
      );
      parts.add('^FO$x,$y^BQN,2,$magnitude^FDQA,$content^FS');
      continue;
    }

    String text;
    if (type == 'custom') {
      final label = _zplEscape(elemento['label']);
      final value = _zplEscape(
        valores[_chaveCampo(elemento, index)] ?? elemento['text'],
      );
      text = '$label: $value';
    } else if (type == 'system') {
      final key = _chaveCampo(elemento, index);
      final value = _zplEscape(valores[key] ?? elemento['text']);
      text = '${_zplEscape(_rotuloSistema(key))}: $value';
    } else if (type == 'text') {
      text = _zplEscape(
        valores[_chaveCampo(elemento, index)] ?? elemento['text'],
      );
    } else {
      continue;
    }
    if (text.isEmpty) {
      continue;
    }

    final requestedFont = ((_numero(elemento['size'], 4) / 100) * pw * 0.9)
        .round();
    final widthFont = (boxW / (text.length * 0.6)).floor();
    final font = math.max(8, math.min(requestedFont, widthFont));
    final lineHeight = (font * 1.2).round();
    final maxLines = math.max(1, boxH ~/ lineHeight);
    final align = elemento['align'];
    final justify = align == 'center'
        ? 'C'
        : align == 'right'
        ? 'R'
        : 'L';
    final lines = math.min(
      maxLines,
      math.max(1, (text.length * font * 0.6 / boxW).ceil()),
    );
    final yText = y + math.max(0, ((boxH - lines * lineHeight) / 2).round());
    final field = '^FB$boxW,$maxLines,0,$justify,0^FD$text^FS';
    final command = '^FO$x,$yText^A0N,$font,$font$field';
    parts.add(command);
    if (elemento['bold'] == true) {
      parts.add('^FO${x + 1},$yText^A0N,$font,$font$field');
    }
  }

  parts.add('^XZ');
  return parts.join();
}
