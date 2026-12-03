"""Conexão com o MySQL e execução de scripts .sql.

Autor: William Nunes Brandão
"""
import os
from contextlib import contextmanager
from pathlib import Path

import mysql.connector
from dotenv import load_dotenv

load_dotenv()

SQL_DIR = Path(__file__).resolve().parent.parent / "sql"


def _config(database: str | None = "livraria") -> dict:
    cfg = {
        "host": os.getenv("DB_HOST", "127.0.0.1"),
        "port": int(os.getenv("DB_PORT", "3306")),
        "user": os.getenv("DB_USER", "root"),
        "password": os.getenv("DB_PASSWORD", ""),
        "charset": "utf8mb4",
        "autocommit": False,
    }
    if database:
        cfg["database"] = database
    return cfg


def conectar(database: str | None = "livraria"):
    """Abre uma conexão (autocommit desligado: transações explícitas)."""
    return mysql.connector.connect(**_config(database))


@contextmanager
def cursor(dictionary: bool = True):
    """Context manager: COMMIT se tudo der certo, ROLLBACK em caso de erro."""
    conn = conectar()
    cur = conn.cursor(dictionary=dictionary)
    try:
        yield cur
        conn.commit()
    except Exception:
        conn.rollback()
        raise
    finally:
        cur.close()
        conn.close()


def dividir_script(texto: str) -> list[str]:
    """Divide um script SQL em comandos, respeitando a diretiva DELIMITER."""
    comandos, atual, delim = [], [], ";"
    for linha in texto.splitlines():
        s = linha.strip()
        if s.upper().startswith("DELIMITER "):
            delim = s.split(None, 1)[1].strip()
            continue
        if not s or s.startswith("--"):
            continue
        atual.append(linha)
        if s.endswith(delim):
            cmd = "\n".join(atual).rstrip()
            cmd = cmd[: -len(delim)].strip()
            if cmd:
                comandos.append(cmd)
            atual = []
    resto = "\n".join(atual).strip()
    if resto:
        comandos.append(resto)
    return comandos


def executar_script(arquivo: Path, conn=None) -> int:
    """Executa um arquivo .sql comando a comando. Retorna a qtd. de comandos."""
    proprio = conn is None
    if proprio:
        conn = conectar(None)  # sem database: o 01_schema.sql cria o banco
    cur = conn.cursor()
    comandos = dividir_script(arquivo.read_text(encoding="utf-8"))
    for cmd in comandos:
        cur.execute(cmd)
        if cur.with_rows:
            cur.fetchall()
    conn.commit()
    cur.close()
    if proprio:
        conn.close()
    return len(comandos)


def instalar_banco() -> None:
    """Executa, em ordem, todos os scripts da pasta sql/ (01 a 06)."""
    conn = conectar(None)
    try:
        for arq in sorted(SQL_DIR.glob("0[1-6]_*.sql")):
            n = executar_script(arq, conn)
            print(f"  ✔ {arq.name} ({n} comandos)")
    finally:
        conn.close()
