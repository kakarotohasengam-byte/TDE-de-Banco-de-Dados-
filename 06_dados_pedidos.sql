-- =====================================================================
-- Autor: William Nunes Brandão | 06_dados_pedidos.sql
-- Pedidos de exemplo criados via procedures (exercita triggers/transações)
-- =====================================================================
USE livraria;

CALL sp_criar_pedido(1, @p1);
CALL sp_adicionar_item(@p1, 1, 2);   -- Clean Code x2
CALL sp_adicionar_item(@p1, 4, 1);   -- Dom Casmurro
CALL sp_pagar_pedido(@p1);

CALL sp_criar_pedido(2, @p2);
CALL sp_adicionar_item(@p2, 6, 3);   -- 1984 x3
CALL sp_adicionar_item(@p2, 8, 1);   -- Sapiens
CALL sp_pagar_pedido(@p2);

CALL sp_criar_pedido(1, @p3);
CALL sp_adicionar_item(@p3, 2, 1);   -- The Pragmatic Programmer
CALL sp_adicionar_item(@p3, 3, 1);   -- Refactoring
CALL sp_pagar_pedido(@p3);           -- cliente 1 já tem histórico -> desconto

CALL sp_criar_pedido(3, @p4);
CALL sp_adicionar_item(@p4, 5, 2);
CALL sp_adicionar_item(@p4, 7, 1);
CALL sp_pagar_pedido(@p4);

CALL sp_criar_pedido(4, @p5);
CALL sp_adicionar_item(@p5, 9, 1);   -- permanece ABERTO

CALL sp_criar_pedido(5, @p6);
CALL sp_adicionar_item(@p6, 6, 2);
CALL sp_cancelar_pedido(@p6);        -- estoque devolvido pelo trigger
