# 📚 Livraria Online — Banco de Dados MySQL + Backend Python

**Alunos:** William Nunes Brandão e Wenderson thiago frazão silveira 

**Curso:** Sistemas de Informação — Centro Universitário Santa Terezinha (CEST)

**Atividade:** 1ª Avaliação – 2º Ciclo (TDE) — Banco de Dados Avançados

Projeto de um banco de dados relacional em **MySQL 8** conectado a um backend em **Python**,
simulando o núcleo de uma livraria online (catálogo, clientes, pedidos e estoque).

## ✅ Requisitos da atividade × onde estão implementados

| Requisito | Onde está |
|---|---|
| Restrições de integridade no MySQL | `sql/01_schema.sql` (PK, FK, UNIQUE, CHECK, NOT NULL, DEFAULT, ENUM) · testes em `sql/08_testes_integridade.sql` |
| Consultas avançadas e otimizadas | `sql/07_consultas_avancadas.sql` (JOIN, CTE, subqueries, window functions, anti-join, self-join, `EXPLAIN`) + índices no schema |
| Visões (Views) | `sql/03_views.sql` (4 views) |
| Transações | `sql/04_functions_procedures.sql` (START TRANSACTION / COMMIT / ROLLBACK + `FOR UPDATE`) e `src/repositorio.py::criar_pedido_completo` |
| Gatilhos (Triggers) | `sql/05_triggers.sql` (5 triggers) |
| Procedimentos armazenados e funções | `sql/04_functions_procedures.sql` (2 funções + 4 procedures) |
| Backend em Python | `src/` (conexão, repositório e CLI) |
| Apresentação e gestão via GitHub | este repositório (README, estrutura organizada, commits sugeridos abaixo) |

## 🗂️ Modelo de dados (ER)

```mermaid
erDiagram
    CATEGORIAS ||--o{ LIVROS : classifica
    LIVROS }o--o{ AUTORES : "livros_autores"
    CLIENTES ||--o{ PEDIDOS : realiza
    PEDIDOS ||--|{ ITENS_PEDIDO : contem
    LIVROS ||--o{ ITENS_PEDIDO : "vendido em"
    LIVROS ||--o{ LOG_ESTOQUE : audita
    LIVROS ||--o{ LOG_PRECOS : audita

    CATEGORIAS { int id PK
                 string nome UK }
    AUTORES    { int id PK
                 string nome UK }
    LIVROS     { int id PK
                 char isbn UK
                 string titulo
                 int categoria_id FK
                 decimal preco
                 int estoque
                 bool ativo }
    CLIENTES   { int id PK
                 string email UK
                 char cpf UK
                 string nome
                 string cidade }
    PEDIDOS    { int id PK
                 int cliente_id FK
                 datetime data_pedido
                 enum status
                 decimal total }
    ITENS_PEDIDO { int id PK
                   int pedido_id FK
                   int livro_id FK
                   int quantidade
                   decimal preco_unitario }
```

## 🔒 Restrições de integridade

* **PK / FK** com `ON DELETE RESTRICT` (não apaga cliente com pedidos) e `CASCADE` onde faz sentido (itens do pedido, N:N).
* **UNIQUE:** ISBN, e-mail, CPF, nome de categoria/autor, `(pedido_id, livro_id)`.
* **CHECK:** `preco > 0`, `estoque >= 0`, formato de ISBN (13 dígitos) e CPF (11 dígitos), e-mail, `quantidade > 0`, `total >= 0`.
* **ENUM** para o status do pedido (`ABERTO`, `PAGO`, `CANCELADO`).

## ⚙️ Regras de negócio no banco

**Triggers**

| Trigger | Função |
|---|---|
| `trg_itens_before_insert` | Impede item com quantidade maior que o estoque |
| `trg_itens_after_insert` | Baixa o estoque e recalcula o total do pedido |
| `trg_pedidos_before_update` | Bloqueia transições inválidas (cancelado→aberto, pago→aberto) |
| `trg_pedidos_after_update` | Ao cancelar, devolve os itens ao estoque |
| `trg_livros_after_update` | Auditoria de estoque (`log_estoque`) e preço (`log_precos`) |

**Funções:** `fn_total_pedido(pedido)` · `fn_desconto_cliente(cliente)` (5% a partir de R$ 200 e 10% a partir de R$ 500 em compras pagas).

**Procedures (todas transacionais, com `ROLLBACK` em erro):** `sp_criar_pedido` · `sp_adicionar_item` · `sp_pagar_pedido` · `sp_cancelar_pedido`.

**Views:** `vw_catalogo` · `vw_pedidos_resumo` · `vw_ranking_livros` · `vw_clientes_vip`.

## 🚀 Como executar

Pré-requisitos: **MySQL 8.0.16+** e **Python 3.10+**.

```bash
git clone <url-do-repositorio>
cd livraria-mysql

python -m venv .venv
source .venv/bin/activate        # Windows: .venv\Scripts\activate
pip install -r requirements.txt

cp .env.example .env             # edite usuário/senha do MySQL

python -m src.main instalar      # cria banco, tabelas, views, triggers, procedures e dados
python -m src.main demo          # demonstração completa
```

> ⚠️ `instalar` recria o banco `livraria` do zero (`DROP DATABASE IF EXISTS`).

Também é possível rodar direto no MySQL: `mysql -u root -p < sql/01_schema.sql` e assim por diante, na ordem numérica.

### Comandos da CLI

```bash
python -m src.main catalogo | pedidos | ranking | vip | receita
python -m src.main pedido --cliente 1 --item 1:2 --item 4:1   # transação multi-item
python -m src.main pagar --pedido 7
python -m src.main cancelar --pedido 7
```

## 🔁 Transações — o que a demonstração prova

1. **Commit:** pedido com 2 itens é criado e o estoque é baixado pelo trigger.
2. **Rollback:** pedido em que o 2º item não tem estoque é desfeito por inteiro; o 1º item não "vaza" (estoque inalterado).
3. **Concorrência:** `SELECT ... FOR UPDATE` bloqueia a linha do livro, evitando que duas vendas simultâneas ultrapassem o estoque.

## 🛡️ Boas práticas aplicadas

* Consultas **parametrizadas** no Python (previne SQL Injection).
* Credenciais fora do código (`.env`, ignorado pelo Git).
* Índices compostos para os filtros mais comuns (`idx_pedidos_cliente_data`, `idx_pedidos_status_data`).
* Regras críticas no banco (triggers/constraints), não só na aplicação.

## 📁 Estrutura

```
livraria-mysql/
├── sql/
│   ├── 01_schema.sql              # DDL + constraints + índices
│   ├── 02_seed.sql                # dados básicos
│   ├── 03_views.sql
│   ├── 04_functions_procedures.sql
│   ├── 05_triggers.sql
│   ├── 06_dados_pedidos.sql       # pedidos de exemplo (via procedures)
│   ├── 07_consultas_avancadas.sql
│   └── 08_testes_integridade.sql  # comandos que devem falhar
├── src/
│   ├── db.py                      # conexão e execução de scripts
│   ├── repositorio.py             # acesso a dados / transações
│   └── main.py                    # CLI
├── requirements.txt
├── .env.example
└── README.md
```

## 🌿 Gestão no GitHub (sugestão de commits)

```
feat: modelagem do banco e restrições de integridade
feat: dados de exemplo e views
feat: funções e procedures transacionais
feat: triggers de estoque, status e auditoria
feat: consultas avançadas e índices
feat: backend Python (CLI e repositório)
docs: README com diagrama ER e instruções
```

---
Autor: **William Nunes Brandão** — CEST, Sistemas de Informação.
