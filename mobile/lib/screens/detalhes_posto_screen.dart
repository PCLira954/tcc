import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import '../models/posto_model.dart';
import '../services/posto_service.dart';

class DetalhesPostoScreen extends StatefulWidget {
  final Posto posto;
  final double distanciaKm;

  const DetalhesPostoScreen({
    super.key,
    required this.posto,
    this.distanciaKm = 0.5,
  });

  @override
  State<DetalhesPostoScreen> createState() => _DetalhesPostoScreenState();
}

class _DetalhesPostoScreenState extends State<DetalhesPostoScreen> {
  final ImagePicker _picker = ImagePicker();

  void _abrirModalAtualizarPreco(Combustivel comb) {
    final controller = TextEditingController(text: comb.preco.toStringAsFixed(2));
    final formKey = GlobalKey<FormState>();
    XFile? imagemComprovante;
    bool carregando = false;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            Future<void> selecionarFoto(ImageSource source) async {
              try {
                final XFile? photo = await _picker.pickImage(
                  source: source,
                  imageQuality: 40,
                  maxWidth: 600,
                );
                if (photo != null) {
                  setModalState(() {
                    imagemComprovante = photo;
                  });
                }
              } catch (e) {
                print('Erro ao selecionar foto: $e');
              }
            }

            return AlertDialog(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              title: Text('Atualizar ${comb.nome}', style: const TextStyle(fontWeight: FontWeight.bold)),
              content: SizedBox(
                width: MediaQuery.of(context).size.width * 0.8, // Evita estouro de largura intrínseca
                child: SingleChildScrollView(
                  child: Form(
                    key: formKey,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Informe o novo preço do combustível neste posto:',
                          style: TextStyle(fontSize: 13, color: Colors.grey),
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: controller,
                          enabled: !carregando,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          inputFormatters: [
                            FilteringTextInputFormatter.allow(RegExp(r'^\d*[\.\,]?\d{0,2}')),
                          ],
                          decoration: const InputDecoration(
                            labelText: 'Preço por Litro (R\$)',
                            prefixText: 'R\$ ',
                            border: OutlineInputBorder(),
                          ),
                          validator: (value) {
                            if (value == null || value.trim().isEmpty) return 'Informe um valor';
                            double? parsed = double.tryParse(value.replaceAll(',', '.'));
                            if (parsed == null) return 'Valor inválido';
                            if (parsed <= 0) return 'O valor deve ser maior que zero';
                            return null;
                          },
                        ),
                        const SizedBox(height: 16),

                        // CONTAINER COMPROVANTE
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: imagemComprovante != null ? Colors.blue.shade50 : Colors.grey.shade100,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: imagemComprovante != null ? const Color(0xFF0052FF) : Colors.grey.shade300,
                            ),
                          ),
                          child: Column(
                            children: [
                              Row(
                                children: [
                                  Icon(
                                    imagemComprovante != null ? Icons.verified : Icons.receipt_long,
                                    color: imagemComprovante != null ? const Color(0xFF0052FF) : Colors.grey,
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          imagemComprovante != null ? 'Comprovante Anexado!' : 'Anexar Comprovante (Opcional)',
                                          style: TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.bold,
                                            color: imagemComprovante != null ? const Color(0xFF0052FF) : Colors.black87,
                                          ),
                                        ),
                                        Text(
                                          imagemComprovante != null ? 'Preço receberá selo verificado ✔️' : 'Envie a foto da via fiscal',
                                          style: const TextStyle(fontSize: 11, color: Colors.grey),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              if (imagemComprovante != null) ...[
                                const SizedBox(height: 10),
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(8),
                                  child: Image.file(
                                    File(imagemComprovante!.path),
                                    height: 100,
                                    width: double.infinity,
                                    fit: BoxFit.cover,
                                  ),
                                ),
                              ],
                              const SizedBox(height: 8),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                                children: [
                                  TextButton.icon(
                                    icon: const Icon(Icons.camera_alt, size: 18),
                                    label: const Text('Câmera', style: TextStyle(fontSize: 12)),
                                    onPressed: carregando ? null : () => selecionarFoto(ImageSource.camera),
                                  ),
                                  TextButton.icon(
                                    icon: const Icon(Icons.photo_library, size: 18),
                                    label: const Text('Galeria', style: TextStyle(fontSize: 12)),
                                    onPressed: carregando ? null : () => selecionarFoto(ImageSource.gallery),
                                  ),
                                ],
                              )
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: carregando ? null : () => Navigator.pop(context),
                  child: const Text('Cancelar', style: TextStyle(color: Colors.grey)),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF0052FF)),
                  onPressed: carregando
                      ? null
                      : () async {
                          if (formKey.currentState!.validate()) {
                            setModalState(() {
                              carregando = true;
                            });

                            double novoPreco = double.parse(controller.text.replaceAll(',', '.'));

                            // Passa diretamente como String (UUID) sem o int.parse
                            bool sucesso = await PostoService.atualizarPreco(
                              postoId: widget.posto.id,
                              combustivelId: comb.id,
                              preco: novoPreco,
                              caminhoImagem: imagemComprovante?.path,
                            );

                            if (context.mounted) {
                              Navigator.pop(context);

                              if (sucesso) {
                                setState(() {
                                  comb.preco = novoPreco;
                                  comb.verificado = imagemComprovante != null;
                                });
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      imagemComprovante != null
                                          ? 'Preço salvo com Selo Verificado! 🏅'
                                          : 'Preço atualizado com sucesso!',
                                    ),
                                    backgroundColor: Colors.green,
                                  ),
                                );
                              } else {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('Erro ao salvar preço no servidor.'),
                                    backgroundColor: Colors.red,
                                  ),
                                );
                              }
                            }
                          }
                        },
                  child: carregando
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                        )
                      : const Text('Salvar', style: TextStyle(color: Colors.white)),
                ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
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
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.posto.nome,
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                const Icon(Icons.location_on_outlined, size: 16, color: Colors.grey),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    '${widget.posto.endereco} - ${widget.posto.bairro}',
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
                  '${widget.posto.avaliacao} (${widget.posto.totalAvaliacoes} avaliações)',
                  style: const TextStyle(fontWeight: FontWeight.w500),
                ),
                const SizedBox(width: 16),
                const Icon(Icons.near_me_outlined, size: 16, color: Colors.green),
                const SizedBox(width: 4),
                Text(
                  '${widget.distanciaKm.toStringAsFixed(1)} km',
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
                  'Toque no ícone para editar',
                  style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ...widget.posto.combustiveis.map((c) => _buildCardPreco(c)).toList(),

            const SizedBox(height: 24),
            const Text(
              'Informações',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            ListTile(
              leading: const Icon(Icons.phone_outlined, color: Colors.grey),
              title: Text(widget.posto.telefone),
              contentPadding: EdgeInsets.zero,
            ),
            ListTile(
              leading: const Icon(Icons.access_time, color: Colors.grey),
              title: Text(widget.posto.horario),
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
                  Navigator.pop(context, widget.posto);
                },
              ),
            )
          ],
        ),
      ),
    );
  }

  Widget _buildCardPreco(Combustivel comb) {
    bool emQueda = comb.variacao <= 0;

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
                  Row(
                    children: [
                      Text(comb.nome, style: const TextStyle(color: Colors.grey, fontSize: 13)),
                      if (comb.verificado) ...[
                        const SizedBox(width: 6),
                        const Icon(Icons.verified, size: 16, color: Color(0xFF0052FF)),
                      ]
                    ],
                  ),
                  Row(
                    children: [
                      Text(
                        'R\$ ${comb.preco.toStringAsFixed(2)}',
                        style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                      ),
                      if (comb.verificado) ...[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: Colors.blue.shade50,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: const Text(
                            'Comprovado',
                            style: TextStyle(
                              fontSize: 10,
                              color: Color(0xFF0052FF),
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ]
                    ],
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
                  '${comb.variacao > 0 ? "+" : ""}${comb.variacao.toStringAsFixed(2)}',
                  style: TextStyle(
                    color: emQueda ? Colors.green : Colors.red,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(width: 8),
                IconButton(
                  icon: const Icon(Icons.edit_outlined, color: Color(0xFF0052FF)),
                  onPressed: () => _abrirModalAtualizarPreco(comb),
                ),
              ],
            )
          ],
        ),
      ),
    );
  }
}