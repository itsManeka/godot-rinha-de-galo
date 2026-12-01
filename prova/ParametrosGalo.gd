class_name ParametrosGalo
extends Resource

# Proporcoes do galo 3D low-poly da prova (f678). Unidades em metros do mundo 3D; a frente do galo e -Z e o chao e y=0.
# So dados: a montagem fica em MontadorGalo. Nao ha RNG aqui nem la.

@export_group("Corpo")
@export var corpo_altura: float = 0.5
@export var corpo_largura: float = 0.4
@export var corpo_comprimento: float = 0.7

@export_group("Pescoco e cabeca")
@export var pescoco_altura: float = 0.3
@export var pescoco_raio: float = 0.1
@export var cabeca_raio: float = 0.13
@export var bico_comprimento: float = 0.15
@export var crista_altura: float = 0.12

@export_group("Pernas e cauda")
@export var perna_altura: float = 0.35
@export var perna_raio: float = 0.04
@export var cauda_comprimento: float = 0.3
@export var cauda_altura: float = 0.3

@export_group("Cores")
@export var cor_corpo: Color = Color(0.55, 0.32, 0.15, 1.0)
@export var cor_cabeca: Color = Color(0.6, 0.36, 0.18, 1.0)
@export var cor_bico: Color = Color(0.95, 0.75, 0.2, 1.0)
@export var cor_crista: Color = Color(0.8, 0.1, 0.1, 1.0)
@export var cor_perna: Color = Color(0.9, 0.7, 0.2, 1.0)
@export var cor_cauda: Color = Color(0.2, 0.3, 0.25, 1.0)
