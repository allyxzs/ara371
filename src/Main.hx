// Main.hx — CLI, demo, gráfico, página e API JSON do ARA 371.
// Linguagem principal: Haxe.
//
// Toda a conta mora em Codigos.hx; aqui só formatamos a saída
// (texto do bilhete, SVG, HTML e JSON), sempre com valores
// calculados na hora pelo núcleo. Saída determinística: nenhum
// relógio, nenhum aleatório, formatação decimal feita à mão
// (vírgula no texto, ponto no JSON/SVG), igual com `env -i`.

import Codigos;

class Main {
	static inline var SLOGAN = "O erro, corrigido";

	// ---------- formatação ----------

	// Decimal com casas fixas e separador escolhido, sem depender
	// de locale: fmt(0.713603, 6) = "0,713603".
	static function fmt(x:Float, casas:Int, separador:String = ","):String {
		var sinal = x < 0 ? "-" : "";
		var escala = Math.pow(10, casas);
		var arredondado = Math.round(Math.abs(x) * escala);
		var inteiro = Std.int(arredondado / escala);
		var fracao = Std.int(arredondado - inteiro * escala);
		var fs = Std.string(fracao);
		while (fs.length < casas)
			fs = "0" + fs;
		return sinal + inteiro + (casas > 0 ? separador + fs : "");
	}

	static function fmtPonto(x:Float, casas:Int):String {
		return fmt(x, casas, ".");
	}

	// Inteiro com pontos de milhar: agrupar(8388608) = "8.388.608".
	static function agrupar(n:Int):String {
		var s = Std.string(n);
		var sinal = "";
		if (s.charAt(0) == "-") {
			sinal = "-";
			s = s.substr(1);
		}
		var partes:Array<String> = [];
		while (s.length > 3) {
			partes.unshift(s.substr(s.length - 3));
			s = s.substr(0, s.length - 3);
		}
		partes.unshift(s);
		return sinal + partes.join(".");
	}

	static function hex4(v:Int):String {
		var digitos = "0123456789ABCDEF";
		var s = "";
		for (i in 0...4)
			s += digitos.charAt((v >> (12 - 4 * i)) & 15);
		return "0x" + s;
	}

	static function binario(v:Int, n:Int):String {
		return Codigos.stringDeBits(Codigos.bitsDeInt(v, n));
	}

	// "3,6" → [3, 6]; "" → []; inválido → null.
	static function parsePosicoes(s:String, maximo:Int):Array<Int> {
		if (s == null || s == "")
			return [];
		var posicoes:Array<Int> = [];
		for (parte in s.split(",")) {
			var p = Std.parseInt(parte);
			if (p == null || Std.string(p) != parte || p < 1 || p > maximo)
				return null;
			if (posicoes.indexOf(p) >= 0)
				return null;
			posicoes.push(p);
		}
		return posicoes;
	}

	// Probabilidade em [0, 0.5], escrita com ponto: "0.05".
	static function parseProb(s:String):Float {
		if (s == null || s == "")
			return -1;
		var pontos = 0;
		for (i in 0...s.length) {
			var c = s.charAt(i);
			if (c == ".")
				pontos++;
			else if (c < "0" || c > "9")
				return -1;
		}
		if (pontos > 1)
			return -1;
		var p = Std.parseFloat(s);
		if (p == null || Math.isNaN(p) || p < 0 || p > 0.5)
			return -1;
		return p;
	}

	static function erro(mensagem:String, codigo:Int):Void {
		Sys.stderr().writeString("Erro: " + mensagem + "\n");
		Sys.exit(codigo);
	}

	static function erroJson(mensagem:String, codigo:Int):Void {
		Sys.println('{"erro":"' + mensagem + '"}');
		Sys.exit(codigo);
	}

	// ---------- demo ----------

	static function demo():String {
		var msg = Codigos.bitsDeString("1011");
		var palavra = Codigos.hammingCodifica(msg);
		var recebida = Codigos.vira(palavra, [5]);
		var dec = Codigos.hammingDecodifica(recebida);
		var vh = Codigos.verificaHamming();
		var ext = Codigos.secdedCodifica(msg);
		var vs = Codigos.verificaSecded();
		var golayMsg = "101101011011";
		var golayPalavra = Codigos.golayCodificaInt(Codigos.intDeBits(Codigos.bitsDeString(golayMsg)));
		var linhas:Array<String> = [];
		linhas.push("ARA 371 — Teoria dos códigos corretores de erros em Haxe");
		linhas.push(SLOGAN + " — bilhete perfurado, mensagem intacta");
		linhas.push("");
		linhas.push("[1] Hamming(7,4): 1011 → " + Codigos.stringDeBits(palavra) + " (d=3, taxa 4/7)");
		linhas.push("    o ruído vira o bit 5: " + Codigos.stringDeBits(recebida)
			+ " · síndrome " + binario(dec.sindrome, 3) + " = " + dec.sindrome);
		linhas.push("    corrige de volta: " + Codigos.stringDeBits(dec.corrigida) + " → 1011 ("
			+ vh.ok + "/" + vh.total + " casos)");
		linhas.push("");
		linhas.push("[2] SECDED(8,4): 1011 → " + Codigos.stringDeBits(ext) + " (d=4)");
		linhas.push("    1 erro: corrige · 2 erros: detecta, não corrige");
		linhas.push("    (" + vs.simplesOk + " simples corrigidos, "
			+ agrupar(vs.duplosOk) + " duplos detectados)");
		linhas.push("");
		linhas.push("[3] Golay(23,12): " + golayMsg + " → " + binario(golayPalavra, 23));
		linhas.push("    d=7, corrige 3 erros; é um código perfeito:");
		linhas.push("    4.096 × 2.048 = 8.388.608 = 2^23 (esferas sem folga)");
		linhas.push("");
		linhas.push("[4] Cotas: Singleton d ≤ n−k+1; esfera de Hamming");
		linhas.push("    Hamming(7,4) e Golay(23,12) encostam na cota;");
		linhas.push("    SECDED(8,4): 16×9=144 < 256 — a folga detecta o 2º erro");
		linhas.push("");
		linhas.push("[5] Shannon (canal binário simétrico): C = 1 − H2(p)");
		linhas.push("    p=0,01 → C=" + fmt(Codigos.capacidadeBSC(0.01), 6)
			+ " · p=0,05 → C=" + fmt(Codigos.capacidadeBSC(0.05), 6));
		linhas.push("    p=0,11 → C=" + fmt(Codigos.capacidadeBSC(0.11), 6) + " · p=0,50 → C=0");
		linhas.push("");
		linhas.push("[6] CRC-16/CCITT-FALSE: \"123456789\" → " + hex4(Codigos.crc16("123456789")));
		linhas.push("    detecta o erro, não corrige: pede retransmissão");
		linhas.push("");
		linhas.push("Do bilhete perfurado ao Golay: redundância bem gasta.");
		return linhas.join("\n") + "\n";
	}

