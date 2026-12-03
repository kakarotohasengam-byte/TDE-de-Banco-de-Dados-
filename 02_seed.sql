-- =====================================================================
-- Autor: William Nunes Brandão | 02_seed.sql - dados básicos de exemplo
-- =====================================================================
USE livraria;

INSERT INTO categorias (nome) VALUES
 ('Tecnologia'), ('Ficção'), ('Romance'), ('Negócios'), ('História');

INSERT INTO autores (nome) VALUES
 ('Robert C. Martin'), ('Andrew Hunt'), ('David Thomas'),
 ('Machado de Assis'), ('Clarice Lispector'), ('George Orwell'),
 ('Yuval Noah Harari'), ('Eric Ries'), ('Martin Fowler');

INSERT INTO livros (isbn, titulo, categoria_id, preco, estoque) VALUES
 ('9780132350884', 'Clean Code',                        1, 129.90, 20),
 ('9780135957059', 'The Pragmatic Programmer',          1, 149.90, 15),
 ('9780134757599', 'Refactoring',                       1, 159.90, 10),
 ('9788535911664', 'Dom Casmurro',                      3,  39.90, 40),
 ('9788532530787', 'A Hora da Estrela',                 3,  34.90, 25),
 ('9780451524935', '1984',                              2,  44.90, 30),
 ('9788525432186', 'Memórias Póstumas de Brás Cubas',   3,  36.90, 18),
 ('9788535933925', 'Sapiens',                           5,  59.90, 22),
 ('9788580575156', 'A Startup Enxuta',                  4,  54.90, 12);

INSERT INTO livros_autores (livro_id, autor_id) VALUES
 (1,1), (2,2), (2,3), (3,9), (4,4), (5,5), (6,6), (7,4), (8,7), (9,8);

INSERT INTO clientes (nome, email, cpf, cidade) VALUES
 ('Ana Beatriz Lima',     'ana.lima@email.com',      '11111111111', 'Coroatá'),
 ('Carlos Eduardo Silva', 'carlos.silva@email.com',  '22222222222', 'Caxias'),
 ('Mariana Souza',        'mariana.souza@email.com', '33333333333', 'São Luís'),
 ('João Pedro Alves',     'joao.alves@email.com',    '44444444444', 'Coroatá'),
 ('Fernanda Costa',       'fernanda.costa@email.com','55555555555', 'Teresina');
