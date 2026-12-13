# Makefile do ARA 371 — Teoria dos códigos corretores de erros em Haxe.
# Usa ~/haxe-ara371 (extração local dos .debs) se existir; senão,
# haxe/neko do PATH. O lançador bin/ara371 faz a mesma procura.

.PHONY: build test demo grafico serve clean

build:
	./bin/ara371 --version >/dev/null

test: build
	sh tests/testes.sh

demo: build
	./bin/ara371 demo

grafico: build
	./bin/ara371 grafico > assets/grafico.svg

serve: build
	python3 src/servidor.py 3710

clean:
	rm -rf build
