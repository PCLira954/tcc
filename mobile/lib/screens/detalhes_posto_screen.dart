import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import '../models/posto_model.dart';
import '../services/posto_service.dart';

class _ResultadoValidacaoOcr {
  final bool valido;
  final String mensagem;

  const _ResultadoValidacaoOcr({
    required this.valido,
    required this.mensagem,
  });
}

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

  String _normalizarTexto(String texto) {
    const comAcento = 'ÁÀÂÃÄÉÈÊËÍÌÎÏÓÒÔÕÖÚÙÛÜÇÑáàâãäéèêëíìîïóòôõöúùûüçñ';
    const semAcento = 'AAAAAEEEEIIIIOOOOOUUUUCNaaaaaeeeeiiiiooooouuuucn';

    String resultado = texto;
    for (int i = 0; i < comAcento.length; i++) {
      resultado = resultado.replaceAll(comAcento[i], semAcento[i]);
    }

    return resultado
        .toUpperCase()
        .replaceAll(RegExp(r'[^A-Z0-9\s,\.]'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  bool _palavraSemelhante(String a, String b) {
    if (a == b) return true;
    if ((a.length - b.length).abs() > 1) return false;
    if (a.length < 5 || b.length < 5) return false;

    int i = 0, j = 0, diferencas = 0;
    while (i < a.length && j < b.length) {
      if (a[i] == b[j]) {
        i++;
        j++;
      } else {
        diferencas++;
        if (diferencas > 1) return false;
        if (a.length > b.length) {
          i++;
        } else if (b.length > a.length) {
          j++;
        } else {
          i++;
          j++;
        }
      }
    }
    return diferencas + (a.length - i) + (b.length - j) <= 1;
  }

  bool _validarNomePostoNaNota(String textoOcrNormalizado, String nomePosto) {
    const palavrasIgnoradas = {
      'POSTO',
      'AUTO',
      'COMBUSTIVEL',
      'COMBUSTIVEIS',
      'LTDA',
      'EIRELI',
      'SA',
      'ME',
      'EPP',
      'CIA',
      'REDE',
      'DE',
      'DA',
      'DO',
      'DOS',
      'DAS',
      'E',
      'A',
      'O',
      'EM',
      'NO',
      'NA',
    };

    final String nomeNormalizado = _normalizarTexto(nomePosto);
    final List<String> palavrasChave = nomeNormalizado
        .split(' ')
        .where((p) => p.length >= 3 && !palavrasIgnoradas.contains(p))
        .toList();

    if (palavrasChave.isEmpty) {
      return nomeNormalizado.isNotEmpty &&
          textoOcrNormalizado.contains(nomeNormalizado);
    }

    final List<String> palavrasNota = textoOcrNormalizado.split(' ');

    return palavrasChave.any(
      (chave) =>
          textoOcrNormalizado.contains(chave) ||
          palavrasNota.any(
            (palavraNota) => _palavraSemelhante(chave, palavraNota),
          ),
    );
  }

  bool _validarCombustivelNaNota(
    String textoOcrNormalizado,
    String combustivelEsperado,
  ) {
    final String tipo = _normalizarTexto(combustivelEsperado);

    // 1. Gasolina Comum
    if (tipo.contains('COMUM')) {
      const List<String> termosComum = [
        'GASOLINA COMUM',
        'GAS. COMUM',
        'GAS COMUM',
        'GASOLINA C',
        'GAS. C',
        'GAS C',
        'GASOLINA TIPO C',
        'GASOLINA COM',
        'GAS. COM',
        'GAS COM',
      ];

      if (termosComum.any((termo) => textoOcrNormalizado.contains(termo))) {
        return true;
      }

      // Fallback: se o cupom trouxer apenas "GASOLINA", aceita somente se não houver indício de aditivada
      const List<String> indiciosAditivada = [
        'ADITIVADA',
        'ADIT',
        'V POWER',
        'VPOWER',
        'GRID',
        'DT CLEAN',
        'DTCLEAN',
        'OCTAPRO',
        'DURAMAIS',
        'PODIUM',
        'PREMIUM',
      ];

      final bool temGasolina = textoOcrNormalizado.contains('GASOLINA');
      final bool temAditivada =
          indiciosAditivada.any((termo) => textoOcrNormalizado.contains(termo));

      return temGasolina && !temAditivada;
    }

    // 2. Gasolina Aditivada
    if (tipo.contains('ADITIVADA')) {
      const List<String> termosAditivada = [
        'GASOLINA ADITIVADA',
        'GAS. ADITIVADA',
        'GAS ADITIVADA',
        'GASOLINA ADIT',
        'GAS. ADIT',
        'GAS ADIT',
        'GASOLINA C ADIT',
        'GAS. C ADIT',
        'GAS C ADIT',
        'ADITIVADA',
        'ADIT.',
        'V POWER',
        'VPOWER',
        'GRID',
        'DT CLEAN',
        'DTCLEAN',
        'OCTAPRO',
        'DURAMAIS',
        'PODIUM',
        'PREMIUM',
      ];

      return termosAditivada.any((termo) => textoOcrNormalizado.contains(termo));
    }

    // 3. Etanol
    if (tipo.contains('ETANOL')) {
      const List<String> termosEtanol = [
        'ETANOL',
        'ETAN.',
        'ETAN ',
        'ALCOOL',
        'AEHC', // Álcool Etílico Hidratado Combustível
      ];

      return termosEtanol.any((termo) => textoOcrNormalizado.contains(termo));
    }

    // 4. Diesel S10 (ou Diesel)
    if (tipo.contains('DIESEL')) {
      if (tipo.contains('S10') || tipo.contains('S 10')) {
        const List<String> termosDieselS10 = [
          'DIESEL S10',
          'DIESEL S 10',
          'DIESEL S.10',
          'DIESEL B S10',
          'DIESEL B S 10',
          'DIESEL BS10',
          'OLEO DIESEL S10',
          'OLEO DIESEL S 10',
          'OLEO DIESEL B S10',
          'OLEO DIESEL B S 10',
          'EVOLUX DIESEL',
          'S10 EVOLUX',
        ];

        if (termosDieselS10
            .any((termo) => textoOcrNormalizado.contains(termo))) {
          return true;
        }

        return textoOcrNormalizado.contains('DIESEL') &&
            (textoOcrNormalizado.contains('S10') ||
                textoOcrNormalizado.contains('S 10') ||
                textoOcrNormalizado.contains('S.10'));
      }

      return textoOcrNormalizado.contains('DIESEL');
    }

    return textoOcrNormalizado.contains(tipo);
  }

  Future<_ResultadoValidacaoOcr> _validarComprovanteComOCR(
    String caminhoImagem,
    String precoDigitado,
    String nomePostoEsperado,
    String combustivelEsperado,
  ) async {
    final inputImage = InputImage.fromFilePath(caminhoImagem);
    final textRecognizer = TextRecognizer(script: TextRecognitionScript.latin);

    try {
      final RecognizedText recognizedText =
          await textRecognizer.processImage(inputImage);
      final String textoLido = _normalizarTexto(recognizedText.text);

      // 1. Verifica se a imagem possui texto legível de cupom fiscal
      const List<String> termosChave = [
        'CUPOM',
        'FISCAL',
        'NFCE',
        'NFC E',
        'DANFE',
        'POSTO',
        'GASOLINA',
        'ETANOL',
        'ALCOOL',
        'AEHC',
        'DIESEL',
        'CNPJ',
        'VIA',
        'CONSUMIDOR',
        'LITRO',
        'UNIT',
        'TOTAL',
      ];

      int correspondencias = 0;
      for (final termo in termosChave) {
        if (textoLido.contains(termo)) {
          correspondencias++;
        }
      }

      if (textoLido.length < 15 || correspondencias < 2) {
        return const _ResultadoValidacaoOcr(
          valido: false,
          mensagem:
              'Nota fiscal não reconhecida. Envie uma foto inteira e nítida do cupom.',
        );
      }

      // 2. Verifica se o nome do posto na nota corresponde ao posto selecionado
      if (!_validarNomePostoNaNota(textoLido, nomePostoEsperado)) {
        return _ResultadoValidacaoOcr(
          valido: false,
          mensagem:
              'O posto na nota fiscal não corresponde a "$nomePostoEsperado".',
        );
      }

      // 3. Verifica se o tipo de combustível na nota corresponde ao selecionado
      if (!_validarCombustivelNaNota(textoLido, combustivelEsperado)) {
        return _ResultadoValidacaoOcr(
          valido: false,
          mensagem:
              'O combustível na nota fiscal não corresponde a "$combustivelEsperado".',
        );
      }

      // 4. Verifica se o preço digitado está na nota (tolera espaços ao redor da vírgula/ponto)
      final double? valorNumerico =
          double.tryParse(precoDigitado.trim().replaceAll(',', '.'));
      final String precoComPonto = valorNumerico != null
          ? valorNumerico.toStringAsFixed(2)
          : precoDigitado.trim().replaceAll(',', '.');
      final String precoComVirgula = precoComPonto.replaceAll('.', ',');

      final List<String> partesPreco = precoComPonto.split('.');
      bool precoConfere = textoLido.contains(precoComPonto) ||
          textoLido.contains(precoComVirgula);

      if (!precoConfere && partesPreco.length == 2) {
        final RegExp regexPreco = RegExp(
          r'\b' +
              RegExp.escape(partesPreco[0]) +
              r'[\s,\.]+' +
              RegExp.escape(partesPreco[1]) +
              r'\d?\b',
        );
        precoConfere = regexPreco.hasMatch(textoLido);
      }

      if (!precoConfere) {
        return _ResultadoValidacaoOcr(
          valido: false,
          mensagem:
              'O valor digitado (R\$ $precoComVirgula) não foi encontrado na nota fiscal.',
        );
      }

      return const _ResultadoValidacaoOcr(
        valido: true,
        mensagem:
            'Posto, combustível e preço validados via inteligência artificial ✓',
      );
    } catch (e) {
      debugPrint('Erro ao processar OCR no ML Kit: $e');
      return const _ResultadoValidacaoOcr(
        valido: false,
        mensagem: 'Não foi possível ler a imagem. Tente uma foto mais nítida.',
      );
    } finally {
      await textRecognizer.close();
    }
  }

  void _abrirModalAtualizarPreco(Combustivel comb) {
    final controller =
        TextEditingController(text: comb.preco.toStringAsFixed(2));
    final formKey = GlobalKey<FormState>();
    XFile? imagemComprovante;
    bool carregando = false;
    bool validandoOcr = false;
    bool comprovanteValido = false;
    String? mensagemOcr;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (dialogContext, setModalState) {
            Future<void> selecionarFoto(ImageSource source) async {
              final String precoTexto = controller.text.trim();
              final double? precoNumero =
                  double.tryParse(precoTexto.replaceAll(',', '.'));

              if (precoTexto.isEmpty || precoNumero == null || precoNumero <= 0) {
                setModalState(() {
                  comprovanteValido = false;
                  imagemComprovante = null;
                  mensagemOcr =
                      'Digite um preço válido antes de anexar a nota fiscal.';
                });
                return;
              }

              try {
                final XFile? photo = await _picker.pickImage(
                  source: source,
                  imageQuality: 85,
                  maxWidth: 1600,
                );

                if (photo == null) {
                  setModalState(() {
                    if (!comprovanteValido) {
                      mensagemOcr = 'Nenhuma imagem foi selecionada.';
                    }
                  });
                  return;
                }

                setModalState(() {
                  validandoOcr = true;
                  mensagemOcr = null;
                });

                final _ResultadoValidacaoOcr resultado =
                    await _validarComprovanteComOCR(
                  photo.path,
                  precoTexto,
                  widget.posto.nome,
                  comb.nome,
                );

                setModalState(() {
                  validandoOcr = false;
                  comprovanteValido = resultado.valido;
                  imagemComprovante = resultado.valido ? photo : null;
                  mensagemOcr = resultado.mensagem;
                });
              } catch (e) {
                debugPrint('Erro ao selecionar foto: $e');
                setModalState(() {
                  validandoOcr = false;
                  comprovanteValido = false;
                  imagemComprovante = null;
                  mensagemOcr = 'Erro ao abrir a imagem selecionada.';
                });
              }
            }

            return AlertDialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              title: Text(
                'Atualizar ${comb.nome}',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              content: SizedBox(
                width: MediaQuery.of(dialogContext).size.width * 0.85,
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
                          enabled: !carregando && !validandoOcr,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          inputFormatters: [
                            FilteringTextInputFormatter.allow(
                              RegExp(r'^\d*[\.\,]?\d{0,2}'),
                            ),
                          ],
                          decoration: const InputDecoration(
                            labelText: 'Preço por Litro (R\$)',
                            prefixText: 'R\$ ',
                            border: OutlineInputBorder(),
                          ),
                          onChanged: (val) {
                            if (comprovanteValido || mensagemOcr != null) {
                              setModalState(() {
                                final bool estavaValidado = comprovanteValido;
                                imagemComprovante = null;
                                comprovanteValido = false;
                                mensagemOcr = estavaValidado
                                    ? 'Preço alterado. Anexe a nota novamente para validar o novo valor.'
                                    : null;
                              });
                            }
                          },
                          validator: (value) {
                            if (value == null || value.trim().isEmpty) {
                              return 'Informe um valor';
                            }
                            final double? parsed =
                                double.tryParse(value.replaceAll(',', '.'));
                            if (parsed == null) return 'Valor inválido';
                            if (parsed <= 0) {
                              return 'O valor deve ser maior que zero';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 16),

                        // CONTAINER COMPROVANTE COM VALIDAÇÃO E FEEDBACK EM PRIMEIRO PLANO
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: comprovanteValido
                                ? Colors.blue.shade50
                                : (mensagemOcr != null && !validandoOcr
                                    ? Colors.red.shade50
                                    : Colors.grey.shade100),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: comprovanteValido
                                  ? const Color(0xFF0052FF)
                                  : (mensagemOcr != null && !validandoOcr
                                      ? Colors.red.shade400
                                      : Colors.grey.shade300),
                              width: 1.2,
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Icon(
                                    comprovanteValido
                                        ? Icons.verified
                                        : (mensagemOcr != null && !validandoOcr
                                            ? Icons.error_outline
                                            : Icons.receipt_long),
                                    color: comprovanteValido
                                        ? const Color(0xFF0052FF)
                                        : (mensagemOcr != null && !validandoOcr
                                            ? Colors.red.shade700
                                            : Colors.grey),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          validandoOcr
                                              ? 'Analisando documento (OCR)...'
                                              : (comprovanteValido
                                                  ? 'Comprovante Verificado!'
                                                  : (mensagemOcr != null
                                                      ? 'Falha na Validação do Comprovante'
                                                      : 'Anexar Comprovante (Opcional)')),
                                          style: TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.bold,
                                            color: comprovanteValido
                                                ? const Color(0xFF0052FF)
                                                : (mensagemOcr != null &&
                                                        !validandoOcr
                                                    ? Colors.red.shade800
                                                    : Colors.black87),
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          validandoOcr
                                              ? 'Conferindo posto, combustível e valor na nota...'
                                              : (mensagemOcr ??
                                                  'Envie a foto da via fiscal do posto'),
                                          style: TextStyle(
                                            fontSize: 11.5,
                                            fontWeight: mensagemOcr != null
                                                ? FontWeight.w600
                                                : FontWeight.normal,
                                            color: comprovanteValido
                                                ? const Color(0xFF003EC4)
                                                : (mensagemOcr != null &&
                                                        !validandoOcr
                                                    ? Colors.red.shade900
                                                    : Colors.grey.shade700),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              if (validandoOcr) ...[
                                const SizedBox(height: 10),
                                const LinearProgressIndicator(
                                  color: Color(0xFF0052FF),
                                ),
                              ],
                              if (imagemComprovante != null &&
                                  !validandoOcr) ...[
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
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceEvenly,
                                children: [
                                  TextButton.icon(
                                    icon:
                                        const Icon(Icons.camera_alt, size: 18),
                                    label: const Text(
                                      'Câmera',
                                      style: TextStyle(fontSize: 12),
                                    ),
                                    onPressed: (carregando || validandoOcr)
                                        ? null
                                        : () =>
                                            selecionarFoto(ImageSource.camera),
                                  ),
                                  TextButton.icon(
                                    icon: const Icon(
                                      Icons.photo_library,
                                      size: 18,
                                    ),
                                    label: const Text(
                                      'Galeria',
                                      style: TextStyle(fontSize: 12),
                                    ),
                                    onPressed: (carregando || validandoOcr)
                                        ? null
                                        : () =>
                                            selecionarFoto(ImageSource.gallery),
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
              ),
              actions: [
                TextButton(
                  onPressed: carregando
                      ? null
                      : () => Navigator.pop(dialogContext),
                  child: const Text(
                    'Cancelar',
                    style: TextStyle(color: Colors.grey),
                  ),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF0052FF),
                  ),
                  onPressed: (carregando || validandoOcr)
                      ? null
                      : () async {
                          if (formKey.currentState!.validate()) {
                            setModalState(() {
                              carregando = true;
                            });

                            final double novoPreco = double.parse(
                              controller.text.replaceAll(',', '.'),
                            );

                            final bool sucesso =
                                await PostoService.atualizarPreco(
                              postoId: widget.posto.id,
                              combustivelId: comb.id,
                              preco: novoPreco,
                              caminhoImagem: imagemComprovante?.path,
                            );

                            if (dialogContext.mounted) {
                              Navigator.pop(dialogContext);
                            }

                            if (!mounted) return;

                            if (sucesso) {
                              setState(() {
                                comb.preco = novoPreco;
                                comb.verificado = comprovanteValido;
                              });
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    comprovanteValido
                                        ? 'Preço salvo com Selo Verificado! 🏅'
                                        : 'Preço atualizado com sucesso!',
                                  ),
                                  backgroundColor: Colors.green,
                                ),
                              );
                            } else {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                    'Erro ao salvar preço no servidor.',
                                  ),
                                  backgroundColor: Colors.red,
                                ),
                              );
                            }
                          }
                        },
                  child: carregando
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2,
                          ),
                        )
                      : const Text(
                          'Salvar',
                          style: TextStyle(color: Colors.white),
                        ),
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
                const Icon(
                  Icons.location_on_outlined,
                  size: 16,
                  color: Colors.grey,
                ),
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
                const Icon(
                  Icons.near_me_outlined,
                  size: 16,
                  color: Colors.green,
                ),
                const SizedBox(width: 4),
                Text(
                  '${widget.distanciaKm.toStringAsFixed(1)} km',
                  style: const TextStyle(
                    color: Colors.green,
                    fontWeight: FontWeight.bold,
                  ),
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
            ...widget.posto.combustiveis.map((c) => _buildCardPreco(c)),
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
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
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
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCardPreco(Combustivel comb) {
    final bool emQueda = comb.variacao <= 0;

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
                      Text(
                        comb.nome,
                        style: const TextStyle(
                          color: Colors.grey,
                          fontSize: 13,
                        ),
                      ),
                      if (comb.verificado) ...[
                        const SizedBox(width: 6),
                        const Icon(
                          Icons.verified,
                          size: 16,
                          color: Color(0xFF0052FF),
                        ),
                      ],
                    ],
                  ),
                  Text(
                    'R\$ ${comb.preco.toStringAsFixed(2)}',
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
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
                  icon: const Icon(
                    Icons.edit_outlined,
                    color: Color(0xFF0052FF),
                  ),
                  onPressed: () => _abrirModalAtualizarPreco(comb),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}