	// ---------- comandos do domínio ----------

	static function cmdHamming(args:Array<String>):Void {
		var msgStr = args.length > 0 ? args[0] : "1011";
		var erroStr = args.length > 1 ? args[1] : "5";
		if (!Codigos.ehBits(msgStr, 4))
			erro("a mensagem do Hamming(7,4) tem 4 bits (ex.: 1011)", 2);
		var posicoes = parsePosicoes(erroStr, 7);
		if (posicoes == null || posicoes.length > 1)
			erro("o erro é uma posição de 1 a 7 (ou vazio, sem erro)", 2);
		var palavra = Codigos.hammingCodifica(Codigos.bitsDeString(msgStr));
		var recebida = Codigos.vira(palavra, posicoes);
		var dec = Codigos.hammingDecodifica(recebida);
		var palavras = Codigos.hammingPalavras();
		var dist = Codigos.distribuicao(palavras);
		var distTxt = [for (par in dist) "A" + par[0] + "=" + par[1]].join(", ");
		var vh = Codigos.verificaHamming();
		Sys.println("Hamming(7,4): 4 bits de dados, 3 de paridade, d=3");
		Sys.println("");
		Sys.println("  mensagem:          " + msgStr);
		Sys.println("  palavra-código:    " + Codigos.stringDeBits(palavra)
			+ "  (paridades nas posições 1, 2 e 4)");
		if (posicoes.length == 1)
			Sys.println("  recebida (bit " + posicoes[0] + " virado): " + Codigos.stringDeBits(recebida));
		else
			Sys.println("  recebida (sem erro):     " + Codigos.stringDeBits(recebida));
		Sys.println("  síndrome:          " + binario(dec.sindrome, 3) + " = " + dec.sindrome
			+ (dec.sindrome == 0 ? " (nenhum erro)" : " (o erro está na posição " + dec.sindrome + ")"));
		Sys.println("  corrigida:         " + Codigos.stringDeBits(dec.corrigida)
			+ " → dados " + Codigos.stringDeBits(Codigos.hammingDados(dec.corrigida)));
		Sys.println("");
		Sys.println("  distância mínima (enumerada): " + Codigos.distanciaMinima(palavras)
			+ " · pesos das 16 palavras: " + distTxt);
		Sys.println("  verificação exaustiva: " + vh.ok + "/" + vh.total
			+ " casos (16 mensagens × sem erro ou 1 erro) corrigidos");
		Sys.println("  taxa 4/7 = " + fmt(4 / 7, 6) + " · código perfeito: 16 × 8 = 128 = 2^7");
	}

	static function cmdSecded(args:Array<String>):Void {
		var msgStr = args.length > 0 ? args[0] : "1011";
		if (!Codigos.ehBits(msgStr, 4))
			erro("a mensagem do SECDED(8,4) tem 4 bits (ex.: 1011)", 2);
		var palavra = Codigos.secdedCodifica(Codigos.bitsDeString(msgStr));
		var vs = Codigos.verificaSecded();
		Sys.println("Hamming estendido SECDED(8,4): d=4, corrige 1 e detecta 2");
		Sys.println("");
		Sys.println("  mensagem:       " + msgStr);
		Sys.println("  palavra-código: " + Codigos.stringDeBits(palavra)
			+ "  (bit 8 = paridade geral)");
		if (args.length > 1) {
			var posicoes = parsePosicoes(args[1], 8);
			if (posicoes == null || posicoes.length > 2)
				erro("os erros são 1 ou 2 posições de 1 a 8, separadas por vírgula (ex.: 3,6)", 2);
			var recebida = Codigos.vira(palavra, posicoes);
			var dec = Codigos.secdedDecodifica(recebida);
			Sys.println("  recebida (bits " + posicoes.join(",") + " virados): "
				+ Codigos.stringDeBits(recebida));
			Sys.println("  síndrome " + binario(dec.sindrome, 3) + " = " + dec.sindrome
				+ " · paridade geral " + (dec.paridadeGeral == 1 ? "ímpar" : "par")
				+ " → " + dec.status);
			if (dec.status == "duplo-detectado")
				Sys.println("  dois erros detectados: não dá para saber quais; pede retransmissão");
			else
				Sys.println("  corrigida: " + Codigos.stringDeBits(dec.corrigida)
					+ " → dados " + Codigos.stringDeBits(Codigos.hammingDados(dec.corrigida)));
		} else {
			var um = Codigos.secdedDecodifica(Codigos.vira(palavra, [5]));
			var dois = Codigos.secdedDecodifica(Codigos.vira(palavra, [3, 6]));
			Sys.println("  1 erro (bit 5):  " + Codigos.stringDeBits(Codigos.vira(palavra, [5]))
				+ " → " + um.status + " para " + Codigos.stringDeBits(um.corrigida));
			Sys.println("  2 erros (bits 3,6): " + Codigos.stringDeBits(Codigos.vira(palavra, [3, 6]))
				+ " → " + dois.status);
		}
		Sys.println("");
		Sys.println("  verificação exaustiva: " + vs.simplesOk + "/" + vs.simplesTotal
			+ " erros simples corrigidos, " + agrupar(vs.duplosOk) + "/" + agrupar(vs.duplosTotal)
			+ " duplos detectados");
		Sys.println("  pesos das 16 palavras: A0=1, A4=14, A8=1 · taxa 4/8 = 0,5");
		Sys.println("  não é perfeito: 16 × 9 = 144 < 256; a folga é o que detecta o 2º erro");
	}

