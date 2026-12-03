-- =====================================================================
-- Autor: William Nunes Brandão | 08_testes_integridade.sql
-- Cada comando abaixo DEVE falhar (execute um por vez para ver o erro).
-- =====================================================================
USE livraria;

-- CHECK: preço não positivo
INSERT INTO livros (isbn, titulo, categoria_id, preco, estoque)
VALUES ('1234567890123', 'Livro Inválido', 1, -10, 5);

-- CHECK: ISBN com formato inválido
INSERT INTO livros (isbn, titulo, categoria_id, preco, estoque)
VALUES ('ABC', 'ISBN Ruim', 1, 10, 5);

-- UNIQUE: e-mail duplicado
INSERT INTO clientes (nome, email, cpf)
VALUES ('Duplicado', 'ana.lima@email.com', '99999999999');

-- FOREIGN KEY: categoria inexistente
INSERT INTO livros (isbn, titulo, categoria_id, preco, estoque)
VALUES ('9999999999999', 'Sem Categoria', 999, 10, 5);

-- FOREIGN KEY RESTRICT: apagar cliente que possui pedidos
DELETE FROM clientes WHERE id = 1;

-- PROCEDURE/TRIGGER: estoque insuficiente
CALL sp_criar_pedido(1, @x);
CALL sp_adicionar_item(@x, 1, 9999);

-- TRIGGER: reabrir pedido cancelado
UPDATE pedidos SET status = 'ABERTO' WHERE id = 6;
