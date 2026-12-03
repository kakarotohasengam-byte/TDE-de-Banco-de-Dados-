"""Backend Python (CLI) da Livraria - MySQL.

Autor: William Nunes Brandão

Uso:
    python -m src.main instalar     # cria banco, tabelas, views, triggers...
    python -m src.main demo         # demonstração completa
    python -m src.main catalogo | pedidos | ranking | vip | receita
    python -m src.main pedido --cliente 1 --item 1:2 --item 4:1
    python -m src.main pagar --pedido 7
    python -m src.main cancelar --pedido 7
"""
import argparse
import sys

from mysql.connector import Error

from . import repositorio as repo
from .db import SQL_DIR, executar_script, instalar_banco


def tabela(linhas: list[dict], titulo: str = "") -> None:
    if titulo:
        print(f"\n=== {titulo} ===")
    if not linhas:
        print("(sem registros)")
        return
    cols = list(linhas[0].keys())
    larg = {c: max(len(c), *(len(str(l[c])) for l in linhas)) for c in cols}
    print(" | ".join(c.ljust(larg[c]) for c in cols))
    print("-+-".join("-" * larg[c] for c in cols))
    for l in linhas:
        print(" | ".join(str(l[c]).ljust(larg[c]) for c in cols))


def estoque(livro_id: int) -> int:
    return repo.buscar_livro_por_titulo("")[livro_id - 1]["estoque"]


def demo() -> None:
    print("DEMONSTRAÇÃO - Livraria (MySQL + Python)")
    tabela(repo.listar_catalogo(), "Catálogo (VIEW vw_catalogo)")
    tabela(repo.listar_pedidos(), "Pedidos (VIEW vw_pedidos_resumo)")
    tabela(repo.ranking_livros(), "Ranking de livros (VIEW + RANK())")
    tabela(repo.clientes_vip(), "Clientes VIP (VIEW)")
    tabela(repo.receita_por_categoria(), "Receita por categoria (consulta avançada)")
    print("\nDesconto do cliente 1 (FUNCTION fn_desconto_cliente):",
          repo.desconto_do_cliente(1), "%")

    # --- Transação com sucesso
    print("\n--- Transação OK: pedido com 2 itens ---")
    pid = repo.criar_pedido_completo(3, [(1, 1), (4, 2)])
    print(f"Pedido #{pid} criado. Estoque de 'Clean Code' agora:",
          estoque(1))

    # --- Transação com falha -> ROLLBACK
    print("\n--- Transação com FALHA: 2º item sem estoque -> ROLLBACK ---")
    antes = estoque(2)
    try:
        repo.criar_pedido_completo(3, [(2, 1), (3, 9999)])
    except Error as e:
        print("Erro esperado:", e.msg)
    print(f"Estoque de 'The Pragmatic Programmer' antes={antes} depois={estoque(2)}"
          " (inalterado: rollback desfez o 1º item)")

    # --- Procedures e trigger de cancelamento
    print("\n--- Procedures + trigger: pagar e cancelar ---")
    repo.pagar_pedido(pid)
    print(f"Pedido #{pid} pago.")
    repo.cancelar_pedido(pid)
    print(f"Pedido #{pid} cancelado; trigger devolveu o estoque:",
          estoque(1))
    tabela(repo.listar_pedidos(), "Pedidos após a demonstração")


def main(argv=None) -> int:
    p = argparse.ArgumentParser(description="Livraria - MySQL + Python")
    p.add_argument("comando", choices=[
        "instalar", "demo", "consultas", "catalogo", "pedidos", "ranking",
        "vip", "receita", "pedido", "pagar", "cancelar"])
    p.add_argument("--cliente", type=int)
    p.add_argument("--pedido", type=int)
    p.add_argument("--item", action="append", default=[],
                   help="livro_id:quantidade (repetível)")
    a = p.parse_args(argv)

    try:
        if a.comando == "instalar":
            print("Instalando banco de dados...")
            instalar_banco()
            print("Concluído.")
        elif a.comando == "demo":
            demo()
        elif a.comando == "consultas":
            print("Veja sql/07_consultas_avancadas.sql (execute no MySQL).")
        elif a.comando == "catalogo":
            tabela(repo.listar_catalogo(), "Catálogo")
        elif a.comando == "pedidos":
            tabela(repo.listar_pedidos(), "Pedidos")
        elif a.comando == "ranking":
            tabela(repo.ranking_livros(), "Ranking")
        elif a.comando == "vip":
            tabela(repo.clientes_vip(), "Clientes VIP")
        elif a.comando == "receita":
            tabela(repo.receita_por_categoria(), "Receita por categoria")
        elif a.comando == "pedido":
            itens = [tuple(map(int, i.split(":"))) for i in a.item]
            pid = repo.criar_pedido_completo(a.cliente, itens)
            print(f"Pedido #{pid} criado.")
        elif a.comando == "pagar":
            repo.pagar_pedido(a.pedido)
            print("Pedido pago.")
        elif a.comando == "cancelar":
            repo.cancelar_pedido(a.pedido)
            print("Pedido cancelado.")
    except Error as e:
        print(f"Erro do MySQL: {e.msg}", file=sys.stderr)
        return 1
    except (ValueError, TypeError) as e:
        print(f"Erro: {e}", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