	static function cmdGolay(args:Array<String>):Void {
		var msgStr = args.length > 0 ? args[0] : "101101011011";
		var errosStr = args.length > 1 ? args[1] : "2,9,20";
		if (!Codigos.ehBits(msgStr, 12))
			erro("a mensagem do Golay(23,12) tem 12 bits (ex.: 101101011011)", 2);
		var posicoes = parsePosicoes(errosStr, 23);
		if (posicoes == null || posicoes.length > 3)
			erro("os erros são até 3 posições de 1 a 23, separadas por vírgula (ex.: 2,9,20)", 2);
		var palavra = Codigos.golayCodificaInt(Codigos.intDeBits(Codigos.bitsDeString(msgStr)));
		var recebidaBits = Codigos.vira(Codigos.bitsDeInt(palavra, 23), posicoes);
		var recebida = Codigos.intDeBits(recebidaBits);
		var dec = Codigos.golayDecodificaInt(recebida);
		var dist = Codigos.golayDistribuicao();
		var distTxt = [for (par in dist) "A" + par[0] + "=" + agrupar(par[1])].join(", ");
		var vg = Codigos.verificaGolay();
		Sys.println("Golay binário (23,12): o código perfeito que corrige 3 erros");
		Sys.println("");
		Sys.println("  mensagem (12 bits): " + msgStr);
		Sys.println("  palavra-código:     " + binario(palavra, 23));
		Sys.println("  gerador g(x) = x^11 + x^10 + x^6 + x^5 + x^4 + x^2 + 1");
		if (posicoes.length > 0)
			Sys.println("  recebida (bits " + posicoes.join(",") + " virados): " + binario(recebida, 23));
		else
			Sys.println("  recebida (sem erro): " + binario(recebida, 23));
		Sys.println("  síndrome (resto por g): " + binario(dec.sindrome, 11)
			+ " → padrão de erro de peso " + dec.pesoErro);
		Sys.println("  corrigida:          " + binario(dec.corrigida, 23)
			+ " → dados " + binario(dec.corrigida >> 11, 12));
		Sys.println("");
		Sys.println("  pesos das 4.096 palavras (enumerados): " + distTxt);
		Sys.println("  distância mínima 7 · taxa 12/23 = " + fmt(12 / 23, 6));
		Sys.println("  perfeito: 4.096 palavras × esfera de raio 3 (2.048) = 8.388.608 = 2^23");
		Sys.println("  verificação: tabela com " + agrupar(vg.tabela) + " síndromes; "
			+ agrupar(vg.ok) + "/" + agrupar(vg.total) + " decodificações conferidas");
	}

	static function linhaLimite(nome:String, n:Int, k:Int, d:Int):String {
		var t = Std.int((d - 1) / 2);
		var esfera = Codigos.volumeEsfera(n, t);
		var palavras = Codigos.potencia2(k);
		var espaco = Codigos.potencia2(n);
		var perfeito = palavras * esfera == espaco;
		return "  " + nome + ": n=" + n + " k=" + k + " d=" + d + " t=" + t
			+ " · esfera=" + agrupar(esfera) + " · " + agrupar(palavras) + "×" + agrupar(esfera)
			+ "=" + agrupar(palavras * esfera) + (perfeito ? " = " : " < ") + agrupar(espaco)
			+ (perfeito ? " (perfeito)" : "") + " · Singleton d ≤ " + (n - k + 1)
			+ " · taxa " + fmt(k / n, 4);
	}

	static function cmdLimites():Void {
		Sys.println("Cotas: até onde um código pode ir");
		Sys.println("");
		Sys.println("  Singleton: d ≤ n − k + 1 (quem encosta é MDS).");
		Sys.println("  Hamming (esfera): 2^k · soma_{i=0}^{t} C(n,i) ≤ 2^n,");
		Sys.println("  com t = piso((d−1)/2); igualdade = código perfeito.");
		Sys.println("");
		Sys.println(linhaLimite("repetição (5,1) ", 5, 1, 5));
		Sys.println(linhaLimite("paridade (8,7)  ", 8, 7, 2));
		Sys.println(linhaLimite("Hamming (7,4)   ", 7, 4, 3));
		Sys.println(linhaLimite("SECDED (8,4)    ", 8, 4, 4));
		Sys.println(linhaLimite("Hamming (15,11) ", 15, 11, 3));
		Sys.println(linhaLimite("Golay (23,12)   ", 23, 12, 7));
		Sys.println("");
		Sys.println("  Repetição e paridade encostam em Singleton (são MDS),");
		Sys.println("  mas desperdiçam taxa ou distância. Hamming e Golay");
		Sys.println("  encostam na cota da esfera: as esferas de raio t em");
		Sys.println("  volta das palavras ladrilham {0,1}^n sem folga nem");
		Sys.println("  sobreposição — por isso todo padrão de até t erros");
		Sys.println("  tem uma única palavra a distância t, e a decodificação");
		Sys.println("  por síndrome nunca fica em dúvida.");
	}

