import 'package:flutter/material.dart';
import '../models/posto_model.dart';

class CompararScreen extends StatefulWidget {
  final List<Posto> postos;

  const CompararScreen({super.key, required this.postos});

  @override
  State<CompararScreen> createState() => _CompararScreenState();
}

class _CompararScreenState extends State<CompararScreen> {
  String _combustivelSelecionado = 'Gasolina';

  @override
  Widget build(BuildContext context) {
    // Ordenação dos postos do menor para o maior preço
    List<Posto> ordenados = List.from(widget.postos);
    ordenados.sort((a, b) {
      double pA = a.combustiveis
          .firstWhere((c) => c.nome.contains(_combustivelSelecionado), orElse: () => Combustivel(nome: '', preco: 999.0))
          .preco;
      double pB = b.combustiveis
          .firstWhere((c) => c.nome.contains(_combustivelSelecionado), orElse: () => Combustivel(nome: '', preco: 999.0))
          .preco;
      return pA.compareTo(pB);
    });

    double menorPreco = ordenados.isNotEmpty && ordenados.first.combustiveis.isNotEmpty
        ? ordenados.first.combustiveis.firstWhere((c) => c.nome.contains(_combustivelSelecionado), orElse: () => Combustivel(nome: '', preco: 5.79)).preco
        : 5.79;
    double maiorPreco = 5.99;
    double economiaMax = maiorPreco - menorPreco;

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: AppBar(
        title: const Text('Comparar Preços', style: TextStyle(color: Colors.black87, fontWeight: FontWeight.bold)),
        backgroundColor: Colors.white,
        elevation: 0,
      ),
      body: Column(
        children: [
          // Seleção de Combustível
          Container(
            color: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: ['Gasolina', 'Etanol', 'Diesel', 'GNV'].map((tipo) {
                bool sel = _combustivelSelecionado == tipo;
                return ChoiceChip(
                  label: Text(tipo),
                  selected: sel,
                  selectedColor: Colors.green,
                  labelStyle: TextStyle(color: sel ? Colors.white : Colors.black87),
                  onSelected: (val) {
                    if (val) setState(() => _combustivelSelecionado = tipo);
                  },
                );
              }).toList(),
            ),
          ),
          const Divider(height: 1),

          // Resumo de Economia
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildStat('Menor Preço', 'R\$ ${menorPreco.toStringAsFixed(2)}', Colors.green),
                _buildStat('Maior Preço', 'R\$ ${maiorPreco.toStringAsFixed(2)}', Colors.red),
                _buildStat('Economia Máx.', 'R\$ ${economiaMax.toStringAsFixed(2)}', Colors.black87),
              ],
            ),
          ),

          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('$_combustivelSelecionado Comum', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                Text('${ordenados.length} postos', style: const TextStyle(color: Colors.grey)),
              ],
            ),
          ),
          const SizedBox(height: 10),

          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: ordenados.length,
              itemBuilder: (context, index) {
                final posto = ordenados[index];
                final comb = posto.combustiveis.firstWhere(
                  (c) => c.nome.contains(_combustivelSelecionado),
                  orElse: () => Combustivel(nome: _combustivelSelecionado, preco: menorPreco + (index * 0.05)),
                );
                final dif = comb.preco - menorPreco;
                bool isMelhor = index == 0;

                return Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  shape: RoundedRectangleBorder(
                    side: isMelhor ? const BorderSide(color: Colors.green, width: 1.5) : BorderSide.none,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            CircleAvatar(
                              backgroundColor: isMelhor ? Colors.green : Colors.grey.shade200,
                              radius: 16,
                              child: Text('${index + 1}º', style: TextStyle(color: isMelhor ? Colors.white : Colors.black87, fontSize: 12)),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(posto.nome, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                                  if (isMelhor)
                                    const Text('Melhor preço!', style: TextStyle(color: Colors.green, fontSize: 12, fontWeight: FontWeight.bold)),
                                ],
                              ),
                            ),
                            Text('R\$ ${comb.preco.toStringAsFixed(2)}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                          ],
                        ),
                        if (!isMelhor) ...[
                          const SizedBox(height: 8),
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(color: Colors.red.shade50, borderRadius: BorderRadius.circular(8)),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text('Você pagaria a mais:', style: TextStyle(color: Colors.red, fontSize: 12)),
                                Text('R\$ ${dif.toStringAsFixed(2)}/L', style: const TextStyle(color: Colors.red, fontWeight: FontWeight.bold, fontSize: 12)),
                              ],
                            ),
                          )
                        ]
                      ],
                    ),
                  ),
                );
              },
            ),
          )
        ],
      ),
    );
  }

  Widget _buildStat(String label, String valor, Color cor) {
    return Column(
      children: [
        Text(label, style: const TextStyle(fontSize: 12, color: Colors.grey)),
        const SizedBox(height: 4),
        Text(valor, style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: cor)),
      ],
    );
  }
}