shader_type canvas_item;
// Pos-processo do esteira3d: a regra de linhas internas (secao 2) e de contorno externo (secao 4) de
// spritekiln/pixelize.py (compose), e a COR FINAL do modelo. O quadro tem o tamanho da spec: um texel por pixel.
// Entradas (QuadroLinhas.gd):
//   tex_cor  (passe de cor): R = codigo da faixa do tom (Modelo3D.gd); decodificado pelo alvo mais proximo (`alvos`).
//            No fundo, e a sombra de contato (cor e alfa do passe 3D, preto): sai como esta.
//   tex_id   (passe de ids): profundidade em R/G e id da superficie em B (ids.gdshader).
//   tab_sup  [s, 0]: (malha, material, linha, -)          s = id da superficie
//   tab_mat  [m, 0]: (contorno, emissivo, -, -)            m = id do material
//   tab_pal  [col, m]: PALETA. Linha = material (1..N); coluna 0..5 = faixa do tom (ramp[min(f, n-1)]);
//            6 = cor da linha (linha_tom); 7 = cor do contorno (cor_contorno); 8 = cor emissiva (ramp[band]).
// Toda cor de saida e um texel da paleta, lido com filtro Nearest: nao passa pela conta de cor do renderer, entao
// sai exatamente a cor da spec no Forward+, no Compatibility e no WebGL2. Nenhuma constante de personagem aqui.
uniform sampler2D tex_cor : filter_nearest;
uniform sampler2D tex_id : filter_nearest;
uniform sampler2D tab_sup : filter_nearest;
uniform sampler2D tab_mat : filter_nearest;
uniform sampler2D tab_pal : filter_nearest;
uniform float limiar_linha = 0.01;
uniform float limiar_diagonal = 0.04;
// Alvo em fracao (byte/255) de cada faixa do passe de cor: a faixa e a de alvo mais proximo do codigo lido.
uniform float alvos[6];

const int COL_LINHA = 6;
const int COL_CONTORNO = 7;
const int COL_EMISSIVO = 8;

float byte_de(float v) {
	return floor(v * 255.0 + 0.5);
}

bool dentro(ivec2 q) {
	ivec2 t = textureSize(tex_id, 0);
	return q.x >= 0 && q.y >= 0 && q.x < t.x && q.y < t.y;
}

// id da superficie do pixel (B = 64 + id, ids.gdshader); 0 = fundo (ou fora do quadro, como o `shift` do motor)
int sup_de(ivec2 q) {
	if (!dentro(q)) {
		return 0;
	}
	int k = int(byte_de(texelFetch(tex_id, q, 0).b));
	return k < 64 ? 0 : k - 64;
}

// profundidade do pixel, normalizada na faixa de QuadroLinhas: R = 64 + alto, G = 64 + baixo, n = alto*192 + baixo
float prof_de(ivec2 q) {
	vec4 t = texelFetch(tex_id, q, 0);
	float alto = byte_de(t.r) - 64.0;
	float baixo = byte_de(t.g) - 64.0;
	return (alto * 192.0 + baixo) / 36863.0;
}

// faixa do tom decodificada do codigo lido no passe de cor: a de alvo mais proximo
int faixa_de(float codigo) {
	int melhor = 0;
	float erro = 1000.0;
	for (int i = 0; i < 6; i++) {
		float e = abs(codigo - alvos[i]);
		if (e < erro) {
			erro = e;
			melhor = i;
		}
	}
	return melhor;
}

vec3 cor_pal(int m, int coluna) {
	return texelFetch(tab_pal, ivec2(coluna, m), 0).rgb;
}

int malha_de(int s) {
	return int(byte_de(texelFetch(tab_sup, ivec2(s, 0), 0).r));
}

int mat_de(int s) {
	return int(byte_de(texelFetch(tab_sup, ivec2(s, 0), 0).g));
}

bool linha_de(int s) {
	return byte_de(texelFetch(tab_sup, ivec2(s, 0), 0).b) > 0.5;
}

bool contorno_de(int m) {
	return texelFetch(tab_mat, ivec2(m, 0), 0).r > 0.5;
}

bool emissivo_de(int m) {
	return texelFetch(tab_mat, ivec2(m, 0), 0).g > 0.5;
}

