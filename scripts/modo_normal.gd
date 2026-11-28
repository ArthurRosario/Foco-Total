extends Control

var perguntas: Array = []
var indice_atual: int = 0
var tempo_decorrido: float = 0.0
var jogo_pausado: bool = false
var aguardando_feedback: bool = false
var historico_respostas: Array = []

@onready var box_alternativas: VBoxContainer = $boxAlternativas
@onready var label_timer: Label = $timer
@onready var label_numero: Label = $fundo/numero_pergunta/Label
@onready var label_enunciado: Label = $fundo/pergunta/escrita/Label
@onready var menu_pause: Control = $menu_pause
@onready var botao_pause: TextureButton = $botao_pause
@onready var botao_confirmar: TextureButton = $botaoConfirmar
@onready var feedback_resposta: Control = $feedback_resposta


func _ready() -> void:
	carregar_json()
	_conectar_alternativas()
	carregar_pergunta()
	
	if botao_pause:
		botao_pause.pressed.connect(_on_btn_pause_pressed)
	if botao_confirmar:
		botao_confirmar.pressed.connect(_on_btn_confirmar_pressed)
		botao_confirmar.visible = false
	if feedback_resposta:
		feedback_resposta.proxima_pergunta_solicitada.connect(_on_proxima_pergunta_solicitada)
		feedback_resposta.sair_solicitado.connect(_on_sair_feedback_solicitado)

func _process(delta: float) -> void:
	if not jogo_pausado and not aguardando_feedback:
		tempo_decorrido += delta
		if label_timer:
			label_timer.text = "TIMER: %.1fs" % tempo_decorrido

func carregar_json() -> void:
	var arquivo = FileAccess.open("res://dados/modo_normal.json", FileAccess.READ)
	if arquivo:
		var texto = arquivo.get_as_text()
		var json = JSON.new()
		var erro = json.parse(texto)
		if erro == OK:
			perguntas = json.get_data()

func carregar_pergunta() -> void:
	if indice_atual >= perguntas.size():
		get_tree().change_scene_to_file("res://cenas/menu.tscn")
		return
		
	aguardando_feedback = false
	var q = perguntas[indice_atual]
	
	if label_numero:
		var num_int := int(float(str(q["numero"])))
		label_numero.text = "QUESTÃO " + str(num_int)
		
	if label_enunciado:
		label_enunciado.text = q["enunciado"]
	
	tempo_decorrido = 0.0
	if label_timer:
		label_timer.text = "TIMER: 0.0s"
	
	for filho in box_alternativas.get_children():
		if filho is CheckBox:
			filho.button_pressed = false
			
	var i = 0
	for filho in box_alternativas.get_children():
		if filho is CheckBox:
			if i < q["alternativas"].size():
				filho.text = q["alternativas"][i]
				filho.visible = true
			else:
				filho.visible = false
			i += 1
			
	_atualizar_visibilidade_confirmar()

func _conectar_alternativas() -> void:
	for filho in box_alternativas.get_children():
		if filho is CheckBox:
			filho.toggled.connect(_on_alternativa_toggled)

func _on_alternativa_toggled(_toggled_on: bool) -> void:
	_atualizar_visibilidade_confirmar()

func _atualizar_visibilidade_confirmar() -> void:
	if not botao_confirmar:
		return
	var alguma_marcada := false
	for filho in box_alternativas.get_children():
		if filho is CheckBox and filho.visible and filho.button_pressed:
			alguma_marcada = true
			break
	botao_confirmar.visible = alguma_marcada

func _on_btn_confirmar_pressed() -> void:
	if jogo_pausado or aguardando_feedback:
		return
		
	var alternativa_escolhida = -1
	var index = 0
	for filho in box_alternativas.get_children():
		if filho is CheckBox:
			if filho.button_pressed:
				alternativa_escolhida = index
				break
			index += 1
			
	if alternativa_escolhida == -1:
		return
		
	aguardando_feedback = true
	var q = perguntas[indice_atual]
	var acertou = (alternativa_escolhida == q["resposta_correta"])
	var imagem_path: String = str(q.get("explicacao_imagem", ""))
	
	var numero_limpo := int(float(str(q.get("numero", indice_atual + 1))))
	
	historico_respostas.append({
		"numero": numero_limpo,
		"tempo": tempo_decorrido,
		"acertou": acertou
	})
	
	var eh_ultima := (indice_atual == 4) or (indice_atual >= perguntas.size() - 1)
	
	if feedback_resposta:
		feedback_resposta.abrir(acertou, tempo_decorrido, imagem_path, eh_ultima, historico_respostas)

func _on_proxima_pergunta_solicitada() -> void:
	indice_atual += 1
	carregar_pergunta()

func _on_sair_feedback_solicitado() -> void:
	get_tree().change_scene_to_file("res://cenas/feedback_resposta.tscn")

func _on_btn_pause_pressed() -> void:
	if aguardando_feedback:
		return
	jogo_pausado = true
	if menu_pause:
		menu_pause.visible = true

func retomar_jogo() -> void:
	jogo_pausado = false
