import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/auth_service.dart';
import 'login_screen.dart';

class PerfilScreen extends StatefulWidget {
  const PerfilScreen({super.key});

  @override
  State<PerfilScreen> createState() => _PerfilScreenState();
}

class _PerfilScreenState extends State<PerfilScreen> {
  String _nomeUsuario = 'Paulo César';
  String _emailUsuario = 'paulocesar***@gmail.com';
  String _telefoneUsuario = '(86) 9****-8352';

  void _abrirModalEditarNome() {
    TextEditingController controller = TextEditingController(text: _nomeUsuario);

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Text('Editar Nome de Usuário', style: TextStyle(fontWeight: FontWeight.bold)),
          content: TextField(
            controller: controller,
            maxLength: 25,
            maxLengthEnforcement: MaxLengthEnforcement.enforced,
            decoration: const InputDecoration(
              labelText: 'Nome de Usuário',
              hintText: 'Digite até 25 caracteres',
              border: OutlineInputBorder(),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancelar', style: TextStyle(color: Colors.grey)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF0052FF)),
              onPressed: () {
                if (controller.text.trim().isNotEmpty) {
                  setState(() {
                    _nomeUsuario = controller.text.trim();
                  });
                }
                Navigator.pop(context);
              },
              child: const Text('Salvar', style: TextStyle(color: Colors.white)),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF2F4F7),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 20.0),
        child: Column(
          children: [
            // Avatar
            const Center(
              child: Stack(
                alignment: Alignment.bottomRight,
                children: [
                  CircleAvatar(
                    radius: 46,
                    backgroundColor: Color(0xFF0052FF),
                    child: CircleAvatar(
                      radius: 43,
                      backgroundColor: Colors.white,
                      child: Icon(Icons.person, size: 55, color: Color(0xFF0052FF)),
                    ),
                  ),
                  CircleAvatar(
                    radius: 14,
                    backgroundColor: Colors.white,
                    child: Icon(Icons.camera_alt, size: 16, color: Colors.black87),
                  )
                ],
              ),
            ),

            const SizedBox(height: 24),

            // Card 1: Nome de Usuário
            Card(
              elevation: 0,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              color: Colors.white,
              child: Column(
                children: [
                  ListTile(
                    title: const Text('Nome de Usuário', style: TextStyle(fontSize: 14, color: Colors.grey)),
                    subtitle: Text(_nomeUsuario, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.black87)),
                    trailing: const Icon(Icons.arrow_forward_ios, size: 14, color: Colors.grey),
                    onTap: _abrirModalEditarNome,
                  ),
                ],
              ),
            ),

            const SizedBox(height: 12),

            // Card 2: Dados de Contato e Segurança
            Card(
              elevation: 0,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              color: Colors.white,
              child: Column(
                children: [
                  ListTile(
                    title: const Text('Alterar Telefone', style: TextStyle(fontSize: 14, color: Colors.black87)),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(_telefoneUsuario, style: const TextStyle(fontSize: 13, color: Colors.grey)),
                        const SizedBox(width: 6),
                        const Icon(Icons.arrow_forward_ios, size: 14, color: Colors.grey),
                      ],
                    ),
                    onTap: () {},
                  ),
                  const Divider(height: 1, indent: 16, endIndent: 16),
                  ListTile(
                    title: const Text('Alterar E-mail', style: TextStyle(fontSize: 14, color: Colors.black87)),
                    subtitle: const Text('Verificado', style: TextStyle(fontSize: 11, color: Colors.green)),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(_emailUsuario, style: const TextStyle(fontSize: 13, color: Colors.grey)),
                        const SizedBox(width: 6),
                        const Icon(Icons.arrow_forward_ios, size: 14, color: Colors.grey),
                      ],
                    ),
                    onTap: () {},
                  ),
                  const Divider(height: 1, indent: 16, endIndent: 16),
                  ListTile(
                    title: const Text('Alterar Senha', style: TextStyle(fontSize: 14, color: Colors.black87)),
                    trailing: const Icon(Icons.arrow_forward_ios, size: 14, color: Colors.grey),
                    onTap: () {},
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            // Botão de Sair da Conta
            SizedBox(
              width: double.infinity,
              height: 50,
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: Colors.redAccent),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  backgroundColor: Colors.white,
                ),
                icon: const Icon(Icons.logout, color: Colors.redAccent),
                label: const Text('Sair da Conta', style: TextStyle(color: Colors.redAccent, fontSize: 16, fontWeight: FontWeight.bold)),
                onPressed: () async {
                  await AuthService.logout();
                  if (context.mounted) {
                    Navigator.pushReplacement(context, MaterialPageRoute(builder: (c) => const LoginScreen()));
                  }
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}