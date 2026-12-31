#!/usr/bin/env python3
"""Sirve los prototipos en la red local y guarda cada partida en lab/datos/partidas.jsonl.

Uso: python3 lab/servidor.py [puerto]     (8000 si no se indica; Ctrl+C para cerrar)
Solo entrega los archivos de los prototipos: nunca lab/datos/ ni el resto del repo.
"""
import json
import socket
import sys
from datetime import datetime
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
from threading import Lock
from urllib.parse import unquote, urlsplit

LAB = Path(__file__).resolve().parent
FUENTE = LAB.parent / "web-hub" / "arcade.ttf"
DATOS = LAB / "datos"
TIPOS = {".html": "text/html", ".js": "text/javascript", ".css": "text/css"}
MAXIMO = 200_000  # bytes por partida
candado = Lock()


def leer_ids():
    archivo = DATOS / "partidas.jsonl"
    if not archivo.exists():
        return set()
    with open(archivo, encoding="utf-8") as lineas:
        return {json.loads(linea).get("id") for linea in lineas if linea.strip()}


guardados = leer_ids()  # el navegador reintenta: cada partida se guarda una sola vez


class Lab(SimpleHTTPRequestHandler):
    def archivo(self):
        ruta = unquote(urlsplit(self.path).path)
        if ruta == "/arcade.ttf":
            return FUENTE, "font/ttf"
        destino = (LAB / ruta.lstrip("/")).resolve()
        if destino.is_dir():
            destino = destino / "index.html"
        dentro = destino.is_relative_to(LAB) and not destino.is_relative_to(DATOS)
        if dentro and destino.is_file() and destino.suffix in TIPOS:
            return destino, TIPOS[destino.suffix] + "; charset=utf-8"
        return None, None

    def do_GET(self):
        ruta = urlsplit(self.path).path
        if not ruta.endswith("/") and (LAB / unquote(ruta).lstrip("/")).is_dir():
            self.send_response(301)
            self.send_header("Location", "/" + ruta.strip("/") + "/")
            self.end_headers()
            return
        archivo, tipo = self.archivo()
        if not archivo:
            self.send_error(404)
            return
        cuerpo = archivo.read_bytes()
        self.send_response(200)
        self.send_header("Content-Type", tipo)
        self.send_header("Content-Length", str(len(cuerpo)))
        self.send_header("Cache-Control", "no-store")  # siempre la última versión
        self.end_headers()
        self.wfile.write(cuerpo)

    do_HEAD = None

    def do_POST(self):
        try:
            largo = int(self.headers.get("Content-Length", 0))
            if self.path != "/resultado" or not 0 < largo <= MAXIMO:
                raise ValueError
            partida = json.loads(self.rfile.read(largo))
            if not isinstance(partida, dict) or not isinstance(partida.get("id"), str):
                raise ValueError
        except ValueError:
            self.send_error(400)
            return
        partida["recibido"] = datetime.now().isoformat(timespec="seconds")
        with candado:
            if partida["id"] not in guardados:
                DATOS.mkdir(exist_ok=True)
                with open(DATOS / "partidas.jsonl", "a", encoding="utf-8") as salida:
                    salida.write(json.dumps(partida, ensure_ascii=False) + "\n")
                guardados.add(partida["id"])
        self.send_response(204)
        self.end_headers()

    def log_message(self, *args):
        pass


def ip_local():
    # No envía nada: solo pregunta qué dirección usaría para salir a la red.
    with socket.socket(socket.AF_INET, socket.SOCK_DGRAM) as s:
        try:
            s.connect(("192.0.2.1", 9))
            return s.getsockname()[0]
        except OSError:
            return "127.0.0.1"


if __name__ == "__main__":
    puerto = int(sys.argv[1]) if len(sys.argv) > 1 else 8000
    servidor = ThreadingHTTPServer(("0.0.0.0", puerto), Lab)
    print(f"En esta computadora: http://localhost:{puerto}/")
    print(f"En el teléfono (mismo Wi-Fi): http://{ip_local()}:{puerto}/", flush=True)
    try:
        servidor.serve_forever()
    except KeyboardInterrupt:
        pass
