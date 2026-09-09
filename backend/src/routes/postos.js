const express = require('express');
const router = express.Router();
const multer = require('multer');
const db = require('../db');

// Configuração para armazenamento na memória (até 5MB)
const upload = multer({ limits: { fileSize: 5 * 1024 * 1024 } });

// GET /api/postos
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
            'verificado', COALESCE(pr.verificado, false),
            'comprovante_url', pr.comprovante_url,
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

// POST /api/postos/preco
router.post('/preco', upload.single('comprovante'), async (req, res) => {
  const { posto_id, combustivel_id, preco } = req.body;

  // 1. Validação dos campos obrigatórios
  if (!posto_id || !combustivel_id || preco === undefined || preco === null) {
    return res.status(400).json({ error: 'Todos os campos são obrigatórios.' });
  }

  // 2. Tratamento do valor numérico do preço
  const precoNum = parseFloat(preco);
  if (isNaN(precoNum) || precoNum <= 0) {
    return res.status(400).json({ error: 'Preço inválido.' });
  }

  // 3. Tratamento de IDs para evitar incompatibilidade no PG
  const combustivelIdNum = parseInt(combustivel_id, 10);
  const postoIdUuid = String(posto_id).trim();

  // 4. Processamento do Comprovante (via arquivo multipart ou string base64)
  let comprovanteUrl = req.file
    ? `data:${req.file.mimetype};base64,${req.file.buffer.toString('base64')}`
    : req.body.comprovante_url;

  const ehVerificado = Boolean(comprovanteUrl && comprovanteUrl.trim().length > 0);

  try {
    const queryText = `
      INSERT INTO precos (posto_id, combustivel_id, preco, comprovante_url, verificado, atualizado_em)
      VALUES ($1, $2, $3, $4, $5, CURRENT_TIMESTAMP)
      ON CONFLICT (posto_id, combustivel_id) 
      DO UPDATE SET 
        preco = EXCLUDED.preco,
        comprovante_url = EXCLUDED.comprovante_url,
        verificado = EXCLUDED.verificado,
        atualizado_em = CURRENT_TIMESTAMP;
    `;

    await db.query(queryText, [
      postoIdUuid,
      combustivelIdNum,
      precoNum,
      comprovanteUrl || null,
      ehVerificado,
    ]);

    res.status(200).json({
      message: 'Preço atualizado com sucesso!',
      verificado: ehVerificado,
    });
  } catch (error) {
    console.error('Erro ao salvar preço no banco:', error);
    res.status(500).json({ error: 'Erro interno ao salvar preço.' });
  }
});

module.exports = router;