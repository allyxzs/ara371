# ARA 371 — Teoria dos códigos corretores de erros em Haxe

![logo](assets/logo.svg)

**O erro, corrigido**

![demo](assets/demo.gif)

Um agente de teoria dos códigos corretores de erros escrito em
**Haxe** (só a biblioteca padrão, sem pacotes externos; o compilador
gera bytecode executado na VM **Neko**). Ele codifica mensagens com
Hamming(7,4), Hamming estendido SECDED(8,4) e o Golay binário
(23,12), vira bits de propósito para simular o ruído e mostra a
síndrome apontando o erro — corrigindo 1, 2 detectados e até 3
erros, conforme o código. Também calcula as cotas de Singleton e de
Hamming (esfera), a capacidade de Shannon do canal binário simétrico
e o CRC-16. As verificações são exaustivas onde dá: os 128 casos do
Hamming, os 448 erros duplos do SECDED e 12.288 decodificações do
Golay são enumerados na hora, não decorados.

A identidade visual é a do bilhete de trem perfurado: papel creme,
faixa verde da companhia, canhoto com picote e furos do condutor,
código de barras desenhado a partir da palavra-código do Golay e o
carimbo vermelho **CORRIGIDO** torto sobre o picote.

![print](assets/print.png)

## O que ele calcula

| Pergunta | Resposta do ARA 371 |
|---|---|
| Como o Hamming(7,4) acha o erro? | 1011 vira 0110011; se o ruído vira o bit 5, chega 0110111 e a síndrome 101 = 5 aponta a posição exata. Corrige de volta para 0110011 → 1011. Nos 128 casos (16 mensagens × sem erro ou 1 erro), 128/128 corrigidos. |
| E se forem 2 erros? | O Hamming comum se confunde; o SECDED(8,4) (1011 → 01100110, com paridade geral) corrige 1 erro e **detecta** 2: os 448 casos de erro duplo são todos detectados, sem corrigir o que não dá para saber. |
| Qual é o código perfeito famoso? | O Golay binário (23,12): d=7, corrige qualquer 3 erros em 23 bits. É perfeito porque 4.096 palavras × esfera de raio 3 (2.048 padrões) = 8.388.608 = 2^23 — as esferas ladrilham o espaço sem folga. |
| Quais são os pesos das palavras? | Hamming(7,4): A0=1, A3=7, A4=7, A7=1. Golay(23,12), enumerando as 4.096 palavras: A0=1, A7=253, A8=506, A11=1.288, A12=1.288, A15=506, A16=253, A23=1. Nenhuma palavra não nula abaixo da distância mínima. |
| Até onde um código pode ir? | Singleton: d ≤ n−k+1. Esfera de Hamming: 2^k · soma_{i=0}^{t} C(n,i) ≤ 2^n. Hamming(7,4), Hamming(15,11) e Golay(23,12) encostam na cota da esfera (perfeitos); o SECDED fica com folga (16×9=144 < 256), e é a folga que detecta o 2º erro. |
| Quanto ruído o canal aguenta? | No canal binário simétrico, C = 1 − H2(p): p=0,01 → C=0,919207; p=0,05 → C=0,713603; p=0,11 → C=0,500084; p=0,50 → C=0. Abaixo de C existe código bom com blocos longos; acima, não (Shannon). |
| Com que frequência o decodificador acerta? | Em p=0,05: Hamming(7,4) acerta 0,955619 das palavras e o Golay(23,12), 0,974185. Em p=0,01: 0,997969 e 0,999924. Bloco curto paga o preço; o teorema de Shannon pede bloco longo. |
| E o CRC? | CRC-16/CCITT-FALSE de "123456789" é 0x29B1 (o valor de conferência clássico) e o de "ARA 371" é 0xC565. Detecta qualquer rajada de até 16 bits, mas não corrige: pede retransmissão. |

![gráfico](assets/grafico.svg)

## Como rodar

Pré-requisitos: Haxe e Neko (no Ubuntu 24.04: `sudo apt install haxe
neko`). O lançador também aceita uma extração local dos pacotes em
`~/haxe-ara371` (sem instalar nada no sistema) ou os caminhos em
`$HAXE`/`$NEKO`.

```sh
chmod +x bin/ara371
./bin/ara371 demo        # compila o bytecode Neko na 1ª execução
make test                # 103 verificações
make serve               # página-bilhete em http://127.0.0.1:3710/
```

## Comandos

```text
$ ./bin/ara371 --version
ARA 371 1.0.0
```

