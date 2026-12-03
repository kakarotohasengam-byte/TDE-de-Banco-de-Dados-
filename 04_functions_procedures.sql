-- =====================================================================
-- Autor: William Nunes Brandão | 04_functions_procedures.sql
-- Funções e Procedimentos Armazenados (com controle de transação)
-- =====================================================================
USE livraria;

DELIMITER $$

-- fn_total_pedido: soma dos itens de um pedido
DROP FUNCTION IF EXISTS fn_total_pedido $$
CREATE FUNCTION fn_total_pedido(p_pedido_id INT UNSIGNED)
RETURNS DECIMAL(12,2)
READS SQL DATA
BEGIN
    DECLARE v_total DECIMAL(12,2);
    SELECT COALESCE(SUM(quantidade * preco_unitario), 0)
      INTO v_total
      FROM itens_pedido
     WHERE pedido_id = p_pedido_id;
    RETURN v_total;
END $$

-- fn_desconto_cliente: % de desconto conforme histórico de compras pagas
--   >= R$ 500 -> 10% | >= R$ 200 -> 5% | senão 0%
DROP FUNCTION IF EXISTS fn_desconto_cliente $$
CREATE FUNCTION fn_desconto_cliente(p_cliente_id INT UNSIGNED)
RETURNS DECIMAL(5,2)
READS SQL DATA
BEGIN
    DECLARE v_gasto DECIMAL(12,2);
    SELECT COALESCE(SUM(total), 0)
      INTO v_gasto
      FROM pedidos
     WHERE cliente_id = p_cliente_id AND status = 'PAGO';

    RETURN CASE
             WHEN v_gasto >= 500 THEN 10.00
             WHEN v_gasto >= 200 THEN  5.00
             ELSE 0.00
           END;
END $$

-- sp_criar_pedido: abre um pedido para um cliente
DROP PROCEDURE IF EXISTS sp_criar_pedido $$
CREATE PROCEDURE sp_criar_pedido(IN  p_cliente_id INT UNSIGNED,
                                 OUT p_pedido_id  INT UNSIGNED)
BEGIN
    IF NOT EXISTS (SELECT 1 FROM clientes WHERE id = p_cliente_id) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Cliente inexistente.';
    END IF;

    INSERT INTO pedidos (cliente_id) VALUES (p_cliente_id);
    SET p_pedido_id = LAST_INSERT_ID();
END $$

-- sp_adicionar_item: adiciona um livro ao pedido dentro de uma TRANSAÇÃO.
-- Bloqueia a linha do livro (FOR UPDATE) para evitar venda concorrente do
-- mesmo exemplar. O trigger baixa o estoque e recalcula o total.
DROP PROCEDURE IF EXISTS sp_adicionar_item $$
CREATE PROCEDURE sp_adicionar_item(IN p_pedido_id INT UNSIGNED,
                                   IN p_livro_id  INT UNSIGNED,
                                   IN p_qtd       INT)
BEGIN
    DECLARE v_pedidos INT DEFAULT 0;
    DECLARE v_preco   DECIMAL(10,2);
    DECLARE v_estoque INT;
    DECLARE v_ativo   BOOLEAN;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    START TRANSACTION;

    SELECT COUNT(*) INTO v_pedidos
      FROM pedidos
     WHERE id = p_pedido_id AND status = 'ABERTO'
       FOR UPDATE;

    IF v_pedidos = 0 THEN
        SIGNAL SQLSTATE '45000'
           SET MESSAGE_TEXT = 'Pedido inexistente ou não está ABERTO.';
    END IF;

    SELECT preco, estoque, ativo
      INTO v_preco, v_estoque, v_ativo
      FROM livros
     WHERE id = p_livro_id
       FOR UPDATE;

    IF v_preco IS NULL OR v_ativo = FALSE THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Livro inexistente ou inativo.';
    END IF;

    IF v_estoque < p_qtd THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Estoque insuficiente.';
    END IF;

    INSERT INTO itens_pedido (pedido_id, livro_id, quantidade, preco_unitario)
    VALUES (p_pedido_id, p_livro_id, p_qtd, v_preco);

    COMMIT;
END $$

-- sp_pagar_pedido: aplica desconto do cliente e marca como PAGO (transação)
DROP PROCEDURE IF EXISTS sp_pagar_pedido $$
CREATE PROCEDURE sp_pagar_pedido(IN p_pedido_id INT UNSIGNED)
BEGIN
    DECLARE v_cliente  INT UNSIGNED;
    DECLARE v_total    DECIMAL(12,2);
    DECLARE v_desconto DECIMAL(5,2);

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    START TRANSACTION;

    SELECT cliente_id, total
      INTO v_cliente, v_total
      FROM pedidos
     WHERE id = p_pedido_id AND status = 'ABERTO'
       FOR UPDATE;

    IF v_cliente IS NULL THEN
        SIGNAL SQLSTATE '45000'
           SET MESSAGE_TEXT = 'Pedido inexistente ou não está ABERTO.';
    END IF;

    IF v_total <= 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Pedido sem itens.';
    END IF;

    SET v_desconto = fn_desconto_cliente(v_cliente);

    UPDATE pedidos
       SET total  = ROUND(v_total * (1 - v_desconto / 100), 2),
           status = 'PAGO'
     WHERE id = p_pedido_id;

    COMMIT;
END $$

-- sp_cancelar_pedido: cancela o pedido (o trigger devolve o estoque)
DROP PROCEDURE IF EXISTS sp_cancelar_pedido $$
CREATE PROCEDURE sp_cancelar_pedido(IN p_pedido_id INT UNSIGNED)
BEGIN
    DECLARE v_qtd INT DEFAULT 0;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    START TRANSACTION;

    SELECT COUNT(*) INTO v_qtd
      FROM pedidos
     WHERE id = p_pedido_id AND status <> 'CANCELADO'
       FOR UPDATE;

    IF v_qtd = 0 THEN
        SIGNAL SQLSTATE '45000'
           SET MESSAGE_TEXT = 'Pedido inexistente ou já cancelado.';
    END IF;

    UPDATE pedidos SET status = 'CANCELADO' WHERE id = p_pedido_id;

    COMMIT;
END $$

DELIMITER ;
