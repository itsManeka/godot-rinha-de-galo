class_name Quadro
extends RefCounted

## Fonte unica do quadro logico da UI (ADR 0011): le `display/window/size/viewport_*` do `project.godot` em runtime.
## Nenhum script guarda o tamanho do quadro em literal; `ControlesToqueConfig.logico()`, `SafeAreaFonte.tamanho_logico()`,
## os defaults da ponte de estado e o overlay de pausa da luta passam por aqui.

const CHAVE_LARGURA: String = "display/window/size/viewport_width"
const CHAVE_ALTURA: String = "display/window/size/viewport_height"

## Tamanho do quadro logico em px logicos (o motor ja registra o viewport do projeto como setting).
static func tamanho() -> Vector2i:
	return Vector2i(int(ProjectSettings.get_setting(CHAVE_LARGURA)), int(ProjectSettings.get_setting(CHAVE_ALTURA)))


## Mesmo tamanho, em float (layout dos controles).
static func logico() -> Vector2:
	return Vector2(tamanho())
