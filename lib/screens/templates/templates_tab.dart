import 'package:flutter/material.dart';

const _bg = Color(0xFF0A0E17);
const _surface = Color(0xFF11161F);
const _border = Color(0xFF222A38);
const _text = Color(0xFFF8FAFC);
const _muted = Color(0xFF7C8899);

class Modelo {
  final String nome;
  final String categoria;
  final String tipo; // barcode | qr | texto
  final int usos;

  const Modelo({
    required this.nome,
    required this.categoria,
    required this.tipo,
    required this.usos,
  });
}

const _modelos = [
  Modelo(nome: 'Etiqueta de Produto', categoria: 'Produto', tipo: 'barcode', usos: 342),
  Modelo(nome: 'Preço Gôndola', categoria: 'Preço', tipo: 'texto', usos: 128),
  Modelo(nome: 'QR de Envio', categoria: 'Logística', tipo: 'qr', usos: 87),
  Modelo(nome: 'Validade', categoria: 'Alimento', tipo: 'texto', usos: 56),
  Modelo(nome: 'Patrimônio', categoria: 'Interno', tipo: 'barcode', usos: 41),
  Modelo(nome: 'Endereço de Remessa', categoria: 'Logística', tipo: 'qr', usos: 29),
];

class TemplatesTab extends StatefulWidget {
  const TemplatesTab({super.key});

  @override
  State<TemplatesTab> createState() => _TemplatesTabState();
}

class _TemplatesTabState extends State<TemplatesTab> {
  String _categoria = 'Todos';

  @override
  Widget build(BuildContext context) {
    const categorias = ['Todos', 'Produto', 'Preço', 'Logística', 'Alimento', 'Interno'];
    final filtrados = _categoria == 'Todos'
        ? _modelos
        : _modelos.where((m) => m.categoria == _categoria).toList();

    return SafeArea(
      child: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Modelos',
                    style: TextStyle(
                      color: _text,
                      fontSize: 28,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.7,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${_modelos.length} modelos disponíveis',
                    style: const TextStyle(color: _muted, fontSize: 14),
                  ),
                  const SizedBox(height: 20),
                  // Busca (visual)
                  Container(
                    height: 44,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: BoxDecoration(
                      color: _surface,
                      border: Border.all(color: _border),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Row(
                      children: [
                        Icon(Icons.search, color: _muted, size: 20),
                        SizedBox(width: 8),
                        Text(
                          'Buscar modelos...',
                          style: TextStyle(color: _muted, fontSize: 14),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: categorias.map((c) {
                        final active = c == _categoria;
                        return Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: GestureDetector(
                            onTap: () => setState(() => _categoria = c),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 7,
                              ),
                              decoration: BoxDecoration(
                                color: active ? _text : _surface,
                                border: Border.all(
                                  color: active ? _text : _border,
                                ),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                c,
                                style: TextStyle(
                                  color: active ? _bg : _muted,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                  const SizedBox(height: 18),
                ],
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
            sliver: SliverGrid(
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: 0.82,
              ),
              delegate: SliverChildBuilderDelegate(
                (context, i) => _ModeloCard(modelo: filtrados[i]),
                childCount: filtrados.length,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ModeloCard extends StatelessWidget {
  final Modelo modelo;
  const _ModeloCard({required this.modelo});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: _surface,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('${modelo.nome} — em breve'),
              backgroundColor: _surface,
              behavior: SnackBarBehavior.floating,
            ),
          );
        },
        child: Container(
          decoration: BoxDecoration(
            border: Border.all(color: _border),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(10),
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: _preview(),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      modelo.nome,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: _text,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        letterSpacing: -0.1,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        Text(
                          modelo.categoria,
                          style: const TextStyle(color: _muted, fontSize: 11),
                        ),
                        const Spacer(),
                        Text(
                          '${modelo.usos} usos',
                          style: const TextStyle(color: _muted, fontSize: 11),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _preview() {
    switch (modelo.tipo) {
      case 'barcode':
        return const Padding(
          padding: EdgeInsets.all(14),
          child: CustomPaint(painter: _BarcodePainter()),
        );
      case 'qr':
        return Padding(
          padding: const EdgeInsets.all(20),
          child: AspectRatio(
            aspectRatio: 1,
            child: CustomPaint(painter: _QRPainter()),
          ),
        );
      default:
        return Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(height: 5, width: 56, color: Colors.black),
              const SizedBox(height: 6),
              Container(height: 2, width: 40, color: Colors.grey.shade400),
              const SizedBox(height: 4),
              Container(height: 2, width: 48, color: Colors.grey.shade400),
              const SizedBox(height: 4),
              Container(height: 2, width: 32, color: Colors.grey.shade400),
              const SizedBox(height: 8),
              Container(height: 7, width: 34, color: Colors.black),
            ],
          ),
        );
    }
  }
}

class _BarcodePainter extends CustomPainter {
  const _BarcodePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = Colors.black;
    const widths = [2.0, 1.0, 3.0, 1.0, 2.0, 4.0, 1.0, 2.0, 1.0, 3.0, 2.0, 1.0];
    double x = size.width * 0.08;
    final end = size.width * 0.92;
    final barHeight = size.height * 0.75;
    final y = (size.height - barHeight) / 2;
    int i = 0;
    while (x < end && i < 200) {
      final w = widths[i % widths.length];
      if (i.isEven) {
        canvas.drawRect(Rect.fromLTWH(x, y, w, barHeight), paint);
      }
      x += w + 2;
      i++;
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _QRPainter extends CustomPainter {
  const _QRPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = Colors.black;
    final cell = size.width / 7;
    const pattern = [
      [1, 1, 1, 0, 1, 1, 1],
      [1, 0, 1, 0, 1, 0, 1],
      [1, 1, 1, 0, 1, 1, 1],
      [0, 0, 0, 1, 0, 0, 0],
      [1, 1, 1, 0, 1, 1, 1],
      [1, 0, 1, 0, 1, 0, 1],
      [1, 1, 1, 0, 1, 1, 1],
    ];
    for (int y = 0; y < 7; y++) {
      for (int x = 0; x < 7; x++) {
        if (pattern[y][x] == 1) {
          canvas.drawRect(
            Rect.fromLTWH(x * cell, y * cell, cell, cell),
            paint,
          );
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}