	static function cmdShannon(args:Array<String>):Void {
		Sys.println("Shannon: capacidade do canal binário simétrico (BSC)");
		Sys.println("");
		Sys.println("  Cada bit vira com probabilidade p, independente.");
		Sys.println("  H2(p) = −p·log2(p) − (1−p)·log2(1−p) · C = 1 − H2(p).");
		Sys.println("  Abaixo de C existe código com taxa perto de C e erro");
		Sys.println("  tão pequeno quanto se queira (blocos longos); acima, não.");
		Sys.println("");
		Sys.println("      p      H2(p)        C   P(Hamming acerta)  P(Golay acerta)");
		for (p in [0.0, 0.01, 0.05, 0.1, 0.11, 0.2, 0.5]) {
			Sys.println("  " + fmt(p, 2) + "   " + fmt(Codigos.entropiaBinaria(p), 6)
				+ "   " + fmt(Codigos.capacidadeBSC(p), 6)
				+ "        " + fmt(Codigos.probCorrigir(7, 1, p), 6)
				+ "          " + fmt(Codigos.probCorrigir(23, 3, p), 6));
		}
		if (args.length > 0) {
			var p = parseProb(args[0]);
			if (p < 0)
				erro("p é uma probabilidade entre 0 e 0.5, com ponto (ex.: 0.05)", 2);
			Sys.println("");
			Sys.println("  p=" + fmt(p, 6) + ": H2=" + fmt(Codigos.entropiaBinaria(p), 6)
				+ " · C=" + fmt(Codigos.capacidadeBSC(p), 6)
				+ " bits por uso do canal");
			Sys.println("  Hamming(7,4) acerta com " + fmt(Codigos.probCorrigir(7, 1, p), 6)
				+ "; Golay(23,12), com " + fmt(Codigos.probCorrigir(23, 3, p), 6));
		}
		Sys.println("");
		Sys.println("  Em p=0,11 a capacidade já caiu para ~0,5: é o preço do");
		Sys.println("  ruído. Hamming (taxa 0,5714) e Golay (0,5217) vivem");
		Sys.println("  abaixo de C para p pequeno — e pagam com bloco curto.");
	}

	static function cmdCrc(args:Array<String>):Void {
		var texto = args.length > 0 ? args.join(" ") : "123456789";
		if (texto == "")
			erro("informe o texto para o CRC (ex.: crc 123456789)", 2);
		var crc = Codigos.crc16(texto);
		Sys.println("CRC-16/CCITT-FALSE: detectar sem corrigir");
		Sys.println("");
		Sys.println("  texto: \"" + texto + "\" (bytes em UTF-8)");
		Sys.println("  CRC-16: " + hex4(crc) + " (" + crc + ")");
		if (texto == "123456789")
			Sys.println("  é o valor de conferência clássico do CRC-16/CCITT-FALSE");
		Sys.println("  conferência: \"123456789\" → " + hex4(Codigos.crc16("123456789"))
			+ " · \"ARA 371\" → " + hex4(Codigos.crc16("ARA 371")));
		Sys.println("");
		Sys.println("  O resto da divisão polinomial por x^16 + x^12 + x^5 + 1");
		Sys.println("  viaja junto da mensagem; quem recebe divide de novo.");
		Sys.println("  Detecta qualquer rajada de erro de até 16 bits e todo");
		Sys.println("  erro de 1 ou 2 bits em mensagens curtas — mas não diz");
		Sys.println("  onde o erro está: a saída é pedir retransmissão.");
	}

	static function cmdVerificar():Void {
		var vh = Codigos.verificaHamming();
		var vs = Codigos.verificaSecded();
		var vg = Codigos.verificaGolay();
		var palavras = Codigos.hammingPalavras();
		Sys.println("Verificação exaustiva (enumerada agora, em Haxe)");
		Sys.println("");
		Sys.println("  Hamming(7,4): " + vh.ok + "/" + vh.total
			+ " (16 mensagens × 0 ou 1 erro) corrigidos por síndrome");
		Sys.println("  SECDED(8,4): " + vs.simplesOk + "/" + vs.simplesTotal
			+ " simples corrigidos; " + agrupar(vs.duplosOk) + "/" + agrupar(vs.duplosTotal)
			+ " duplos detectados");
		Sys.println("  Golay(23,12): tabela com " + agrupar(vg.tabela) + " síndromes (2^11); "
			+ agrupar(vg.ok) + "/" + agrupar(vg.total)
			+ " decodificações (6 mensagens × 2.048 padrões de até 3 erros)");
		Sys.println("  distância mínima do Hamming(7,4) por pares: "
			+ Codigos.distanciaMinima(palavras));
		Sys.println("  CRC-16 de \"123456789\": " + hex4(Codigos.crc16("123456789"))
			+ " (valor de conferência conhecido)");
	}

	// ---------- gráfico SVG (bilhete de trem) ----------

