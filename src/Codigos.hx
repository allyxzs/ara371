// Codigos.hx — núcleo matemático do ARA 371.
// Linguagem principal: Haxe.
//
// Teoria dos códigos corretores de erros, calculada de verdade:
// Hamming(7,4) por síndrome, Hamming estendido SECDED(8,4),
// Golay binário cíclico (23,12) por tabela de síndromes, cotas de
// Singleton e de Hamming (esfera), capacidade de Shannon do canal
// binário simétrico (BSC) e CRC-16/CCITT-FALSE. Só a biblioteca
// padrão do Haxe, executado na VM Neko; nenhum pacote externo.
//
// Convenções: bits são Array<Int> de 0/1, da esquerda para a
// direita, e as posições citadas ao usuário contam de 1.

class Codigos {
	// ---------- utilidades de bits ----------

	public static function bitsDeString(s:String):Array<Int> {
		var bits:Array<Int> = [];
		for (i in 0...s.length)
			bits.push(s.charAt(i) == "1" ? 1 : 0);
		return bits;
	}

	public static function stringDeBits(bits:Array<Int>):String {
		var sb = new StringBuf();
		for (b in bits)
			sb.add(b == 1 ? "1" : "0");
		return sb.toString();
	}

	public static function ehBits(s:String, n:Int):Bool {
		if (s == null || s.length != n)
			return false;
		for (i in 0...s.length) {
			var c = s.charAt(i);
			if (c != "0" && c != "1")
				return false;
		}
		return true;
	}

	public static function peso(bits:Array<Int>):Int {
		var p = 0;
		for (b in bits)
			p += b;
		return p;
	}

	public static function distancia(a:Array<Int>, b:Array<Int>):Int {
		var d = 0;
		for (i in 0...a.length)
			if (a[i] != b[i])
				d++;
		return d;
	}

	// Vira os bits nas posições dadas (contando de 1). Devolve cópia.
	public static function vira(bits:Array<Int>, posicoes:Array<Int>):Array<Int> {
		var copia = bits.copy();
		for (p in posicoes)
			if (p >= 1 && p <= copia.length)
				copia[p - 1] = 1 - copia[p - 1];
		return copia;
	}

	// ---------- Hamming(7,4) ----------
	// Paridades nas posições 1, 2 e 4; dados d1..d4 em 3, 5, 6, 7.
	// p1 cobre 1,3,5,7 · p2 cobre 2,3,6,7 · p4 cobre 4,5,6,7.

	public static function hammingCodifica(dados:Array<Int>):Array<Int> {
		var c = [0, 0, dados[0], 0, dados[1], dados[2], dados[3]];
		c[0] = c[2] ^ c[4] ^ c[6];
		c[1] = c[2] ^ c[5] ^ c[6];
		c[3] = c[4] ^ c[5] ^ c[6];
		return c;
	}

	// Síndrome como número de 0 a 7: 0 = sem erro; senão, é a
	// posição (de 1 a 7) do bit virado, se houve um erro só.
	public static function hammingSindrome(r:Array<Int>):Int {
		var s1 = r[0] ^ r[2] ^ r[4] ^ r[6];
		var s2 = r[1] ^ r[2] ^ r[5] ^ r[6];
		var s4 = r[3] ^ r[4] ^ r[5] ^ r[6];
		return s1 + 2 * s2 + 4 * s4;
	}

	public static function hammingDados(c:Array<Int>):Array<Int> {
		return [c[2], c[4], c[5], c[6]];
	}

	// Decodifica corrigindo até 1 erro. Devolve a palavra corrigida
	// e a síndrome encontrada (0 se nada foi corrigido).
	public static function hammingDecodifica(r:Array<Int>):{corrigida:Array<Int>, sindrome:Int} {
		var s = hammingSindrome(r);
		var corrigida = r.copy();
		if (s != 0)
			corrigida[s - 1] = 1 - corrigida[s - 1];
		return {corrigida: corrigida, sindrome: s};
	}

