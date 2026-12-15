shader_type spatial;
// Passe de COR do esteira3d: so DADOS, nunca cor. A luz (light()) escolhe a faixa do tom com a mesma conta de render.py
// (shade) e pixelize.py (band_of) e grava o CODIGO dessa faixa em DIFFUSE_LIGHT (codigos[faixa], Modelo3D.gd). O
// pos-processo (linhas.gdshader) decodifica o codigo pelo alvo mais proximo e pinta a cor na paleta (material x faixa):
// a cor de saida e exatamente a da spec em qualquer renderer. O codigo e so o indice; nenhum byte escuro carrega dado.
//   wrap = clamp((N.L + 0.25) / 1.25, 0, 1)            (N.L com a luz da spec, no espaco da camera)
//   v    = ambiente + 0.98 * wrap * (0.45 + 0.55 * sombra) + rim * (wrap < 0.45)
//   rim  = clamp(N.RIM, 0, 1) * (1 - clamp(N.paraCamera, 0, 1))^2
//   faixa = lo + nº de limiares <= v (toon) | lo + floor(v^gamma * niveis * 0.999) (sem limiares), limitada a [lo, hi]
// AO nao e reproduzida (fica 1); a sombra vem do shadow map da Godot (ATTENUATION).
// Emissivo nao passa pela luz (DIFFUSE_LIGHT = 0): o pos-processo pinta a cor emissiva da paleta.
// Os valores chegam do Modelo3D.gd, que os le do sidecar <nome>.materiais.json (materiais e estilo da spec).
// Uma luz so na cena: light() atribui (=), nao soma.
render_mode specular_disabled, cull_back;

uniform float codigos[6];
uniform int faixa_lo = 0;
uniform int faixa_hi = 0;
uniform float limiares[4];
uniform int n_limiares = 0;
uniform float gamma_luz = 1.05;
uniform float luz_ambiente = 0.12;
uniform vec3 rim_mundo = vec3(0.0, 1.0, 0.0);
uniform float forca_rim = 0.0;
uniform bool emissivo = false;
// Elevacao de pecas com `priority` (pupila, sobrancelha): desenham por cima do que esta no mesmo lugar.
uniform float elevacao = 0.0;

int escolhe_tom(float v) {
	int idx = faixa_lo;
	if (n_limiares > 0) {
		for (int i = 0; i < 4; i++) {
			if (i < n_limiares && v >= limiares[i]) {
				idx++;
			}
		}
	} else {
		int niveis = faixa_hi - faixa_lo + 1;
		idx = faixa_lo + int(floor(pow(clamp(v, 0.0, 1.0), gamma_luz) * float(niveis) * 0.999));
	}
	return clamp(idx, faixa_lo, min(faixa_hi, 5));
}

void vertex() {
	VERTEX += NORMAL * elevacao;
}

void fragment() {
	ALBEDO = vec3(1.0);
	SPECULAR = 0.0;
	ROUGHNESS = 1.0;
}

void light() {
	// emissivo: sem luz, DIFFUSE_LIGHT fica 0 (o pos-processo pinta a cor emissiva da paleta)
	if (!emissivo) {
		float ndl = dot(NORMAL, LIGHT);
		float wrap = clamp((ndl + 0.25) / 1.25, 0.0, 1.0);
		vec3 rim_v = normalize((VIEW_MATRIX * vec4(rim_mundo, 0.0)).xyz);
		float rim = clamp(dot(NORMAL, rim_v), 0.0, 1.0) * pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
		float v = luz_ambiente + 0.98 * wrap * (0.45 + 0.55 * ATTENUATION);
		if (wrap < 0.45) {
			v += forca_rim * rim;
		}
		DIFFUSE_LIGHT = vec3(codigos[escolhe_tom(v)]);
	}
}
