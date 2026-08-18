class Combustivel {
  final String nome;
  final double preco;

  Combustivel({required this.nome, required this.preco});

  factory Combustivel.fromJson(Map<String, dynamic> json) {
    return Combustivel(
      nome: json['combustivel'] ?? '',
      preco: double.parse(json['preco'].toString()),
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
  final List<Combustivel> combustiveis;

  Posto({
    required this.id,
    required this.nome,
    required this.endereco,
    required this.bairro,
    required this.cidade,
    required this.latitude,
    required this.longitude,
    required this.combustiveis,
  });

  factory Posto.fromJson(Map<String, dynamic> json) {
    var listCombustiveis = json['combustiveis'] as List?;
    List<Combustivel> listaTratada = listCombustiveis != null
        ? listCombustiveis.map((i) => Combustivel.fromJson(i)).toList()
        : [];

    return Posto(
      id: json['id'],
      nome: json['nome'],
      endereco: json['endereco'],
      bairro: json['bairro'] ?? '',
      cidade: json['cidade'] ?? 'Teresina',
      latitude: double.parse(json['latitude'].toString()),
      longitude: double.parse(json['longitude'].toString()),
      combustiveis: listaTratada,
    );
  }
}