	static function grafico():String {
		var sb = new StringBuf();
		// papel do bilhete, faixa verde da companhia, picote à direita
		sb.add('<svg xmlns="http://www.w3.org/2000/svg" width="820" height="460" viewBox="0 0 820 460">\n');
		sb.add('<rect x="0" y="0" width="820" height="460" fill="#f3ead3"/>\n');
		sb.add('<rect x="0" y="0" width="820" height="54" fill="#1f4d3a"/>\n');
		sb.add('<text x="36" y="36" font-family="Georgia, serif" font-size="24" letter-spacing="2" fill="#f3ead3">ARA 371 — BILHETE Nº 371</text>\n');
		sb.add('<text x="560" y="36" font-family="Courier New, monospace" font-size="16" fill="#f3ead3">1ª CLASSE · BSC</text>\n');
		// canhoto perfurado
		sb.add('<line x1="668" y1="54" x2="668" y2="460" stroke="#8a7a52" stroke-width="2" stroke-dasharray="7 6"/>\n');
		var y = 76;
		while (y < 460) {
			sb.add('<circle cx="668" cy="' + y + '" r="5" fill="#e7dcc0" stroke="#8a7a52" stroke-width="1"/>\n');
			y += 34;
		}
		sb.add('<text x="744" y="96" text-anchor="middle" font-family="Georgia, serif" font-size="17" fill="#33402e">CANHOTO</text>\n');
		sb.add('<text x="744" y="124" text-anchor="middle" font-family="Courier New, monospace" font-size="14" fill="#33402e">0110011</text>\n');
		sb.add('<text x="744" y="148" text-anchor="middle" font-family="Courier New, monospace" font-size="14" fill="#33402e">1011 ok</text>\n');
		// código de barras do canhoto, a partir da palavra do Golay
		var palavra = Codigos.golayCodificaInt(0xB5B);
		var bx = 692;
		for (i in 0...23) {
			var bit = (palavra >> (22 - i)) & 1;
			var w = bit == 1 ? 3 : 1;
			sb.add('<rect x="' + bx + '" y="176" width="' + w + '" height="72" fill="#22271f"/>\n');
			bx += w + 3;
		}
		sb.add('<text x="744" y="272" text-anchor="middle" font-family="Courier New, monospace" font-size="13" fill="#33402e">101101011011</text>\n');
		sb.add('<g transform="translate(686 316) rotate(-8)"><rect x="0" y="0" width="116" height="40" fill="none" stroke="#a33327" stroke-width="3"/>'
			+ '<text x="58" y="28" text-anchor="middle" font-family="Courier New, monospace" font-size="19" font-weight="bold" fill="#a33327">CORRIGIDO</text></g>\n');
		// título do gráfico
		sb.add('<text x="36" y="92" font-family="Georgia, serif" font-size="23" fill="#26301f">Capacidade do canal binário simétrico</text>\n');
		sb.add('<text x="36" y="118" font-family="Georgia, serif" font-size="15" fill="#5c6650">C = 1 − H2(p), com as taxas do Hamming e do Golay</text>\n');
		// eixos: x de 90 a 630 (p de 0 a 0,5), y de 150 a 392 (C de 1 a 0)
		var x0 = 90.0;
		var x1 = 630.0;
		var yTopo = 150.0;
		var yBase = 392.0;
		for (i in 0...6) {
			var p = i * 0.1;
			var x = x0 + (p / 0.5) * (x1 - x0);
			sb.add('<line x1="' + fmtPonto(x, 1) + '" y1="' + fmtPonto(yTopo, 1) + '" x2="' + fmtPonto(x, 1)
				+ '" y2="' + fmtPonto(yBase, 1) + '" stroke="#ddd0ab" stroke-width="1"/>\n');
			sb.add('<text x="' + fmtPonto(x, 1) + '" y="414" text-anchor="middle" font-family="Courier New, monospace" font-size="13" fill="#5c6650">'
				+ fmt(p, 1) + '</text>\n');
		}
		for (i in 0...6) {
			var c = i * 0.2;
			var yy = yBase - c * (yBase - yTopo);
			sb.add('<line x1="' + fmtPonto(x0, 1) + '" y1="' + fmtPonto(yy, 1) + '" x2="' + fmtPonto(x1, 1)
				+ '" y2="' + fmtPonto(yy, 1) + '" stroke="#ddd0ab" stroke-width="1"/>\n');
			sb.add('<text x="80" y="' + fmtPonto(yy + 4, 1) + '" text-anchor="end" font-family="Courier New, monospace" font-size="13" fill="#5c6650">'
				+ fmt(c, 1) + '</text>\n');
		}
		sb.add('<line x1="' + fmtPonto(x0, 1) + '" y1="' + fmtPonto(yTopo, 1) + '" x2="' + fmtPonto(x0, 1)
			+ '" y2="' + fmtPonto(yBase, 1) + '" stroke="#26301f" stroke-width="2"/>\n');
		sb.add('<line x1="' + fmtPonto(x0, 1) + '" y1="' + fmtPonto(yBase, 1) + '" x2="' + fmtPonto(x1, 1)
			+ '" y2="' + fmtPonto(yBase, 1) + '" stroke="#26301f" stroke-width="2"/>\n');
		sb.add('<text x="630" y="438" text-anchor="end" font-family="Georgia, serif" font-size="15" fill="#26301f">p (probabilidade de virar o bit)</text>\n');
		sb.add('<text x="36" y="146" font-family="Georgia, serif" font-size="15" fill="#26301f">C</text>\n');
		// taxas dos códigos, tracejadas
		for (taxa in [{valor: 4 / 7, rotulo: "Hamming 4/7", cor: "#2456a6"}, {valor: 12 / 23, rotulo: "Golay 12/23", cor: "#a33327"}]) {
			var yy = yBase - taxa.valor * (yBase - yTopo);
			sb.add('<line x1="' + fmtPonto(x0, 1) + '" y1="' + fmtPonto(yy, 1) + '" x2="' + fmtPonto(x1, 1)
				+ '" y2="' + fmtPonto(yy, 1) + '" stroke="' + taxa.cor + '" stroke-width="1.5" stroke-dasharray="6 5"/>\n');
			sb.add('<text x="624" y="' + fmtPonto(yy - 6, 1) + '" text-anchor="end" font-family="Courier New, monospace" font-size="13" fill="'
				+ taxa.cor + '">' + taxa.rotulo + '</text>\n');
		}
		// curva C(p), calculada ponto a ponto
		var pontos:Array<String> = [];
		for (i in 0...51) {
			var p = i * 0.01;
			var x = x0 + (p / 0.5) * (x1 - x0);
			var yy = yBase - Codigos.capacidadeBSC(p) * (yBase - yTopo);
			pontos.push(fmtPonto(x, 1) + "," + fmtPonto(yy, 1));
		}
		sb.add('<polyline points="' + pontos.join(" ") + '" fill="none" stroke="#1f4d3a" stroke-width="3"/>\n');
		// pontos assinalados com o furador do condutor
		for (p in [0.01, 0.05, 0.11]) {
			var c = Codigos.capacidadeBSC(p);
			var x = x0 + (p / 0.5) * (x1 - x0);
			var yy = yBase - c * (yBase - yTopo);
			sb.add('<circle cx="' + fmtPonto(x, 1) + '" cy="' + fmtPonto(yy, 1)
				+ '" r="6" fill="#f3ead3" stroke="#a33327" stroke-width="3"/>\n');
			sb.add('<text x="' + fmtPonto(x + 12, 1) + '" y="' + fmtPonto(yy - 10, 1)
				+ '" font-family="Courier New, monospace" font-size="13" fill="#26301f">p=' + fmt(p, 2)
				+ ' C=' + fmt(c, 3) + '</text>\n');
		}
		sb.add('<text x="36" y="438" font-family="Courier New, monospace" font-size="13" fill="#5c6650">furo do condutor = ponto conferido</text>\n');
		sb.add('</svg>\n');
		return sb.toString();
	}

	// ---------- página HTML (bilhete) ----------

