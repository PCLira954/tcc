const express = require('express');
const cors = require('cors');
require('dotenv').config();

const postosRoutes = require('./routes/postos');
const authRoutes = require('./routes/auth'); // Importa a rota de auth

const app = express();

app.use(cors());

// Suporte a payloads maiores para upload de comprovantes em Base64 (10MB)
app.use(express.json({ limit: '10mb' }));
app.use(express.urlencoded({ limit: '10mb', extended: true }));

// Registra as rotas da API
app.use('/api/postos', postosRoutes);
app.use('/api/auth', authRoutes); // Ativa as rotas de login/registro

app.get('/api/status', (req, res) => {
  res.json({ message: 'API Gasolina Fácil funcionando perfeitamente!' });
});

const PORT = process.env.PORT || 3000;

app.listen(PORT, '0.0.0.0', () => {
  console.log(`Servidor Node.js do Gasolina Fácil iniciado com sucesso!`);
  console.log(`Visível na rede local em: http://192.168.0.111:${PORT}`);
});