# Changelog

## 1.0.0 — 2026-12-13

- Lançamento do ARA 371: teoria dos códigos corretores de erros em
  Haxe (só a biblioteca padrão, bytecode executado na VM Neko;
  nenhum pacote externo).
- Hamming(7,4) por síndrome (128/128 casos exaustivos), Hamming
  estendido SECDED(8,4) — corrige 1 erro, detecta 2 (128 simples
  corrigidos, 448 duplos detectados) — e Golay binário cíclico
  (23,12) por tabela de 2.048 síndromes, corrigindo 3 erros.
- Distribuições de pesos enumeradas (Hamming A0=1, A3=7, A4=7, A7=1;
  Golay A7=253, A8=506, A11=A12=1.288, A15=506, A16=253), cotas de
  Singleton e de Hamming (esfera) e códigos perfeitos.
- Capacidade de Shannon do canal binário simétrico, C = 1 − H2(p),
  e probabilidade de acerto dos decodificadores.
- CRC-16/CCITT-FALSE ("123456789" → 0x29B1).
- CLI com comandos, demo determinística, página-bilhete e API JSON
  geradas pelo núcleo; servidor despachante em Python só em
  127.0.0.1:3710. Identidade de bilhete de trem perfurado.
