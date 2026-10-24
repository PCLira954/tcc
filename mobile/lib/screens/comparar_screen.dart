import 'package:flutter/material.dart';
import '../models/posto_model.dart';

class CompararScreen extends StatefulWidget {
  final List<Posto> postos;

  const CompararScreen({super.key, required this.postos});

  @override
  State<CompararScreen> createState() => _CompararScreenState();
}

class _CompararScreenState extends State<CompararScreen> {
  // Define o valor inicial exato
  String _combustivelSelecionado = 'Gasolina Comum';

  // Lista com todos os tipos cadastrados no banco de dados
  final List<String> _tiposCombustivel = [
    'Gasolina Comum',
    'Gasolina Aditivada',
    'Etanol',
    'Diesel S10'
  ];

  @override
  Widget build(BuildContext context) {
    String filtro = _combustivelSelecionado.toLowerCase();

    // 1. Filtra postos que contêm EXATAMENTE o tipo de combustível (== em vez de .contains)
    List<Posto> postosComCombustivel = widget.postos.where((p) {
      return p.combustiveis.any((c) => c.nome.toLowerCase() == filtro);
    }).toList();

    // 2. Ordena do menor para o maior preço usando a comparação exata
    postosComCombustivel.sort((a, b) {
      double precoA = a.combustiveis
          .firstWhere((c) => c.nome.toLowerCase() == filtro)
          .preco;
      double precoB = b.combustiveis
          .firstWhere((c) => c.nome.toLowerCase() == filtro)
          .preco;
      return precoA.compareTo(precoB);
    });

    // 3. Cálculos Dinâmicos das Estatísticas
    double menorPreco = 0.0;
    double maiorPreco = 0.0;

    if (postosComCombustivel.isNotEmpty) {
      menorPreco = postosComCombustivel.first.combustiveis
          .firstWhere((c) => c.nome.toLowerCase() == filtro)
          .preco;

      maiorPreco = postosComCombustivel.last.combustiveis
          .firstWhere((c) => c.nome.toLowerCase() == filtro)
          .preco;
    }

    double economiaMax = maiorPreco - menorPreco;

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: AppBar(
        title: const Text('Comparar Preços', style: TextStyle(color: Colors.black87, fontWeight: FontWeight.bold)),
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.black87),
      ),
      body: Column(
        children: [
          // Seleção de Combustível com rolagem horizontal (Scroll)
          Container(
            color: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            width: double.infinity,
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: _tiposCombustivel.map((tipo) {
                  bool sel = _combustivelSelecionado == tipo;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8.0),
                    child: ChoiceChip(
                      label: Text(tipo),
                      selected: sel,
                      selectedColor: const Color(0xFF0052FF),
                      labelStyle: TextStyle(
                        color: sel ? Colors.white : Colors.black87, 
                        fontWeight: FontWeight.bold
                      ),
                      onSelected: (val) {
                        if (val) setState(() => _combustivelSelecionado = tipo);
                      },
                    ),
                  );
                }).toList(),
              ),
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
                Text(_combustivelSelecionado, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                Text('${postosComCombustivel.length} postos', style: const TextStyle(color: Colors.grey)),
              ],
            ),
          ),
          const SizedBox(height: 10),

          // Lista de Postos Comparados
          Expanded(
            child: postosComCombustivel.isEmpty
                ? Center(
                    child: Text(
                      'Nenhum posto encontrado para $_combustivelSelecionado',
                      style: const TextStyle(color: Colors.grey),
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: postosComCombustivel.length,
                    itemBuilder: (context, index) {
                      final posto = postosComCombustivel[index];
                      // Busca exata pelo nome do combustível
                      final comb = posto.combustiveis.firstWhere(
                        (c) => c.nome.toLowerCase() == filtro,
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
                                    child: Text(
                                      '${index + 1}º',
                                      style: TextStyle(color: isMelhor ? Colors.white : Colors.black87, fontSize: 12, fontWeight: FontWeight.bold),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(posto.nome, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                                        Text(posto.endereco, style: const TextStyle(color: Colors.grey, fontSize: 12)),
                                        if (isMelhor)
                                          const Text('Melhor preço!', style: TextStyle(color: Colors.green, fontSize: 12, fontWeight: FontWeight.bold)),
                                      ],
                                    ),
                                  ),
                                  Column(
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    children: [
                                      Text('R\$ ${comb.preco.toStringAsFixed(2)}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                                      Text(comb.nome, style: const TextStyle(fontSize: 11, color: Colors.grey)),
                                    ],
                                  ),
                                ],
                              ),
                              if (!isMelhor && dif > 0) ...[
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