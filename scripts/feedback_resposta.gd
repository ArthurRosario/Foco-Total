extends Control

signal proxima_pergunta_solicitada
signal sair_solicitado

@export_file("*.tscn") var caminho_menu_principal: String = "res://cenas/menu_principal.tscn"

@onready var fundo_escuro: ColorRect = $ColorRect
@onready var arte_fundo: TextureRect = $TextureRect
@onready var label_feedback: Label = $feedback
@onready var label_tempo: Label = $tempo
@onready var box_botoes: HBoxContainer = $HBoxContainer

@onready var botao_sair: BaseButton = $HBoxContainer/botao_sair
@onready var botao_explicacao: BaseButton = $HBoxContainer/botao_explicacao
@onready var botao_proxima: BaseButton = $HBoxContainer/botao_proxima
@onready var label_botao_proxima: Label = $HBoxContainer/botao_proxima/Label

@onready var painel_explicacao: Control = $"explicacao"
@onready var imagem_explicacao: TextureRect = $"explicacao/TextureRect"
@onready var botao_voltar: BaseButton = $"explicacao/botao_voltar"

@onready var painel_resumo: Control = $resumo_final
@onready var label_resumo: Label = $resumo_final/VBoxContainer/Resumo
@onready var label_tempo_med: Label = $resumo_final/VBoxContainer/TempoMed
@onready var label_tempo_tot: Label = $resumo_final/VBoxContainer/TempoTot
@onready var botao_menu: BaseButton = $resumo_final/botao_menu

var _caminho_imagem: String = ""
var _explicacao_vista: bool = false
var _eh_ultima_pergunta: bool = false
var _historico: Array = []

func _ready() -> void:
	visible = false
	if painel_explicacao:
		painel_explicacao.visible = false
	if painel_resumo:
		painel_resumo.visible = false
		
	if botao_sair:
		botao_sair.pressed.connect(_on_botao_sair_pressed)
	if botao_explicacao:
		botao_explicacao.pressed.connect(_on_botao_explicacao_pressed)
	if botao_proxima:
		botao_proxima.pressed.connect(_on_botao_proxima_pressed)
	if botao_voltar:
		botao_voltar.pressed.connect(_on_botao_voltar_pressed)
	if botao_menu:
		botao_menu.pressed.connect(_on_botao_sair_pressed)

func abrir(
	acertou: bool,
	tempo_gasto: float,
	caminho_imagem: String,
	eh_ultima: bool = false,
	historico: Array = []
) -> void:
	_caminho_imagem = caminho_imagem
	_explicacao_vista = false
	_eh_ultima_pergunta = eh_ultima
	_historico = historico
	
	if painel_resumo:
		painel_resumo.visible = false
	_alternar_visibilidade_explicacao(false)
	
	if label_feedback:
		label_feedback.text = "ACERTOU!" if acertou else "ERROU!"
	if label_tempo:
		label_tempo.text = "TEMPO: %.1fs" % tempo_gasto
	if label_botao_proxima:
		label_botao_proxima.text = "FINALIZAR" if _eh_ultima_pergunta else "PRÓXIMA"
		
	_set_proxima_habilitada(acertou)
	visible = true

func _alternar_visibilidade_explicacao(mostrando_explicacao: bool) -> void:
	if painel_explicacao:
		painel_explicacao.visible = mostrando_explicacao
		
	var mostrar_feedback := not mostrando_explicacao and (not painel_resumo or not painel_resumo.visible)
	if arte_fundo:
		arte_fundo.visible = mostrar_feedback
	if label_feedback:
		label_feedback.visible = mostrar_feedback
	if label_tempo:
		label_tempo.visible = mostrar_feedback
	if box_botoes:
		box_botoes.visible = mostrar_feedback

func _set_proxima_habilitada(habilitada: bool) -> void:
	if not botao_proxima:
		return
	botao_proxima.disabled = not habilitada
	botao_proxima.modulate.a = 1.0 if habilitada else 0.45

func _on_botao_explicacao_pressed() -> void:
	if imagem_explicacao:
		if _caminho_imagem != "" and ResourceLoader.exists(_caminho_imagem):
			imagem_explicacao.texture = load(_caminho_imagem)
		else:
			imagem_explicacao.texture = null
			
	_alternar_visibilidade_explicacao(true)
	_explicacao_vista = true

func _on_botao_voltar_pressed() -> void:
	_alternar_visibilidade_explicacao(false)
	if _explicacao_vista:
		_set_proxima_habilitada(true)

func _on_botao_proxima_pressed() -> void:
	if botao_proxima and botao_proxima.disabled:
		return
		
	if _eh_ultima_pergunta:
		_mostrar_resumo_final()
		return
		
	visible = false
	proxima_pergunta_solicitada.emit()

func _formatar_tempo_mm_ss(segundos_totais: float) -> String:
	var total_seg: int = max(0, int(round(segundos_totais)))
	var minutos: int = int(total_seg / 60.0)
	var segundos: int = total_seg % 60
	return "%02d:%02d s" % [minutos, segundos]

func _mostrar_resumo_final() -> void:
	if arte_fundo:
		arte_fundo.visible = false
	if label_feedback:
		label_feedback.visible = false
	if label_tempo:
		label_tempo.visible = false
	if box_botoes:
		box_botoes.visible = false
	if painel_explicacao:
		painel_explicacao.visible = false
		
	var linhas: Array[String] = ["RESUMO:"]
	var soma_tempo: float = 0.0
	
	for idx in range(_historico.size()):
		var item = _historico[idx]
		var num_raw = item.get("numero", idx + 1)
		var num_str := str(num_raw)
		if num_str.is_valid_int() and int(num_str) < 10:
			num_str = "%02d" % int(num_str)
			
		var tempo_q: float = float(item.get("tempo", 0.0))
		var acertou_q: bool = bool(item.get("acertou", false))
		var status_str := "Acertou" if acertou_q else "Errou"
		
		soma_tempo += tempo_q
		linhas.append("Questão %s - Tempo: %s - %s" % [num_str, _formatar_tempo_mm_ss(tempo_q), status_str])
		
	if label_resumo:
		label_resumo.text = "\n".join(linhas)
		
	var qtd := _historico.size()
	var media_tempo := (soma_tempo / float(qtd)) if qtd > 0 else 0.0
	
	if label_tempo_med:
		label_tempo_med.text = "Tempo Médio: %s" % _formatar_tempo_mm_ss(media_tempo)
	if label_tempo_tot:
		label_tempo_tot.text = "Tempo Total: %s" % _formatar_tempo_mm_ss(soma_tempo)
		
	if painel_resumo:
		painel_resumo.visible = true

func _on_botao_sair_pressed() -> void:
	get_tree().change_scene_to_file(caminho_menu_principal)
	
func _on_botao_menu_pressed() -> void:
	get_tree().change_scene_to_file(caminho_menu_principal)
