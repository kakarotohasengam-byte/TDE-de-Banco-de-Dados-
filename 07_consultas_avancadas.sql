-- =====================================================================
-- Autor: William Nunes Brandão | 07_consultas_avancadas.sql
-- Consultas avançadas e otimizadas (JOIN, subquery, CTE, window, EXPLAIN)
-- =====================================================================
USE livraria;

-- Q1. Receita por categoria (JOIN + GROUP BY + HAVING)
SELECT c.nome AS categoria,
       SUM(i.quantidade)                    AS unidades,
       SUM(i.quantidade * i.preco_unitario) AS receita
FROM itens_pedido i
JOIN pedidos    p ON p.id = i.pedido_id AND p.status = 'PAGO'
JOIN livros     l ON l.id = i.livro_id
JOIN categorias c ON c.id = l.categoria_id
GROUP BY c.nome
HAVING SUM(i.quantidade) >= 1
ORDER BY receita DESC;

-- Q2. Livros nunca vendidos (NOT EXISTS - anti-join)
SELECT l.id, l.titulo, l.estoque
FROM livros l
WHERE NOT EXISTS (
    SELECT 1
    FROM itens_pedido i
    JOIN pedidos p ON p.id = i.pedido_id AND p.status = 'PAGO'
    WHERE i.livro_id = l.id
);

-- Q3. Clientes que gastaram acima da média (CTE + subquery escalar)
WITH gasto AS (
    SELECT cliente_id, SUM(total) AS total_gasto
    FROM pedidos
    WHERE status = 'PAGO'
    GROUP BY cliente_id
)
SELECT cl.nome, g.total_gasto
FROM gasto g
JOIN clientes cl ON cl.id = g.cliente_id
WHERE g.total_gasto > (SELECT AVG(total_gasto) FROM gasto)
ORDER BY g.total_gasto DESC;

-- Q4. Faturamento acumulado (função de janela)
SELECT p.id,
       p.data_pedido,
       p.total,
       SUM(p.total) OVER (ORDER BY p.data_pedido, p.id) AS faturamento_acumulado
FROM pedidos p
WHERE p.status = 'PAGO';

-- Q5. Livro mais caro de cada categoria (ROW_NUMBER + PARTITION BY)
SELECT categoria, titulo, preco
FROM (
    SELECT c.nome AS categoria, l.titulo, l.preco,
           ROW_NUMBER() OVER (PARTITION BY c.id ORDER BY l.preco DESC) AS rn
    FROM livros l
    JOIN categorias c ON c.id = l.categoria_id
) t
WHERE rn = 1;

-- Q6. Livros comprados juntos (self-join - base para recomendação)
SELECT a.livro_id AS livro_a, b.livro_id AS livro_b, COUNT(*) AS vezes_juntos
FROM itens_pedido a
JOIN itens_pedido b ON b.pedido_id = a.pedido_id AND a.livro_id < b.livro_id
JOIN pedidos p      ON p.id = a.pedido_id AND p.status = 'PAGO'
GROUP BY a.livro_id, b.livro_id
ORDER BY vezes_juntos DESC;

-- Q7. Plano de execução - mostra o uso do índice idx_pedidos_cliente_data
EXPLAIN
SELECT id, data_pedido, total
FROM pedidos
WHERE cliente_id = 1
  AND data_pedido >= '2026-01-01'
ORDER BY data_pedido;

-- Q8. Views em uso
SELECT * FROM vw_catalogo;
SELECT * FROM vw_pedidos_resumo;
SELECT * FROM vw_ranking_livros;
SELECT * FROM vw_clientes_vip;