	static function codigoBarras(bits:Array<Int>, altura:Int):String {
		var sb = new StringBuf();
		var x = 0;
		for (b in bits) {
			var w = b == 1 ? 4 : 1;
			sb.add('<rect x="' + x + '" y="0" width="' + w + '" height="' + altura + '" fill="#22271f"/>');
			x += w + 3;
		}
		return '<svg width="' + x + '" height="' + altura + '" xmlns="http://www.w3.org/2000/svg">'
			+ sb.toString() + '</svg>';
	}

	static function pagina():String {
		var palavraHam = Codigos.hammingCodifica(Codigos.bitsDeString("1011"));
		var recebida = Codigos.vira(palavraHam, [5]);
		var dec = Codigos.hammingDecodifica(recebida);
		var ext = Codigos.secdedCodifica(Codigos.bitsDeString("1011"));
		var golay = Codigos.golayCodificaInt(0xB5B);
		var sb = new StringBuf();
		sb.add('<!DOCTYPE html>\n<html lang="pt-BR">\n<head>\n<meta charset="utf-8">\n');
		sb.add('<title>ARA 371 — Bilhete dos códigos corretores</title>\n');
		sb.add('<style>\n');
		sb.add('body { background:#e7dcc0; color:#26301f; font-family:Georgia, serif; margin:0; padding:28px 16px; }\n');
		sb.add('.bilhete { background:#f3ead3; border:2px solid #8a7a52; max-width:880px; margin:0 auto; }\n');
		sb.add('.faixa { background:#1f4d3a; color:#f3ead3; padding:14px 22px; display:flex; justify-content:space-between; }\n');
		sb.add('.faixa h1 { font-size:26px; letter-spacing:2px; margin:0; font-weight:normal; }\n');
		sb.add('.faixa .classe { font-family:"Courier New", monospace; font-size:14px; padding-top:8px; }\n');
		sb.add('.corpo { display:flex; }\n');
		sb.add('.principal { flex:1; padding:18px 24px 22px; }\n');
		sb.add('.canhoto { width:190px; border-left:2px dashed #8a7a52; padding:18px 14px; text-align:center; }\n');
		sb.add('h2 { font-size:20px; margin:18px 0 8px; border-bottom:1px solid #c9b98a; padding-bottom:4px; }\n');
		sb.add('.slogan { font-style:italic; font-size:18px; margin:2px 0 6px; }\n');
		sb.add('table { border-collapse:collapse; margin:8px 0; }\n');
		sb.add('th, td { border:1px solid #c9b98a; padding:5px 10px; text-align:left; font-size:15px; }\n');
		sb.add('th { background:#e7dcc0; }\n');
		sb.add('code, .mono { font-family:"Courier New", monospace; }\n');
		sb.add('.carimbo { display:inline-block; border:3px solid #a33327; color:#a33327; font-family:"Courier New", monospace; font-weight:bold; padding:4px 12px; transform:rotate(-8deg); margin:14px 0 4px; }\n');
		sb.add('input { font-family:"Courier New", monospace; padding:4px 6px; border:1px solid #8a7a52; background:#fffdf4; }\n');
		sb.add('button { font-family:Georgia, serif; background:#1f4d3a; color:#f3ead3; border:none; padding:6px 14px; cursor:pointer; }\n');
		sb.add('form { margin:10px 0; }\n');
		sb.add('.rodape { font-size:13px; color:#5c6650; border-top:1px solid #c9b98a; padding:10px 22px; }\n');
		sb.add('</style>\n</head>\n<body>\n');
		sb.add('<div class="bilhete">\n');
		sb.add('<div class="faixa"><h1>ARA 371 — BILHETE Nº 371</h1><div class="classe">1ª CLASSE · CÓDIGOS CORRETORES</div></div>\n');
		sb.add('<div class="corpo">\n<div class="principal">\n');
		sb.add('<p class="slogan">' + SLOGAN + ' — bilhete perfurado, mensagem intacta</p>\n');
		sb.add('<p>Teoria dos códigos corretores de erros em <strong>Haxe</strong>: '
			+ 'Hamming(7,4) por síndrome, SECDED(8,4), Golay(23,12), cotas, '
			+ 'capacidade de Shannon e CRC-16 — tudo calculado pelo núcleo.</p>\n');
		sb.add('<h2>Hamming(7,4): o furo no lugar errado</h2>\n');
		sb.add('<table><tr><th>etapa</th><th>bits</th></tr>');
		sb.add('<tr><td>mensagem</td><td class="mono">1011</td></tr>');
		sb.add('<tr><td>palavra-código</td><td class="mono">' + Codigos.stringDeBits(palavraHam) + '</td></tr>');
		sb.add('<tr><td>recebida (bit 5 virado)</td><td class="mono">' + Codigos.stringDeBits(recebida) + '</td></tr>');
		sb.add('<tr><td>síndrome ' + binario(dec.sindrome, 3) + ' = ' + dec.sindrome + ' → corrigida</td><td class="mono">'
			+ Codigos.stringDeBits(dec.corrigida) + '</td></tr></table>\n');
		sb.add('<h2>Os códigos do bilhete</h2>\n');
		sb.add('<table><tr><th>código</th><th>n</th><th>k</th><th>d</th><th>corrige</th><th>taxa</th></tr>');
		sb.add('<tr><td>Hamming</td><td>7</td><td>4</td><td>3</td><td>1 erro</td><td>' + fmt(4 / 7, 4) + '</td></tr>');
		sb.add('<tr><td>SECDED</td><td>8</td><td>4</td><td>4</td><td>1 erro, detecta 2</td><td>' + fmt(0.5, 4) + '</td></tr>');
		sb.add('<tr><td>Golay</td><td>23</td><td>12</td><td>7</td><td>3 erros</td><td>' + fmt(12 / 23, 4) + '</td></tr>');
		sb.add('</table>\n');
		sb.add('<p>SECDED de 1011: <code>' + Codigos.stringDeBits(ext) + '</code> · '
			+ 'Golay de 101101011011: <code>' + binario(golay, 23) + '</code></p>\n');
		sb.add('<h2>Shannon: quanto o canal aguenta</h2>\n');
		sb.add('<table><tr><th>p</th><th>H2(p)</th><th>C = 1 − H2(p)</th></tr>');
		for (p in [0.01, 0.05, 0.11, 0.5]) {
			sb.add('<tr><td>' + fmt(p, 2) + '</td><td>' + fmt(Codigos.entropiaBinaria(p), 6)
				+ '</td><td>' + fmt(Codigos.capacidadeBSC(p), 6) + '</td></tr>');
		}
		sb.add('</table>\n');
		sb.add('<p>CRC-16/CCITT-FALSE de "123456789": <code>' + hex4(Codigos.crc16("123456789")) + '</code></p>\n');
		sb.add('<h2>Conferir no guichê (API JSON)</h2>\n');
		sb.add('<form method="get" action="/api/hamming"><label>mensagem (4 bits) '
			+ '<input name="msg" value="1011" size="6"></label> <label>bit virado '
			+ '<input name="erro" value="5" size="3"></label> <button type="submit">conferir</button></form>\n');
		sb.add('<form method="get" action="/api/golay"><label>mensagem (12 bits) '
			+ '<input name="msg" value="101101011011" size="14"></label> <label>bits virados '
			+ '<input name="erros" value="2,9,20" size="9"></label> <button type="submit">conferir</button></form>\n');
		sb.add('<form method="get" action="/api/shannon"><label>p '
			+ '<input name="p" value="0.05" size="6"></label> <button type="submit">capacidade</button></form>\n');
		sb.add('</div>\n<div class="canhoto">\n');
		sb.add('<p class="mono">CANHOTO</p>\n');
		sb.add('<p class="mono">' + Codigos.stringDeBits(palavraHam) + '<br>1011 ok</p>\n');
		sb.add(codigoBarras(Codigos.bitsDeInt(golay, 23), 84) + '\n');
		sb.add('<p class="mono">101101011011</p>\n');
		sb.add('<div class="carimbo">CORRIGIDO</div>\n');
		sb.add('<p class="mono">guichê 3710<br>só localhost</p>\n');
		sb.add('</div>\n</div>\n');
		sb.add('<div class="rodape">ARA 371 · teoria dos códigos corretores de erros em Haxe · '
			+ 'servidor só em 127.0.0.1:3710 · rotas /api/resumo, /api/hamming, /api/secded, '
			+ '/api/golay, /api/limites, /api/shannon, /api/crc</div>\n');
		sb.add('</div>\n</body>\n</html>\n');
		return sb.toString();
	}