```text
$ ./bin/ara371 demo
ARA 371 — Teoria dos códigos corretores de erros em Haxe
O erro, corrigido — bilhete perfurado, mensagem intacta

[1] Hamming(7,4): 1011 → 0110011 (d=3, taxa 4/7)
    o ruído vira o bit 5: 0110111 · síndrome 101 = 5
    corrige de volta: 0110011 → 1011 (128/128 casos)

[2] SECDED(8,4): 1011 → 01100110 (d=4)
    1 erro: corrige · 2 erros: detecta, não corrige
    (128 simples corrigidos, 448 duplos detectados)

[3] Golay(23,12): 101101011011 → 10110101101101100100010
    d=7, corrige 3 erros; é um código perfeito:
    4.096 × 2.048 = 8.388.608 = 2^23 (esferas sem folga)

[4] Cotas: Singleton d ≤ n−k+1; esfera de Hamming
    Hamming(7,4) e Golay(23,12) encostam na cota;
    SECDED(8,4): 16×9=144 < 256 — a folga detecta o 2º erro

[5] Shannon (canal binário simétrico): C = 1 − H2(p)
    p=0,01 → C=0,919207 · p=0,05 → C=0,713603
    p=0,11 → C=0,500084 · p=0,50 → C=0

[6] CRC-16/CCITT-FALSE: "123456789" → 0x29B1
    detecta o erro, não corrige: pede retransmissão

Do bilhete perfurado ao Golay: redundância bem gasta.
```

Outros comandos: `hamming [msg] [erro]`, `secded [msg] [erros]`,
`golay [msg] [erros]`, `limites`, `shannon [p]`, `crc [texto]`,
`verificar`, `grafico` (SVG no stdout), `pagina` (HTML no stdout),
`api <nome> [parâmetros]` (JSON) e `ajuda`. As posições dos bits
contam de 1, da esquerda para a direita.

```text
$ ./bin/ara371 golay
Golay binário (23,12): o código perfeito que corrige 3 erros

  mensagem (12 bits): 101101011011
  palavra-código:     10110101101101100100010
  gerador g(x) = x^11 + x^10 + x^6 + x^5 + x^4 + x^2 + 1
  recebida (bits 2,9,20 virados): 11110101001101100101010
  síndrome (resto por g): 10111110110 → padrão de erro de peso 3
  corrigida:          10110101101101100100010 → dados 101101011011

  pesos das 4.096 palavras (enumerados): A0=1, A7=253, A8=506, A11=1.288, A12=1.288, A15=506, A16=253, A23=1
  distância mínima 7 · taxa 12/23 = 0,521739
  perfeito: 4.096 palavras × esfera de raio 3 (2.048) = 8.388.608 = 2^23
  verificação: tabela com 2.048 síndromes; 12.288/12.288 decodificações conferidas
```

```text
$ ./bin/ara371 secded 1011 3,6
Hamming estendido SECDED(8,4): d=4, corrige 1 e detecta 2

  mensagem:       1011
  palavra-código: 01100110  (bit 8 = paridade geral)
  recebida (bits 3,6 virados): 01000010
  síndrome 101 = 5 · paridade geral par → duplo-detectado
  dois erros detectados: não dá para saber quais; pede retransmissão

  verificação exaustiva: 128/128 erros simples corrigidos, 448/448 duplos detectados
  pesos das 16 palavras: A0=1, A4=14, A8=1 · taxa 4/8 = 0,5
  não é perfeito: 16 × 9 = 144 < 256; a folga é o que detecta o 2º erro
```

```text
$ ./bin/ara371 shannon 0.05
Shannon: capacidade do canal binário simétrico (BSC)

  Cada bit vira com probabilidade p, independente.
  H2(p) = −p·log2(p) − (1−p)·log2(1−p) · C = 1 − H2(p).
  Abaixo de C existe código com taxa perto de C e erro
  tão pequeno quanto se queira (blocos longos); acima, não.

      p      H2(p)        C   P(Hamming acerta)  P(Golay acerta)
  0,00   0,000000   1,000000        1,000000          1,000000
  0,01   0,080793   0,919207        0,997969          0,999924
  0,05   0,286397   0,713603        0,955619          0,974185
  0,10   0,468996   0,531004        0,850306          0,807269
  0,11   0,499916   0,500084        0,824989          0,757493
  0,20   0,721928   0,278072        0,576717          0,296531
  0,50   1,000000   0,000000        0,062500          0,000244

  p=0,050000: H2=0,286397 · C=0,713603 bits por uso do canal
  Hamming(7,4) acerta com 0,955619; Golay(23,12), com 0,974185

  Em p=0,11 a capacidade já caiu para ~0,5: é o preço do
  ruído. Hamming (taxa 0,5714) e Golay (0,5217) vivem
  abaixo de C para p pequeno — e pagam com bloco curto.
```

