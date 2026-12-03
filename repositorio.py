"""Camada de acesso a dados: chama views, procedures e usa transações.

Autor: William Nunes Brandão
"""
from decimal import Decimal

from mysql.connector import Error

from .db import conectar, cursor


# ----------------------------------------------------------------- consultas
def listar_catalogo():
    with cursor() as cur:
        cur.execute("SELECT * FROM vw_catalogo ORDER BY titulo")
        return cur.fetchall()


def listar_pedidos():
    with cursor() as cur:
        cur.execute("SELECT * FROM vw_pedidos_resumo ORDER BY pedido_id")
        return cur.fetchall()


def ranking_livros():
    with cursor() as cur:
        cur.execute("SELECT * FROM vw_ranking_livros ORDER BY posicao, titulo")
        return cur.fetchall()


def clientes_vip():
    with cursor() as cur:
        cur.execute("SELECT * FROM vw_clientes_vip ORDER BY total_gasto DESC")
        return cur.fetchall()


def receita_por_categoria():
    sql = """
        SELECT c.nome AS categoria,
               SUM(i.quantidade) AS unidades,
               SUM(i.quantidade * i.preco_unitario) AS receita
          FROM itens_pedido i
          JOIN pedidos p    ON p.id = i.pedido_id AND p.status = 'PAGO'
          JOIN livros l     ON l.id = i.livro_id
          JOIN categorias c ON c.id = l.categoria_id
         GROUP BY c.nome
         ORDER BY receita DESC
    """
    with cursor() as cur:
        cur.execute(sql)
        return cur.fetchall()


def desconto_do_cliente(cliente_id: int) -> Decimal:
    """Usa a FUNÇÃO armazenada fn_desconto_cliente."""
    with cursor() as cur:
        cur.execute("SELECT fn_desconto_cliente(%s) AS d", (cliente_id,))
        return cur.fetchone()["d"]


def buscar_livro_por_titulo(trecho: str):
    # consulta parametrizada (evita SQL Injection)
    with cursor() as cur:
        cur.execute(
            "SELECT id, titulo, preco, estoque FROM livros WHERE titulo LIKE %s",
            (f"%{trecho}%",),
        )
        return cur.fetchall()


# ------------------------------------------------- procedures (1 item/chamada)
def criar_pedido(cliente_id: int) -> int:
    conn = conectar()
    try:
        cur = conn.cursor()
        resultado = cur.callproc("sp_criar_pedido", (cliente_id, 0))
        conn.commit()
        return int(resultado[1])
    finally:
        conn.close()


def adicionar_item(pedido_id: int, livro_id: int, qtd: int) -> None:
    conn = conectar()
    try:
        conn.cursor().callproc("sp_adicionar_item", (pedido_id, livro_id, qtd))
    finally:
        conn.close()


def pagar_pedido(pedido_id: int) -> None:
    conn = conectar()
    try:
        conn.cursor().callproc("sp_pagar_pedido", (pedido_id,))
    finally:
        conn.close()


def cancelar_pedido(pedido_id: int) -> None:
    conn = conectar()
    try:
        conn.cursor().callproc("sp_cancelar_pedido", (pedido_id,))
    finally:
        conn.close()


# --------------------------------------- transação multi-item controlada no Python
def criar_pedido_completo(cliente_id: int, itens: list[tuple[int, int]]) -> int:
    """Cria um pedido com VÁRIOS itens em uma única transação (tudo ou nada).

    Se qualquer item falhar (ex.: estoque insuficiente), o ROLLBACK desfaz o
    pedido inteiro, inclusive os itens já inseridos e as baixas de estoque
    feitas pelos triggers.

    itens: lista de (livro_id, quantidade).
    """
    conn = conectar()
    try:
        conn.start_transaction(isolation_level="REPEATABLE READ")
        cur = conn.cursor(dictionary=True)

        cur.execute("INSERT INTO pedidos (cliente_id) VALUES (%s)", (cliente_id,))
        pedido_id = cur.lastrowid

        for livro_id, qtd in itens:
            # bloqueia a linha do livro até o fim da transação
            cur.execute(
                "SELECT preco FROM livros WHERE id = %s AND ativo = TRUE FOR UPDATE",
                (livro_id,),
            )
            livro = cur.fetchone()
            if livro is None:
                raise ValueError(f"Livro {livro_id} inexistente ou inativo.")

            # trigger valida estoque, baixa o estoque e recalcula o total
            cur.execute(
                "INSERT INTO itens_pedido (pedido_id, livro_id, quantidade, preco_unitario)"
                " VALUES (%s, %s, %s, %s)",
                (pedido_id, livro_id, qtd, livro["preco"]),
            )

        conn.commit()
        return pedido_id
    except (Error, ValueError):
        conn.rollback()
        raise
    finally:
        conn.close()
