import 'package:flutter/material.dart';
import '../models/posto_model.dart';

class DetalhesPostoScreen extends StatelessWidget {
  final Posto posto;
  final double distanciaKm;

  const DetalhesPostoScreen({
    super.key,
    required this.posto,
    this.distanciaKm = 0.5,
  });

  @override
  Widget build(BuildContext context) {
    // Tratamento seguro para campos opcionais do modelo
    final double avaliacaoExibicao = (posto as dynamic).avaliacao ?? 4.5;
    final int totalAvaliacoesExibicao = (posto as dynamic).totalAvaliacoes ?? 124;
    final String telefoneExibicao = (posto as dynamic).telefone ?? '(86) 3221-4455';
    final String horarioExibicao = (posto as dynamic).horario ?? '24 horas';

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: AppBar(
        title: const Text(
          'Detalhes do Posto',
          style: TextStyle(color: Colors.black87, fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black87),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.star_border, color: Colors.black54),
            onPressed: () {},
          )
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              posto.nome,
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                const Icon(Icons.location_on_outlined, size: 16, color: Colors.grey),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    '${posto.endereco} - ${posto.bairro}',
                    style: const TextStyle(color: Colors.grey),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                const Icon(Icons.star, size: 18, color: Colors.amber),
                const SizedBox(width: 4),
                Text(
                  '$avaliacaoExibicao ($totalAvaliacoesExibicao avaliações)',
                  style: const TextStyle(fontWeight: FontWeight.w500),
                ),
                const SizedBox(width: 16),
                const Icon(Icons.near_me_outlined, size: 16, color: Colors.green),
                const SizedBox(width: 4),
                Text(
                  '${distanciaKm.toStringAsFixed(1)} km',
                  style: const TextStyle(color: Colors.green, fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const SizedBox(height: 24),

            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Preços de Combustível',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                Text(
                  'Atualizado recentemente',
                  style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ...posto.combustiveis.map((c) => _buildCardPreco(c)).toList(),

            const SizedBox(height: 24),
            const Text(
              'Informações',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            ListTile(
              leading: const Icon(Icons.phone_outlined, color: Colors.grey),
              title: Text(telefoneExibicao),
              contentPadding: EdgeInsets.zero,
            ),
            ListTile(
              leading: const Icon(Icons.access_time, color: Colors.grey),
              title: Text(horarioExibicao),
              contentPadding: EdgeInsets.zero,
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF0052FF),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                icon: const Icon(Icons.navigation, color: Colors.white),
                label: const Text(
                  'Navegar até o Posto',
                  style: TextStyle(color: Colors.white, fontSize: 16),
                ),
                onPressed: () {
                  // Retorna o posto selecionado para a HomeScreen traçar a rota interna
                  Navigator.pop(context, posto);
                },
              ),
            )
          ],
        ),
      ),
    );
  }

  Widget _buildCardPreco(Combustivel comb) {
    double variacao = (comb as dynamic).variacao ?? 0.0;
    bool emQueda = variacao <= 0;

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      elevation: 0,
      color: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.green.shade50,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.local_gas_station, color: Colors.green),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(comb.nome, style: const TextStyle(color: Colors.grey, fontSize: 13)),
                  Text(
                    'R\$ ${comb.preco.toStringAsFixed(2)}',
                    style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
            ),
            Row(
              children: [
                Icon(
                  emQueda ? Icons.trending_down : Icons.trending_up,
                  color: emQueda ? Colors.green : Colors.red,
                  size: 18,
                ),
                const SizedBox(width: 4),
                Text(
                  '${variacao > 0 ? "+" : ""}${variacao.toStringAsFixed(2)}',
                  style: TextStyle(
                    color: emQueda ? Colors.green : Colors.red,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            )
          ],
        ),
      ),
    );
  }
}