shader_type spatial;
// Passo de ids do pos-processo de linhas (QuadroLinhas.gd): cada superficie grava, por pixel, a profundidade em R e G
// e o seu id em B. Cada byte carrega um digito em base 192 deslocado de 64 (ids.gdshader e linhas.gdshader):
//   R = 64 + alto, G = 64 + baixo, com n = alto*192 + baixo = profundidade normalizada * 36863;
//   B = 64 + id (id 1..191; B < 64 = fundo). Faixa 64..255: o Compatibility (WebGL2) so devolve os bytes baixos
//   (abaixo de ~64) deslocados ou deformados (medido na curva de SaidaCompat.gd), entao nenhum byte de dado cai ali.
// A profundidade e a distancia ao longo do eixo da camera (ortografica = a do raio do spritekiln, pixelize.py
// compara nd < depth - 0.06 em unidades do mundo). A elevacao das pecas `priority` e a mesma do tom.
render_mode unshaded, cull_back, specular_disabled;

uniform float superficie = 0.0;
uniform float prof_base = 47.0;
uniform float prof_faixa = 6.0;
uniform float elevacao = 0.0;
// Espaco de saida do viewport: Forward+ grava sRGB(valor) no passo sem luz (medido: 0.5 sai 188); o Compatibility
// grava o valor como esta. QuadroLinhas.gd liga esta flag so no Forward+ (e em qualquer renderer com sRGB).
uniform bool saida_srgb = true;

void vertex() {
	VERTEX += NORMAL * elevacao;
}

// Inverso do sRGB: o valor que, codificado em sRGB pelo viewport, sai como o byte pedido.
vec3 linear_de_srgb(vec3 c) {
	vec3 baixo = c / 12.92;
	vec3 alto = pow((c + 0.055) / 1.055, vec3(2.4));
	return mix(alto, baixo, lessThanEqual(c, vec3(0.04045)));
}

void fragment() {
	float d = clamp((-VERTEX.z - prof_base) / prof_faixa, 0.0, 1.0);
	float n = floor(d * 36863.0 + 0.5);
	float alto = floor(n / 192.0);
	float baixo = n - alto * 192.0;
	vec3 bytes = (vec3(alto, baixo, superficie) + 64.0) / 255.0;
	ALBEDO = saida_srgb ? linear_de_srgb(bytes) : bytes;
}