	// ---------- API JSON ----------

	static function api(nome:String, args:Array<String>):Void {
		switch (nome) {
			case "resumo":
				Sys.println('{"projeto":"ARA 371","tema":"teoria dos códigos corretores de erros",'
					+ '"linguagem":"Haxe","slogan":"' + SLOGAN + '","porta":3710}');
			case "hamming":
				var msgStr = args.length > 0 ? args[0] : "";
				var erroStr = args.length > 1 ? args[1] : "";
				if (!Codigos.ehBits(msgStr, 4))
					erroJson("msg deve ter 4 bits", 2);
				var posicoes = parsePosicoes(erroStr, 7);
				if (posicoes == null || posicoes.length > 1)
					erroJson("erro deve ser uma posicao de 1 a 7", 2);
				var palavra = Codigos.hammingCodifica(Codigos.bitsDeString(msgStr));
				var recebida = Codigos.vira(palavra, posicoes);
				var dec = Codigos.hammingDecodifica(recebida);
				Sys.println('{"codigo":"Hamming(7,4)","mensagem":"' + msgStr
					+ '","palavra":"' + Codigos.stringDeBits(palavra)
					+ '","recebida":"' + Codigos.stringDeBits(recebida)
					+ '","sindrome":' + dec.sindrome
					+ ',"posicaoErro":' + dec.sindrome
					+ ',"corrigida":"' + Codigos.stringDeBits(dec.corrigida)
					+ '","dados":"' + Codigos.stringDeBits(Codigos.hammingDados(dec.corrigida))
					+ '","distanciaMinima":3,"taxa":' + fmtPonto(4 / 7, 6) + '}');
			case "secded":
				var msgStr = args.length > 0 ? args[0] : "";
				var errosStr = args.length > 1 ? args[1] : "";
				if (!Codigos.ehBits(msgStr, 4))
					erroJson("msg deve ter 4 bits", 2);
				var posicoes = parsePosicoes(errosStr, 8);
				if (posicoes == null || posicoes.length > 2)
					erroJson("erros devem ser 1 ou 2 posicoes de 1 a 8", 2);
				var palavra = Codigos.secdedCodifica(Codigos.bitsDeString(msgStr));
				var recebida = Codigos.vira(palavra, posicoes);
				var dec = Codigos.secdedDecodifica(recebida);
				var corrigidaJson = dec.status == "duplo-detectado" ? "null"
					: '"' + Codigos.stringDeBits(dec.corrigida) + '"';
				var dadosJson = dec.status == "duplo-detectado" ? "null"
					: '"' + Codigos.stringDeBits(Codigos.hammingDados(dec.corrigida)) + '"';
				Sys.println('{"codigo":"SECDED(8,4)","mensagem":"' + msgStr
					+ '","palavra":"' + Codigos.stringDeBits(palavra)
					+ '","recebida":"' + Codigos.stringDeBits(recebida)
					+ '","sindrome":' + dec.sindrome
					+ ',"paridadeGeral":' + dec.paridadeGeral
					+ ',"status":"' + dec.status + '"'
					+ ',"corrigida":' + corrigidaJson
					+ ',"dados":' + dadosJson
					+ ',"distanciaMinima":4,"taxa":' + fmtPonto(0.5, 6) + '}');
			case "golay":
				var msgStr = args.length > 0 ? args[0] : "";
				var errosStr = args.length > 1 ? args[1] : "";
				if (!Codigos.ehBits(msgStr, 12))
					erroJson("msg deve ter 12 bits", 2);
				var posicoes = parsePosicoes(errosStr, 23);
				if (posicoes == null || posicoes.length > 3)
					erroJson("erros devem ser ate 3 posicoes de 1 a 23", 2);
				var palavra = Codigos.golayCodificaInt(Codigos.intDeBits(Codigos.bitsDeString(msgStr)));
				var recebida = Codigos.intDeBits(Codigos.vira(Codigos.bitsDeInt(palavra, 23), posicoes));
				var dec = Codigos.golayDecodificaInt(recebida);
				Sys.println('{"codigo":"Golay(23,12)","mensagem":"' + msgStr
					+ '","palavra":"' + binario(palavra, 23)
					+ '","recebida":"' + binario(recebida, 23)
					+ '","sindrome":' + dec.sindrome
					+ ',"pesoErro":' + dec.pesoErro
					+ ',"corrigida":"' + binario(dec.corrigida, 23)
					+ '","dados":"' + binario(dec.corrigida >> 11, 12)
					+ '","distanciaMinima":7,"taxa":' + fmtPonto(12 / 23, 6) + '}');
			case "limites":
				var codigos = [
					{nome: "repeticao(5,1)", n: 5, k: 1, d: 5},
					{nome: "paridade(8,7)", n: 8, k: 7, d: 2},
					{nome: "Hamming(7,4)", n: 7, k: 4, d: 3},
					{nome: "SECDED(8,4)", n: 8, k: 4, d: 4},
					{nome: "Hamming(15,11)", n: 15, k: 11, d: 3},
					{nome: "Golay(23,12)", n: 23, k: 12, d: 7}
				];
				var partes:Array<String> = [];
				for (c in codigos) {
					var t = Std.int((c.d - 1) / 2);
					var esfera = Codigos.volumeEsfera(c.n, t);
					var palavras = Codigos.potencia2(c.k);
					var espaco = Codigos.potencia2(c.n);
					partes.push('{"nome":"' + c.nome + '","n":' + c.n + ',"k":' + c.k
						+ ',"d":' + c.d + ',"t":' + t + ',"esfera":' + esfera
						+ ',"palavras":' + palavras + ',"espaco":' + espaco
						+ ',"perfeito":' + (palavras * esfera == espaco ? "true" : "false")
						+ ',"singleton":' + (c.n - c.k + 1)
						+ ',"taxa":' + fmtPonto(c.k / c.n, 6) + '}');
				}
				Sys.println('{"codigos":[' + partes.join(",") + ']}');
			case "shannon":
				var p = parseProb(args.length > 0 ? args[0] : "");
				if (p < 0)
					erroJson("p deve ser probabilidade entre 0 e 0.5", 2);
				Sys.println('{"p":' + fmtPonto(p, 6)
					+ ',"entropia":' + fmtPonto(Codigos.entropiaBinaria(p), 6)
					+ ',"capacidade":' + fmtPonto(Codigos.capacidadeBSC(p), 6)
					+ ',"probHamming74":' + fmtPonto(Codigos.probCorrigir(7, 1, p), 6)
					+ ',"probGolay2312":' + fmtPonto(Codigos.probCorrigir(23, 3, p), 6) + '}');
			case "crc":
				var texto = args.length > 0 ? args.join(" ") : "";
				if (texto == "" || texto.length > 200)
					erroJson("texto obrigatorio (ate 200 caracteres)", 2);
				for (i in 0...texto.length) {
					var c = texto.charAt(i);
					if (c == '"' || c == "\\")
						erroJson("texto sem aspas nem barra invertida", 2);
				}
				var crc = Codigos.crc16(texto);
				Sys.println('{"texto":"' + texto + '","crc16":"' + hex4(crc)
					+ '","decimal":' + crc + '}');
			default:
				erroJson("rota desconhecida", 3);
		}
	}

