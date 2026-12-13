#!/bin/sh
# testes.sh — harness do ARA 371 (sh puro, sem framework).
# Cada verificação roda o núcleo Haxe/Neko e confere um trecho exato
# da saída (âncoras numéricas conferidas antes em Python).
# Sai com 0 se tudo passar, 1 se algo falhar.
set -u
DIR=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
cd "$DIR" || exit 1
BIN=./bin/ara371
TOTAL=0
FALHAS=0

# confere <nome> <trecho> <comando...> — espera sucesso e trecho no stdout
confere() {
  nome=$1; trecho=$2; shift 2
  TOTAL=$((TOTAL + 1))
  saida=$("$@" 2>/dev/null)
  codigo=$?
  if [ "$codigo" -ne 0 ]; then
    echo "FALHOU: $nome (código $codigo)"
    FALHAS=$((FALHAS + 1))
    return
  fi
  case "$saida" in
    *"$trecho"*) ;;
    *)
      echo "FALHOU: $nome (não achei: $trecho)"
      FALHAS=$((FALHAS + 1))
      ;;
  esac
}

# confere_codigo <nome> <código esperado> <comando...>
confere_codigo() {
  nome=$1; esperado=$2; shift 2
  TOTAL=$((TOTAL + 1))
  "$@" >/dev/null 2>&1
  codigo=$?
  if [ "$codigo" -ne "$esperado" ]; then
    echo "FALHOU: $nome (código $codigo, esperado $esperado)"
    FALHAS=$((FALHAS + 1))
  fi
}

# versão e demo
confere "versão" "ARA 371 1.0.0" $BIN --version
TOTAL=$((TOTAL + 1))
if [ "$($BIN demo)" != "$($BIN demo)" ]; then
  echo "FALHOU: demo determinística"
  FALHAS=$((FALHAS + 1))
fi
confere "demo título" "Teoria dos códigos corretores de erros em Haxe" $BIN demo
confere "demo slogan" "O erro, corrigido" $BIN demo
confere "demo hamming" "Hamming(7,4): 1011 → 0110011" $BIN demo
confere "demo síndrome" "síndrome 101 = 5" $BIN demo
confere "demo hamming casos" "128/128 casos" $BIN demo
confere "demo secded" "SECDED(8,4): 1011 → 01100110" $BIN demo
confere "demo secded contagem" "128 simples corrigidos, 448 duplos detectados" $BIN demo
confere "demo golay" "101101011011 → 10110101101101100100010" $BIN demo
confere "demo golay perfeito" "4.096 × 2.048 = 8.388.608 = 2^23" $BIN demo
confere "demo shannon 0,01" "p=0,01 → C=0,919207" $BIN demo
confere "demo shannon 0,05" "p=0,05 → C=0,713603" $BIN demo
confere "demo shannon 0,11" "p=0,11 → C=0,500084" $BIN demo
confere "demo crc" "\"123456789\" → 0x29B1" $BIN demo

# hamming
confere "hamming palavra" "palavra-código:    0110011" $BIN hamming
confere "hamming recebida" "recebida (bit 5 virado): 0110111" $BIN hamming
confere "hamming síndrome" "síndrome:          101 = 5" $BIN hamming
confere "hamming corrigida" "corrigida:         0110011 → dados 1011" $BIN hamming
confere "hamming outra msg" "palavra-código:    0100101" $BIN hamming 0101 3
confere "hamming outra síndrome" "síndrome:          011 = 3" $BIN hamming 0101 3
confere "hamming dmin" "distância mínima (enumerada): 3" $BIN hamming
confere "hamming pesos" "A0=1, A3=7, A4=7, A7=1" $BIN hamming
confere "hamming exaustivo" "verificação exaustiva: 128/128" $BIN hamming
confere "hamming taxa" "taxa 4/7 = 0,571429" $BIN hamming
confere_codigo "hamming msg inválida sai 2" 2 $BIN hamming 1021
confere_codigo "hamming erro inválido sai 2" 2 $BIN hamming 1011 9

