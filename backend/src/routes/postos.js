const express = require('express');
const router = express.Router();
const db = require('../db');

// GET /api/postos - Listar postos com os preços dos combustíveis
router.get('/', async (req, res) => {
  try {
    const queryText = `
      SELECT 
        p.id, 
        p.nome, 
        p.endereco, 
        p.bairro, 
        p.cidade, 
        p.latitude, 
        p.longitude,
        json_agg(
          json_build_object(
            'id', c.id,
            'combustivel', c.nome,
            'preco', pr.preco,
            'atualizado_em', pr.atualizado_em
          )
        ) FILTER (WHERE c.id IS NOT NULL) AS combustiveis
      FROM postos p
      LEFT JOIN precos pr ON p.id = pr.posto_id
      LEFT JOIN combustiveis c ON pr.combustivel_id = c.id
      GROUP BY p.id;
    `;

    const { rows } = await db.query(queryText);
    res.json(rows);
  } catch (error) {
    console.error('Erro ao buscar postos:', error);
    res.status(500).json({ error: 'Erro interno do servidor' });
  }
});

// POST /api/postos/preco - Cadastrar ou atualizar preço de um combustível
router.post('/preco', async (req, res) => {
  const { posto_id, combustivel_id, preco } = req.body;

  // 1. Validação de presença dos campos
  if (!posto_id || !combustivel_id || preco === undefined || preco === null) {
    return res.status(400).json({ error: 'Todos os campos são obrigatórios.' });
  }

  // 2. Trava de Segurança: Valor numérico entre R$ 0,01 e R$ 10,00
  const precoNum = parseFloat(preco);
  if (isNaN(precoNum) || precoNum <= 0 || precoNum > 10.00) {
    return res.status(400).json({ 
      error: 'Preço inválido. O valor deve estar entre R$ 0,01 e R$ 10,00.' 
    });
  }

  try {
    const queryText = `
      INSERT INTO precos (posto_id, combustivel_id, preco, atualizado_em)
      VALUES ($1, $2, $3, CURRENT_TIMESTAMP)
      ON CONFLICT (posto_id, combustivel_id) 
      DO UPDATE SET 
        preco = EXCLUDED.preco,
        atualizado_em = CURRENT_TIMESTAMP;
    `;

    await db.query(queryText, [posto_id, combustivel_id, precoNum]);
    res.status(200).json({ message: 'Preço atualizado com sucesso!' });
  } catch (error) {
    console.error('Erro ao atualizar preço:', error);
    res.status(500).json({ error: 'Erro interno ao salvar preço.' });
  }
});

module.exports = router;