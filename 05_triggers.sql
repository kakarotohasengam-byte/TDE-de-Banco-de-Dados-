-- =====================================================================
-- Autor: William Nunes Brandão | 05_triggers.sql - Gatilhos (Triggers)
-- =====================================================================
USE livraria;

DELIMITER $$

-- 1) Antes de inserir item: garante estoque suficiente (defesa em profundidade)
DROP TRIGGER IF EXISTS trg_itens_before_insert $$
CREATE TRIGGER trg_itens_before_insert
BEFORE INSERT ON itens_pedido
FOR EACH ROW
BEGIN
    DECLARE v_estoque INT;
    SELECT estoque INTO v_estoque FROM livros WHERE id = NEW.livro_id;

    IF v_estoque IS NULL OR v_estoque < NEW.quantidade THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Estoque insuficiente para o item.';
    END IF;
END $$

-- 2) Depois de inserir item: baixa o estoque e recalcula o total do pedido
DROP TRIGGER IF EXISTS trg_itens_after_insert $$
CREATE TRIGGER trg_itens_after_insert
AFTER INSERT ON itens_pedido
FOR EACH ROW
BEGIN
    UPDATE livros
       SET estoque = estoque - NEW.quantidade
     WHERE id = NEW.livro_id;

    UPDATE pedidos
       SET total = fn_total_pedido(NEW.pedido_id)
     WHERE id = NEW.pedido_id;
END $$

-- 3) Antes de atualizar pedido: bloqueia transições de status inválidas
DROP TRIGGER IF EXISTS trg_pedidos_before_update $$
CREATE TRIGGER trg_pedidos_before_update
BEFORE UPDATE ON pedidos
FOR EACH ROW
BEGIN
    IF OLD.status = 'CANCELADO' AND NEW.status <> 'CANCELADO' THEN
        SIGNAL SQLSTATE '45000'
           SET MESSAGE_TEXT = 'Pedido cancelado não pode ser reaberto.';
    END IF;

    IF OLD.status = 'PAGO' AND NEW.status = 'ABERTO' THEN
        SIGNAL SQLSTATE '45000'
           SET MESSAGE_TEXT = 'Pedido pago não pode voltar para ABERTO.';
    END IF;
END $$

-- 4) Depois de atualizar pedido: se foi cancelado, devolve os itens ao estoque
DROP TRIGGER IF EXISTS trg_pedidos_after_update $$
CREATE TRIGGER trg_pedidos_after_update
AFTER UPDATE ON pedidos
FOR EACH ROW
BEGIN
    IF OLD.status <> 'CANCELADO' AND NEW.status = 'CANCELADO' THEN
        UPDATE livros l
        JOIN itens_pedido i ON i.livro_id = l.id
           SET l.estoque = l.estoque + i.quantidade
         WHERE i.pedido_id = NEW.id;
    END IF;
END $$

-- 5) Auditoria: registra mudanças de estoque e de preço
DROP TRIGGER IF EXISTS trg_livros_after_update $$
CREATE TRIGGER trg_livros_after_update
AFTER UPDATE ON livros
FOR EACH ROW
BEGIN
    IF OLD.estoque <> NEW.estoque THEN
        INSERT INTO log_estoque (livro_id, quantidade_anterior, quantidade_nova)
        VALUES (NEW.id, OLD.estoque, NEW.estoque);
    END IF;

    IF OLD.preco <> NEW.preco THEN
        INSERT INTO log_precos (livro_id, preco_antigo, preco_novo)
        VALUES (NEW.id, OLD.preco, NEW.preco);
    END IF;
END $$

DELIMITER ;