# secded
confere "secded palavra" "palavra-código: 01100110" $BIN secded
confere "secded um erro" "1 erro (bit 5):  01101110 → corrigido para 01100110" $BIN secded
confere "secded dois erros" "2 erros (bits 3,6): 01000010 → duplo-detectado" $BIN secded
confere "secded exaustivo" "128/128 erros simples corrigidos, 448/448 duplos detectados" $BIN secded
confere "secded pesos" "A0=1, A4=14, A8=1" $BIN secded
confere "secded folga" "16 × 9 = 144 < 256" $BIN secded
confere "secded específico" "síndrome 101 = 5 · paridade geral par → duplo-detectado" $BIN secded 1011 3,6
confere_codigo "secded três erros sai 2" 2 $BIN secded 1011 1,2,3

# golay
confere "golay palavra" "palavra-código:     10110101101101100100010" $BIN golay
confere "golay recebida" "recebida (bits 2,9,20 virados): 11110101001101100101010" $BIN golay
confere "golay síndrome" "síndrome (resto por g): 10111110110 → padrão de erro de peso 3" $BIN golay
confere "golay corrigida" "corrigida:          10110101101101100100010 → dados 101101011011" $BIN golay
confere "golay gerador" "g(x) = x^11 + x^10 + x^6 + x^5 + x^4 + x^2 + 1" $BIN golay
confere "golay pesos" "A0=1, A7=253, A8=506, A11=1.288, A12=1.288, A15=506, A16=253, A23=1" $BIN golay
confere "golay taxa" "taxa 12/23 = 0,521739" $BIN golay
confere "golay perfeito" "4.096 palavras × esfera de raio 3 (2.048) = 8.388.608 = 2^23" $BIN golay
confere "golay verificação" "tabela com 2.048 síndromes; 12.288/12.288" $BIN golay
confere_codigo "golay msg curta sai 2" 2 $BIN golay 1011
confere_codigo "golay quatro erros sai 2" 2 $BIN golay 101101011011 1,2,3,4

# limites
confere "limites singleton" "Singleton: d ≤ n − k + 1" $BIN limites
confere "limites repetição" "repetição (5,1) : n=5 k=1 d=5 t=2 · esfera=16 · 2×16=32 = 32 (perfeito)" $BIN limites
confere "limites paridade" "paridade (8,7)  : n=8 k=7 d=2 t=0 · esfera=1 · 128×1=128 < 256" $BIN limites
confere "limites hamming" "Hamming (7,4)   : n=7 k=4 d=3 t=1 · esfera=8 · 16×8=128 = 128 (perfeito)" $BIN limites
confere "limites secded" "SECDED (8,4)    : n=8 k=4 d=4 t=1 · esfera=9 · 16×9=144 < 256" $BIN limites
confere "limites hamming15" "Hamming (15,11) : n=15 k=11 d=3 t=1 · esfera=16 · 2.048×16=32.768 = 32.768 (perfeito)" $BIN limites
confere "limites golay" "Golay (23,12)   : n=23 k=12 d=7 t=3 · esfera=2.048 · 4.096×2.048=8.388.608 = 8.388.608 (perfeito)" $BIN limites

# shannon
confere "shannon fórmula" "C = 1 − H2(p)" $BIN shannon
confere "shannon p=0,01" "0,01   0,080793   0,919207        0,997969          0,999924" $BIN shannon
confere "shannon p=0,05" "0,05   0,286397   0,713603        0,955619          0,974185" $BIN shannon
confere "shannon p=0,11" "0,11   0,499916   0,500084" $BIN shannon
confere "shannon p=0,50" "0,50   1,000000   0,000000" $BIN shannon
confere "shannon específico" "p=0,050000: H2=0,286397 · C=0,713603" $BIN shannon 0.05
confere_codigo "shannon p inválido sai 2" 2 $BIN shannon 0.9
confere_codigo "shannon p texto sai 2" 2 $BIN shannon abc

# crc
confere "crc valor" "CRC-16: 0x29B1 (10673)" $BIN crc
confere "crc conferência" "\"ARA 371\" → 0xC565" $BIN crc
confere "crc específico" "CRC-16: 0xC565 (50533)" $BIN crc ARA 371
confere "crc polinômio" "x^16 + x^12 + x^5 + 1" $BIN crc