	static function ajuda():Void {
		Sys.println("ARA 371 — Teoria dos códigos corretores de erros em Haxe");
		Sys.println(SLOGAN);
		Sys.println("");
		Sys.println("Uso: ara371 <comando> [argumentos]");
		Sys.println("");
		Sys.println("  demo                     demonstração determinística");
		Sys.println("  hamming [msg] [erro]     Hamming(7,4): msg de 4 bits, erro 1-7");
		Sys.println("  secded [msg] [erros]     SECDED(8,4): erros ex.: 3,6");
		Sys.println("  golay [msg] [erros]      Golay(23,12): msg de 12 bits, até 3 erros");
		Sys.println("  limites                  cotas de Singleton e de Hamming");
		Sys.println("  shannon [p]              capacidade do BSC, p entre 0 e 0.5");
		Sys.println("  crc [texto]              CRC-16/CCITT-FALSE do texto");
		Sys.println("  verificar                verificações exaustivas enumeradas");
		Sys.println("  grafico                  SVG do bilhete (stdout)");
		Sys.println("  pagina                   página-bilhete HTML (stdout)");
		Sys.println("  api <nome> [parâmetros]  JSON: resumo, hamming, secded,");
		Sys.println("                           golay, limites, shannon, crc");
		Sys.println("  ajuda                    esta ajuda");
		Sys.println("  --version                ARA 371 1.0.0");
		Sys.println("");
		Sys.println("Web: make serve → http://127.0.0.1:3710/ (só localhost)");
	}

	static function main():Void {
		var args = Sys.args();
		if (args.length == 0) {
			ajuda();
			return;
		}
		var resto = args.slice(1);
		switch (args[0]) {
			case "--version", "version":
				Sys.println("ARA 371 1.0.0");
			case "demo":
				Sys.print(demo());
			case "hamming":
				cmdHamming(resto);
			case "secded":
				cmdSecded(resto);
			case "golay":
				cmdGolay(resto);
			case "limites":
				cmdLimites();
			case "shannon":
				cmdShannon(resto);
			case "crc":
				cmdCrc(resto);
			case "verificar":
				cmdVerificar();
			case "grafico":
				Sys.print(grafico());
			case "pagina":
				Sys.print(pagina());
			case "api":
				if (resto.length == 0)
					erroJson("rota desconhecida", 3);
				api(resto[0], resto.slice(1));
			case "ajuda", "--help", "-h":
				ajuda();
			default:
				Sys.stderr().writeString("Erro: comando desconhecido: " + args[0] + "\n");
				Sys.stderr().writeString("Rode ./bin/ara371 ajuda\n");
				Sys.exit(1);
		}
	}
}