	// Todas as 16 palavras do Hamming(7,4), por enumeração.
	public static function hammingPalavras():Array<Array<Int>> {
		var palavras:Array<Array<Int>> = [];
		for (m in 0...16)
			palavras.push(hammingCodifica([(m >> 3) & 1, (m >> 2) & 1, (m >> 1) & 1, m & 1]));
		return palavras;
	}

	// ---------- Hamming estendido SECDED(8,4) ----------
	// Acrescenta um bit de paridade geral na posição 8. Distância
	// mínima 4: corrige 1 erro e detecta 2 (SECDED).

	public static function secdedCodifica(dados:Array<Int>):Array<Int> {
		var c = hammingCodifica(dados);
		c.push(peso(c) % 2);
		return c;
	}

	// status: "sem-erro", "corrigido" ou "duplo-detectado".
	// Lógica: paridade geral ímpar + síndrome ≠ 0 → erro simples na
	// posição da síndrome; paridade ímpar + síndrome 0 → o erro foi
	// no bit de paridade; paridade par + síndrome ≠ 0 → erro duplo.
	public static function secdedDecodifica(r:Array<Int>):{corrigida:Array<Int>, sindrome:Int, paridadeGeral:Int, status:String} {
		var s = hammingSindrome(r);
		var p = peso(r) % 2;
		var corrigida = r.copy();
		var status = "sem-erro";
		if (p == 1 && s != 0) {
			corrigida[s - 1] = 1 - corrigida[s - 1];
			status = "corrigido";
		} else if (p == 1 && s == 0) {
			corrigida[7] = 1 - corrigida[7];
			status = "corrigido";
		} else if (p == 0 && s != 0) {
			status = "duplo-detectado";
		}
		return {corrigida: corrigida, sindrome: s, paridadeGeral: p, status: status};
	}

	// ---------- Golay binário (23,12), cíclico ----------
	// Polinômio gerador g(x) = x^11 + x^10 + x^6 + x^5 + x^4 + x^2 + 1
	// (0xC75). Codificação sistemática: palavra = m·x^11 + resto da
	// divisão de m·x^11 por g. Decodificação por tabela de síndromes:
	// os 2048 padrões de erro de peso ≤ 3 têm síndromes distintas —
	// é o código perfeito, corrige qualquer 3 erros em 23 bits.

	public static inline var GOLAY_G:Int = 0xC75;

	static function grau(a:Int):Int {
		var d = 0;
		var t = a;
		while (t > 1) {
			t = t >> 1;
			d++;
		}
		return d;
	}

	// Resto da divisão polinomial sobre GF(2): XOR deslocado,
	// do termo de maior grau para o menor.
	public static function polyMod(a:Int, g:Int):Int {
		var dg = grau(g);
		var r = a;
		var s = grau(r) - dg;
		while (s >= 0) {
			if ((r & (1 << (dg + s))) != 0)
				r = r ^ (g << s);
			s--;
		}
		return r;
	}

	public static function pesoInt(v:Int):Int {
		var p = 0;
		var t = v;
		while (t > 0) {
			p += t & 1;
			t = t >> 1;
		}
		return p;
	}

	public static function golayCodificaInt(m:Int):Int {
		var deslocada = m << 11;
		return deslocada | polyMod(deslocada, GOLAY_G);
	}

	public static function intDeBits(bits:Array<Int>):Int {
		var v = 0;
		for (b in bits)
			v = (v << 1) | b;
		return v;
	}

	public static function bitsDeInt(v:Int, n:Int):Array<Int> {
		var bits:Array<Int> = [];
		for (i in 0...n)
			bits.push((v >> (n - 1 - i)) & 1);
		return bits;
	}

	static var tabelaGolay:Map<Int, Int> = null;

