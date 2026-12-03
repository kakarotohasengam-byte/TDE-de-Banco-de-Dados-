-- =====================================================================
-- Projeto : Livraria Online - Banco de Dados MySQL + Backend Python
-- Autor   : William Nunes Brandão
-- Curso   : Sistemas de Informação - CEST
-- Arquivo : 01_schema.sql  (DDL, restrições de integridade e índices)
-- Requer  : MySQL 8.0.16+ (CHECK constraints são aplicadas a partir daí)
-- ATENÇÃO : recria o banco "livraria" do zero (DROP DATABASE).
-- =====================================================================

DROP DATABASE IF EXISTS livraria;
CREATE DATABASE livraria CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci;
USE livraria;

CREATE TABLE categorias (
    id    INT UNSIGNED NOT NULL AUTO_INCREMENT,
    nome  VARCHAR(60)  NOT NULL,
    CONSTRAINT pk_categorias PRIMARY KEY (id),
    CONSTRAINT uq_categorias_nome UNIQUE (nome)
) ENGINE=InnoDB;

CREATE TABLE autores (
    id    INT UNSIGNED NOT NULL AUTO_INCREMENT,
    nome  VARCHAR(100) NOT NULL,
    CONSTRAINT pk_autores PRIMARY KEY (id),
    CONSTRAINT uq_autores_nome UNIQUE (nome)
) ENGINE=InnoDB;

CREATE TABLE livros (
    id            INT UNSIGNED  NOT NULL AUTO_INCREMENT,
    isbn          CHAR(13)      NOT NULL,
    titulo        VARCHAR(150)  NOT NULL,
    categoria_id  INT UNSIGNED  NOT NULL,
    preco         DECIMAL(10,2) NOT NULL,
    estoque       INT           NOT NULL DEFAULT 0,
    ativo         BOOLEAN       NOT NULL DEFAULT TRUE,
    criado_em     DATETIME      NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT pk_livros PRIMARY KEY (id),
    CONSTRAINT uq_livros_isbn UNIQUE (isbn),
    CONSTRAINT fk_livros_categoria FOREIGN KEY (categoria_id)
        REFERENCES categorias (id) ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT ck_livros_preco   CHECK (preco > 0),
    CONSTRAINT ck_livros_estoque CHECK (estoque >= 0),
    CONSTRAINT ck_livros_isbn    CHECK (isbn REGEXP '^[0-9]{13}$')
) ENGINE=InnoDB;

-- Relacionamento N:N entre livros e autores
CREATE TABLE livros_autores (
    livro_id  INT UNSIGNED NOT NULL,
    autor_id  INT UNSIGNED NOT NULL,
    CONSTRAINT pk_livros_autores PRIMARY KEY (livro_id, autor_id),
    CONSTRAINT fk_la_livro FOREIGN KEY (livro_id)
        REFERENCES livros (id) ON UPDATE CASCADE ON DELETE CASCADE,
    CONSTRAINT fk_la_autor FOREIGN KEY (autor_id)
        REFERENCES autores (id) ON UPDATE CASCADE ON DELETE CASCADE
) ENGINE=InnoDB;

CREATE TABLE clientes (
    id         INT UNSIGNED NOT NULL AUTO_INCREMENT,
    nome       VARCHAR(100) NOT NULL,
    email      VARCHAR(120) NOT NULL,
    cpf        CHAR(11)     NOT NULL,
    cidade     VARCHAR(80)  NULL,
    criado_em  DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT pk_clientes PRIMARY KEY (id),
    CONSTRAINT uq_clientes_email UNIQUE (email),
    CONSTRAINT uq_clientes_cpf   UNIQUE (cpf),
    CONSTRAINT ck_clientes_email CHECK (email LIKE '%_@_%._%'),
    CONSTRAINT ck_clientes_cpf   CHECK (cpf REGEXP '^[0-9]{11}$')
) ENGINE=InnoDB;

CREATE TABLE pedidos (
    id           INT UNSIGNED  NOT NULL AUTO_INCREMENT,
    cliente_id   INT UNSIGNED  NOT NULL,
    data_pedido  DATETIME      NOT NULL DEFAULT CURRENT_TIMESTAMP,
    status       ENUM('ABERTO','PAGO','CANCELADO') NOT NULL DEFAULT 'ABERTO',
    total        DECIMAL(12,2) NOT NULL DEFAULT 0,
    CONSTRAINT pk_pedidos PRIMARY KEY (id),
    CONSTRAINT fk_pedidos_cliente FOREIGN KEY (cliente_id)
        REFERENCES clientes (id) ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT ck_pedidos_total CHECK (total >= 0)
) ENGINE=InnoDB;

CREATE TABLE itens_pedido (
    id              INT UNSIGNED  NOT NULL AUTO_INCREMENT,
    pedido_id       INT UNSIGNED  NOT NULL,
    livro_id        INT UNSIGNED  NOT NULL,
    quantidade      INT           NOT NULL,
    preco_unitario  DECIMAL(10,2) NOT NULL,
    CONSTRAINT pk_itens_pedido PRIMARY KEY (id),
    CONSTRAINT uq_item_pedido_livro UNIQUE (pedido_id, livro_id),
    CONSTRAINT fk_itens_pedido FOREIGN KEY (pedido_id)
        REFERENCES pedidos (id) ON UPDATE CASCADE ON DELETE CASCADE,
    CONSTRAINT fk_itens_livro FOREIGN KEY (livro_id)
        REFERENCES livros (id) ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT ck_itens_qtd   CHECK (quantidade > 0),
    CONSTRAINT ck_itens_preco CHECK (preco_unitario > 0)
) ENGINE=InnoDB;

-- Auditoria (alimentada por triggers)
CREATE TABLE log_estoque (
    id                   INT UNSIGNED NOT NULL AUTO_INCREMENT,
    livro_id             INT UNSIGNED NOT NULL,
    quantidade_anterior  INT          NOT NULL,
    quantidade_nova      INT          NOT NULL,
    data_registro        DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT pk_log_estoque PRIMARY KEY (id),
    CONSTRAINT fk_log_estoque_livro FOREIGN KEY (livro_id)
        REFERENCES livros (id) ON DELETE CASCADE
) ENGINE=InnoDB;

CREATE TABLE log_precos (
    id             INT UNSIGNED  NOT NULL AUTO_INCREMENT,
    livro_id       INT UNSIGNED  NOT NULL,
    preco_antigo   DECIMAL(10,2) NOT NULL,
    preco_novo     DECIMAL(10,2) NOT NULL,
    data_registro  DATETIME      NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT pk_log_precos PRIMARY KEY (id),
    CONSTRAINT fk_log_precos_livro FOREIGN KEY (livro_id)
        REFERENCES livros (id) ON DELETE CASCADE
) ENGINE=InnoDB;

-- Índices para consultas otimizadas (além dos criados por PK/UNIQUE/FK)
CREATE INDEX idx_pedidos_cliente_data ON pedidos (cliente_id, data_pedido);
CREATE INDEX idx_pedidos_status_data  ON pedidos (status, data_pedido);
CREATE INDEX idx_livros_titulo        ON livros (titulo);
CREATE INDEX idx_itens_livro          ON itens_pedido (livro_id);
