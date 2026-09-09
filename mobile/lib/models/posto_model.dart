class Combustivel {
  final int id;
  final String nome;
  double preco; // Sem 'final' para permitir alteração dinâmica na tela
  final double variacao;
  bool verificado; // Indica se o preço possui selo de verificação/comprovante
  final String? comprovanteUrl;

  Combustivel({
    required this.id,
    required this.nome,
    required this.preco,
    this.variacao = 0.0,
    this.verificado = false,
    this.comprovanteUrl,
  });

  factory Combustivel.fromJson(Map<String, dynamic> json) {
    return Combustivel(
      id: json['id'] != null ? int.parse(json['id'].toString()) : 0,
      nome: json['nome'] ?? json['combustivel'] ?? 'Combustível',
      preco: json['preco'] != null ? double.parse(json['preco'].toString()) : 0.0,
      variacao: json['variacao'] != null ? double.parse(json['variacao'].toString()) : 0.0,
      verificado: json['verificado'] == true,
      comprovanteUrl: json['comprovante_url'],
    );
  }
}

class Posto {
  final String id;
  final String nome;
  final String endereco;
  final String bairro;
  final String cidade;
  final double latitude;
  final double longitude;
  final double avaliacao;
  final int totalAvaliacoes;
  final String telefone;
  final String horario;
  final List<Combustivel> combustiveis;

  Posto({
    required this.id,
    required this.nome,
    required this.endereco,
    required this.bairro,
    required this.cidade,
    required this.latitude,
    required this.longitude,
    this.avaliacao = 4.5,
    this.totalAvaliacoes = 124,
    this.telefone = '(86) 3221-4455',
    this.horario = '24 horas',
    required this.combustiveis,
  });

  factory Posto.fromJson(Map<String, dynamic> json) {
    var list = json['combustiveis'] as List? ?? [];
    List<Combustivel> combustiveisList = list.map((i) => Combustivel.fromJson(i)).toList();

    return Posto(
      id: json['id'] != null ? json['id'].toString() : '0',
      nome: json['nome'] ?? 'Posto',
      endereco: json['endereco'] ?? '',
      bairro: json['bairro'] ?? '',
      cidade: json['cidade'] ?? 'Teresina',
      latitude: json['latitude'] != null ? double.parse(json['latitude'].toString()) : -5.0889,
      longitude: json['longitude'] != null ? double.parse(json['longitude'].toString()) : -42.8019,
      avaliacao: json['avaliacao'] != null ? double.parse(json['avaliacao'].toString()) : 4.5,
      totalAvaliacoes: json['total_avaliacoes'] != null ? int.parse(json['total_avaliacoes'].toString()) : 124,
      telefone: json['telefone'] ?? '(86) 3221-4455',
      horario: json['horario'] ?? '24 horas',
      combustiveis: combustiveisList,
    );
  }
}