# verificar
confere "verificar hamming" "Hamming(7,4): 128/128" $BIN verificar
confere "verificar secded" "448/448 duplos detectados" $BIN verificar
confere "verificar golay" "12.288/12.288 decodificações" $BIN verificar
confere "verificar crc" "CRC-16 de \"123456789\": 0x29B1" $BIN verificar

# gráfico e página
TOTAL=$((TOTAL + 1))
if [ "$($BIN grafico)" != "$(cat assets/grafico.svg)" ]; then
  echo "FALHOU: grafico byte a byte com assets/grafico.svg"
  FALHAS=$((FALHAS + 1))
fi
confere "grafico svg" "<svg xmlns=" $BIN grafico
confere "grafico bilhete" "ARA 371 — BILHETE Nº 371" $BIN grafico
confere "grafico título" "Capacidade do canal binário simétrico" $BIN grafico
confere "grafico carimbo" "CORRIGIDO" $BIN grafico
confere "grafico ponto" "p=0,05 C=0,714" $BIN grafico
confere "página bilhete" "ARA 371 — BILHETE Nº 371" $BIN pagina
confere "página slogan" "O erro, corrigido" $BIN pagina
confere "página carimbo" "CORRIGIDO" $BIN pagina
confere "página tabela golay" "<td>Golay</td><td>23</td><td>12</td><td>7</td>" $BIN pagina
confere "página formulário" "action=\"/api/hamming\"" $BIN pagina
confere "página crc" "0x29B1" $BIN pagina

# API JSON
confere "api resumo" "\"projeto\":\"ARA 371\"" $BIN api resumo
confere "api resumo porta" "\"porta\":3710" $BIN api resumo
confere "api resumo linguagem" "\"linguagem\":\"Haxe\"" $BIN api resumo
confere "api hamming" "\"palavra\":\"0110011\",\"recebida\":\"0110111\",\"sindrome\":5" $BIN api hamming 1011 5
confere "api hamming corrigida" "\"corrigida\":\"0110011\",\"dados\":\"1011\"" $BIN api hamming 1011 5
confere "api hamming sem erro" "\"sindrome\":0" $BIN api hamming 1011
confere "api secded duplo" "\"status\":\"duplo-detectado\",\"corrigida\":null" $BIN api secded 1011 3,6
confere "api secded corrigido" "\"status\":\"corrigido\",\"corrigida\":\"01100110\"" $BIN api secded 1011 5
confere "api golay" "\"palavra\":\"10110101101101100100010\"" $BIN api golay 101101011011 2,9,20
confere "api golay peso erro" "\"pesoErro\":3" $BIN api golay 101101011011 2,9,20
confere "api golay dados" "\"dados\":\"101101011011\",\"distanciaMinima\":7" $BIN api golay 101101011011 2,9,20
confere "api limites golay" "\"nome\":\"Golay(23,12)\",\"n\":23,\"k\":12,\"d\":7,\"t\":3,\"esfera\":2048" $BIN api limites
confere "api limites perfeito" "\"espaco\":8388608,\"perfeito\":true" $BIN api limites
confere "api shannon" "\"entropia\":0.286397,\"capacidade\":0.713603" $BIN api shannon 0.05
confere "api shannon prob" "\"probHamming74\":0.955619,\"probGolay2312\":0.974185" $BIN api shannon 0.05
confere "api crc" "\"crc16\":\"0x29B1\",\"decimal\":10673" $BIN api crc 123456789
confere_codigo "api msg inválida sai 2" 2 $BIN api hamming 1021 5
confere_codigo "api p inválido sai 2" 2 $BIN api shannon 0.9
confere_codigo "api crc vazio sai 2" 2 $BIN api crc
confere_codigo "api rota desconhecida sai 3" 3 $BIN api nada
confere_codigo "comando desconhecido sai 1" 1 $BIN voar
confere "ajuda" "Uso: ara371 <comando>" $BIN ajuda

echo "$((TOTAL - FALHAS))/$TOTAL testes passaram"
[ "$FALHAS" -eq 0 ]