	// Tabela síndrome → padrão de erro (peso ≤ 3). Construída uma
	// vez, por enumeração das combinações de posições.
	public static function golayTabela():Map<Int, Int> {
		if (tabelaGolay != null)
			return tabelaGolay;
		var tabela = new Map<Int, Int>();
		tabela.set(polyMod(0, GOLAY_G), 0);
		for (i in 0...23)
			tabela.set(polyMod(1 << i, GOLAY_G), 1 << i);
		for (i in 0...23)
			for (j in i + 1...23) {
				var e = (1 << i) | (1 << j);
				tabela.set(polyMod(e, GOLAY_G), e);
			}
		for (i in 0...23)
			for (j in i + 1...23)
				for (k in j + 1...23) {
					var e = (1 << i) | (1 << j) | (1 << k);
					tabela.set(polyMod(e, GOLAY_G), e);
				}
		tabelaGolay = tabela;
		return tabela;
	}

	// Decodifica corrigindo até 3 erros. Devolve a palavra corrigida
	// (inteiro de 23 bits), o padrão de erro aplicado e seu peso.
	public static function golayDecodificaInt(r:Int):{corrigida:Int, erro:Int, pesoErro:Int, sindrome:Int} {
		var s = polyMod(r, GOLAY_G);
		var e = golayTabela().get(s);
		if (e == null)
			e = 0; // não acontece: a tabela cobre as 2048 síndromes
		return {corrigida: r ^ e, erro: e, pesoErro: pesoInt(e), sindrome: s};
	}

	// Distribuição de pesos das 4096 palavras do Golay, enumerada.
	// Devolve pares [peso, quantidade] com quantidade > 0.
	public static function golayDistribuicao():Array<Array<Int>> {
		var conta = new Map<Int, Int>();
		for (m in 0...4096) {
			var p = pesoInt(golayCodificaInt(m));
			conta.set(p, (conta.exists(p) ? conta.get(p) : 0) + 1);
		}
		var pares:Array<Array<Int>> = [];
		for (p in 0...24)
			if (conta.exists(p))
				pares.push([p, conta.get(p)]);
		return pares;
	}

	// Distribuição de pesos de uma lista de palavras (Hamming etc.).
	public static function distribuicao(palavras:Array<Array<Int>>):Array<Array<Int>> {
		var conta = new Map<Int, Int>();
		var maximo = 0;
		for (c in palavras) {
			var p = peso(c);
			if (p > maximo)
				maximo = p;
			conta.set(p, (conta.exists(p) ? conta.get(p) : 0) + 1);
		}
		var pares:Array<Array<Int>> = [];
		for (p in 0...maximo + 1)
			if (conta.exists(p))
				pares.push([p, conta.get(p)]);
		return pares;
	}

	// Distância mínima por enumeração de todos os pares.
	public static function distanciaMinima(palavras:Array<Array<Int>>):Int {
		var dmin = 1000000;
		for (i in 0...palavras.length)
			for (j in i + 1...palavras.length) {
				var d = distancia(palavras[i], palavras[j]);
				if (d < dmin)
					dmin = d;
			}
		return dmin;
	}

	// ---------- cotas e contagens ----------

	public static function combinacao(n:Int, k:Int):Int {
		if (k < 0 || k > n)
			return 0;
		var kk = k > n - k ? n - k : k;
		var r = 1;
		for (i in 1...kk + 1)
			r = Std.int(r * (n - kk + i) / i);
		return r;
	}

	// Volume da esfera de Hamming de raio t em {0,1}^n:
	// soma_{i=0}^{t} C(n, i). A cota de Hamming (empacotamento de
	// esferas) diz 2^k · volume ≤ 2^n; igualdade = código perfeito.
	public static function volumeEsfera(n:Int, t:Int):Int {
		var v = 0;
		for (i in 0...t + 1)
			v += combinacao(n, i);
		return v;
	}

	public static function potencia2(e:Int):Int {
		return 1 << e;
	}

	// ---------- Shannon: canal binário simétrico ----------

	// Entropia binária H2(p), em bits.
	public static function entropiaBinaria(p:Float):Float {
		if (p <= 0 || p >= 1)
			return 0;
		return -p * (Math.log(p) / Math.log(2)) - (1 - p) * (Math.log(1 - p) / Math.log(2));
	}