## Web e API

`make serve` sobe um despachante mínimo em Python (só stdlib,
`src/servidor.py`) escutando **só em 127.0.0.1:3710**. Toda a conta, a
página HTML e o JSON são gerados pelo núcleo Haxe; o Python só recebe
a requisição e chama `bin/ara371 pagina|api ...`.

| Rota | Resposta |
|---|---|
| `GET /` | página-bilhete (HTML gerado pelo núcleo) |
| `GET /api/resumo` | projeto, tema, linguagem, slogan, porta |
| `GET /api/hamming?msg=1011&erro=5` | palavra, recebida, síndrome, corrigida |
| `GET /api/secded?msg=1011&erros=3,6` | status sem-erro/corrigido/duplo-detectado |
| `GET /api/golay?msg=101101011011&erros=2,9,20` | palavra, síndrome, peso do erro, corrigida |
| `GET /api/limites` | cotas e esferas de seis códigos |
| `GET /api/shannon?p=0.05` | entropia, capacidade e probabilidades de acerto |
| `GET /api/crc?texto=123456789` | CRC-16 em hexadecimal e decimal |

Parâmetro inválido → **400**; rota desconhecida → **404**; método
diferente de GET → **405**.

```text
$ curl -s 'http://127.0.0.1:3710/api/hamming?msg=1011&erro=5'
{"codigo":"Hamming(7,4)","mensagem":"1011","palavra":"0110011","recebida":"0110111","sindrome":5,"posicaoErro":5,"corrigida":"0110011","dados":"1011","distanciaMinima":3,"taxa":0.571429}
```

## Testes

```sh
make test
# 103/103 testes passaram
```

São 103 verificações em `tests/testes.sh` sobre a saída real do
núcleo: âncoras numéricas de cada código, determinismo da demo,
`grafico.svg` byte a byte igual ao gerado pelo núcleo, JSON da API e
códigos de saída de erro. As âncoras foram conferidas em Python antes
de serem fixadas nos testes, e o comando `verificar` enumera os casos
exaustivos em Haxe a cada execução.

## Estrutura

```text
ara371/
├── bin/ara371              lançador (acha Haxe/Neko e compila na 1ª vez)
├── src/
│   ├── Codigos.hx          núcleo matemático (códigos, cotas, Shannon, CRC)
│   ├── Main.hx             CLI, demo, gráfico, página e API
│   └── servidor.py         despachante HTTP mínimo (só 127.0.0.1)
├── tests/testes.sh         103 verificações
├── tools/make_gifs.py      demo.gif/print.png a partir da demo real
├── assets/                 logo.svg, grafico.svg, demo.gif, print.png
├── Makefile                build / test / demo / grafico / serve / clean
└── .github/workflows/ci.yml
```

## Ressalvas honestas

- **Além da capacidade, erra com confiança**: como o Golay é
  perfeito, todo padrão de 4 ou mais erros tem a síndrome de algum
  padrão de até 3 erros — o decodificador "corrige" para uma
  palavra errada, sem avisar. O mesmo vale para o Hamming com 2
  erros e o SECDED com 3. Corrigir t erros e detectar mais que isso
  ao mesmo tempo pede distância maior.
- **SECDED detecta, não corrige, o erro duplo**: a API devolve
  `"corrigida":null` nesse caso, de propósito.
- **Cotas ≠ codecs**: repetição(5,1), paridade(8,7) e
  Hamming(15,11) aparecem só na tabela de cotas; os codecs
  implementados são Hamming(7,4), SECDED(8,4), Golay(23,12) e o
  CRC-16.
- **Shannon é assintótico**: a capacidade supõe blocos longos e
  erros independentes (BSC). As probabilidades de acerto do Hamming
  e do Golay são as dos blocos curtos reais, sem fingir que
  encostam em C. O parâmetro `p` é aceito entre 0 e 0,5 (acima
  disso, inverter todos os bits devolve o mesmo canal).
- **CRC não corrige nada** e o texto da API não aceita aspas nem
  barra invertida (o JSON é montado à mão); o CRC em si é calculado
  sobre os bytes UTF-8 do texto.
- **Compilação**: a primeira execução compila Haxe → bytecode Neko
  (`build/main.n`); depois disso cada comando roda direto na VM. A
  formatação decimal é feita à mão (vírgula no texto, ponto no
  JSON/SVG), então a demo é idêntica mesmo com `env -i`.
- O servidor é um despachante de demonstração para localhost, sem
  autenticação nem TLS — não exponha a porta.

## Licença

MIT. Projeto de [allyxzs](https://github.com/allyxzs), da família ARA
de agentes matemáticos.
