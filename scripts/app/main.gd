extends Control

@onready var title_label: Label = %TitleLabel
@onready var status_label: Label = %StatusLabel
@onready var start_button: Button = %StartButton


func _ready() -> void:
	title_label.text = "Legendary Football Manager"
	start_button.pressed.connect(_on_start_button_pressed)
	_update_status()


func _update_status() -> void:
	var repository = get_tree().root.get_node_or_null("DataRepository")
	var club_count: int = repository.count_records("clubs") if repository != null else 0
	status_label.text = "项目骨架已初始化，当前载入 %d 支原创俱乐部。" % club_count


func _on_start_button_pressed() -> void:
	var repository = get_tree().root.get_node_or_null("DataRepository")
	var session = get_tree().root.get_node_or_null("GameSession")
	if repository == null or session == null:
		status_label.text = "核心服务未就绪，无法开始新生涯。"
		return

	var clubs: Array = repository.get_records("clubs")
	if clubs.is_empty():
		status_label.text = "缺少俱乐部数据，无法开始新生涯。"
		return

	var club: Dictionary = clubs[0] as Dictionary
	session.start_new_game(str(club.get("id", "")))
	status_label.text = "新生涯已创建：%s" % club.get("name", "Unknown Club")