	// Capacidade do BSC com probabilidade de virar bit p: C = 1 − H2(p).
	public static function capacidadeBSC(p:Float):Float {
		return 1 - entropiaBinaria(p);
	}

	// Probabilidade de um decodificador que corrige até t erros em
	// n bits acertar, no BSC com erro p por bit (independente).
	public static function probCorrigir(n:Int, t:Int, p:Float):Float {
		var soma = 0.0;
		for (i in 0...t + 1)
			soma += combinacao(n, i) * Math.pow(p, i) * Math.pow(1 - p, n - i);
		return soma;
	}

	// ---------- CRC-16/CCITT-FALSE ----------
	// Polinômio 0x1021, valor inicial 0xFFFF, sem reflexão e sem XOR
	// final. Valor de conferência: "123456789" → 0x29B1. O CRC
	// detecta erros (inclusive qualquer rajada de até 16 bits), mas
	// não corrige: quem recebe pede retransmissão.
	// Os bytes são os do texto em UTF-8.

	public static function crc16(texto:String):Int {
		var bytes = haxe.io.Bytes.ofString(texto, UTF8);
		var crc = 0xFFFF;
		for (i in 0...bytes.length) {
			crc = crc ^ (bytes.get(i) << 8);
			for (_ in 0...8)
				crc = (crc & 0x8000) != 0 ? ((crc << 1) ^ 0x1021) & 0xFFFF : (crc << 1) & 0xFFFF;
		}
		return crc;
	}

	// ---------- verificações exaustivas ----------
	// Contagens reais, enumeradas na hora (comando `verificar` e
	// linha-resumo da demo). Nada aqui é constante decorada.

	public static function verificaHamming():{ok:Int, total:Int} {
		var ok = 0;
		var total = 0;
		for (c in hammingPalavras())
			for (e in 0...8) {
				var r = e == 0 ? c.copy() : vira(c, [e]);
				total++;
				if (stringDeBits(hammingDecodifica(r).corrigida) == stringDeBits(c))
					ok++;
			}
		return {ok: ok, total: total};
	}

	public static function verificaSecded():{simplesOk:Int, simplesTotal:Int, duplosOk:Int, duplosTotal:Int} {
		var simplesOk = 0;
		var simplesTotal = 0;
		var duplosOk = 0;
		var duplosTotal = 0;
		for (m in 0...16) {
			var c = secdedCodifica([(m >> 3) & 1, (m >> 2) & 1, (m >> 1) & 1, m & 1]);
			for (e in 1...9) {
				simplesTotal++;
				var d = secdedDecodifica(vira(c, [e]));
				if (d.status == "corrigido" && stringDeBits(d.corrigida) == stringDeBits(c))
					simplesOk++;
			}
			for (i in 1...9)
				for (j in i + 1...9) {
					duplosTotal++;
					if (secdedDecodifica(vira(c, [i, j])).status == "duplo-detectado")
						duplosOk++;
				}
		}
		return {
			simplesOk: simplesOk,
			simplesTotal: simplesTotal,
			duplosOk: duplosOk,
			duplosTotal: duplosTotal
		};
	}

	// Para 6 mensagens, todos os 2048 padrões de erro de peso ≤ 3.
	public static function verificaGolay():{ok:Int, total:Int, tabela:Int} {
		var mensagens = [0, 1, 0xABC, 0x5A5, 0xFFF, 0xB5B];
		var ok = 0;
		var total = 0;
		var tabela = golayTabela();
		for (m in mensagens) {
			var c = golayCodificaInt(m);
			for (e in tabela) {
				total++;
				if (golayDecodificaInt(c ^ e).corrigida == c)
					ok++;
			}
		}
		var tamanho = 0;
		for (_ in tabela)
			tamanho++;
		return {ok: ok, total: total, tabela: tamanho};
	}
}