// material que da a cor do contorno ao pixel de fundo q: o 1o vizinho solido (ordem do N4 do motor: esquerda,
// direita, cima, baixo) cujo material tem contorno; 0 = nenhum
int dono_de(ivec2 q) {
	int s = sup_de(q + ivec2(-1, 0));
	if (s > 0 && contorno_de(mat_de(s))) {
		return mat_de(s);
	}
	s = sup_de(q + ivec2(1, 0));
	if (s > 0 && contorno_de(mat_de(s))) {
		return mat_de(s);
	}
	s = sup_de(q + ivec2(0, -1));
	if (s > 0 && contorno_de(mat_de(s))) {
		return mat_de(s);
	}
	s = sup_de(q + ivec2(0, 1));
	if (s > 0 && contorno_de(mat_de(s))) {
		return mat_de(s);
	}
	return 0;
}

// pixel de contorno externo (fundo, dentro do quadro, com dono)
bool e_contorno(ivec2 q) {
	if (!dentro(q) || sup_de(q) > 0) {
		return false;
	}
	return dono_de(q) > 0;
}

// corte dos cantos em escada (pixelize.py, secao 4): o contorno sai quando dois vizinhos de contorno formam um
// canto com a diagonal solida e os dois lados do pixel livres. Usa os contornos antes do corte (o motor corta em
// ordem de linha; a diferenca aparece so em cantos encadeados).
bool cortado(ivec2 p) {
	bool cima = e_contorno(p + ivec2(0, -1));
	bool baixo = e_contorno(p + ivec2(0, 1));
	bool esq = e_contorno(p + ivec2(-1, 0));
	bool dir = e_contorno(p + ivec2(1, 0));
	if (cima && esq && sup_de(p + ivec2(-1, -1)) > 0 && sup_de(p + ivec2(0, 1)) == 0 && sup_de(p + ivec2(1, 0)) == 0) {
		return true;
	}
	if (cima && dir && sup_de(p + ivec2(1, -1)) > 0 && sup_de(p + ivec2(0, 1)) == 0 && sup_de(p + ivec2(-1, 0)) == 0) {
		return true;
	}
	if (baixo && esq && sup_de(p + ivec2(-1, 1)) > 0 && sup_de(p + ivec2(0, -1)) == 0 && sup_de(p + ivec2(1, 0)) == 0) {
		return true;
	}
	if (baixo && dir && sup_de(p + ivec2(1, 1)) > 0 && sup_de(p + ivec2(0, -1)) == 0 && sup_de(p + ivec2(-1, 0)) == 0) {
		return true;
	}
	return false;
}

void fragment() {
	ivec2 p = ivec2(FRAGCOORD.xy);
	vec4 cor = texelFetch(tex_cor, p, 0);
	int s = sup_de(p);
	if (s > 0) {
		int m = mat_de(s);
		// emissivo: cor da paleta, sem sombreado e sem linha interna
		if (emissivo_de(m)) {
			COLOR = vec4(cor_pal(m, COL_EMISSIVO), 1.0);
		} else {
			// linha interna (secao 2): o pixel mais distante ganha a linha quando um vizinho de outra peca esta mais
			// perto; diagonal so com salto maior. Os dois precisam ter a flag de linha.
			bool linha_px = false;
			if (linha_de(s)) {
				int malha = malha_de(s);
				float dp = prof_de(p);
				for (int dy = -1; dy <= 1; dy++) {
					for (int dx = -1; dx <= 1; dx++) {
						if (dx == 0 && dy == 0) {
							continue;
						}
						ivec2 q = p + ivec2(dx, dy);
						int sq = sup_de(q);
						if (sq == 0 || malha_de(sq) == malha || !linha_de(sq)) {
							continue;
						}
						float lim = (dx != 0 && dy != 0) ? limiar_diagonal : limiar_linha;
						if (prof_de(q) < dp - lim) {
							linha_px = true;
						}
					}
				}
			}
			if (linha_px) {
				COLOR = vec4(cor_pal(m, COL_LINHA), 1.0);
			} else {
				COLOR = vec4(cor_pal(m, faixa_de(cor.r)), 1.0);
			}
		}
	} else {
		int dono = dono_de(p);
		if (dono > 0 && !cortado(p)) {
			COLOR = vec4(cor_pal(dono, COL_CONTORNO), 1.0);
		} else {
			COLOR = cor;
		}
	}
}
