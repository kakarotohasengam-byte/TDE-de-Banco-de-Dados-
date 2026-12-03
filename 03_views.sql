-- =====================================================================
-- Autor: William Nunes Brandão | 03_views.sql - Visões (Views)
-- =====================================================================
USE livraria;

-- Catálogo: livros ativos com categoria e lista de autores
CREATE OR REPLACE VIEW vw_catalogo AS
SELECT  l.id,
        l.isbn,
        l.titulo,
        c.nome AS categoria,
        GROUP_CONCAT(a.nome ORDER BY a.nome SEPARATOR ', ') AS autores,
        l.preco,
        l.estoque
FROM livros l
JOIN categorias c           ON c.id = l.categoria_id
LEFT JOIN livros_autores la ON la.livro_id = l.id
LEFT JOIN autores a         ON a.id = la.autor_id
WHERE l.ativo = TRUE
GROUP BY l.id, l.isbn, l.titulo, c.nome, l.preco, l.estoque;

-- Resumo de pedidos: cliente, quantidade de itens e total
CREATE OR REPLACE VIEW vw_pedidos_resumo AS
SELECT  p.id AS pedido_id,
        p.data_pedido,
        p.status,
        cl.nome AS cliente,
        COALESCE(SUM(i.quantidade), 0) AS qtd_itens,
        p.total
FROM pedidos p
JOIN clientes cl         ON cl.id = p.cliente_id
LEFT JOIN itens_pedido i ON i.pedido_id = p.id
GROUP BY p.id, p.data_pedido, p.status, cl.nome, p.total;

-- Ranking de livros mais vendidos (somente pedidos pagos)
CREATE OR REPLACE VIEW vw_ranking_livros AS
SELECT  l.id AS livro_id,
        l.titulo,
        SUM(i.quantidade)                    AS unidades_vendidas,
        SUM(i.quantidade * i.preco_unitario) AS receita_bruta,
        RANK() OVER (ORDER BY SUM(i.quantidade) DESC) AS posicao
FROM itens_pedido i
JOIN pedidos p ON p.id = i.pedido_id AND p.status = 'PAGO'
JOIN livros  l ON l.id = i.livro_id
GROUP BY l.id, l.titulo;

-- Clientes VIP: gasto acumulado >= R$ 200 em pedidos pagos
CREATE OR REPLACE VIEW vw_clientes_vip AS
SELECT  cl.id AS cliente_id,
        cl.nome,
        cl.cidade,
        COUNT(p.id)  AS pedidos_pagos,
        SUM(p.total) AS total_gasto
FROM clientes cl
JOIN pedidos p ON p.cliente_id = cl.id AND p.status = 'PAGO'
GROUP BY cl.id, cl.nome, cl.cidade
HAVING SUM(p.total) >= 200;
