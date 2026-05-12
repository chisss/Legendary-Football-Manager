extends Control

const DEFAULT_PAGE_ID: String = "dashboard"

var _current_page_id: String = ""
var _pages: Dictionary = {}
var _nav_buttons: Dictionary = {}
var _is_initialized: bool = false
var _page_titles: Dictionary = {
	"dashboard": "Dashboard",
	"inbox": "Inbox",
	"squad": "Squad",
	"tactics": "Tactics",
	"match": "Match Center",
	"reports": "Reports",
	"club": "Club",
}


func _notification(what: int) -> void:
	if what == NOTIFICATION_SCENE_INSTANTIATED:
		_initialize_shell()


func _ready() -> void:
	_initialize_shell()


func _initialize_shell() -> void:
	if _is_initialized:
		return

	_pages = {
		"dashboard": get_node_or_null("%DashboardPage"),
		"inbox": get_node_or_null("%InboxPage"),
		"squad": get_node_or_null("%SquadPage"),
		"tactics": get_node_or_null("%TacticsPage"),
		"match": get_node_or_null("%MatchPage"),
		"reports": get_node_or_null("%ReportsPage"),
		"club": get_node_or_null("%ClubPage"),
	}
	_nav_buttons = {
		"dashboard": get_node_or_null("%DashboardNavButton"),
		"inbox": get_node_or_null("%InboxNavButton"),
		"squad": get_node_or_null("%SquadNavButton"),
		"tactics": get_node_or_null("%TacticsNavButton"),
		"match": get_node_or_null("%MatchNavButton"),
		"reports": get_node_or_null("%ReportsNavButton"),
		"club": get_node_or_null("%ClubNavButton"),
	}

	for page_id in _nav_buttons.keys():
		var button: Button = _nav_buttons[page_id] as Button
		if button == null:
			continue
		button.toggle_mode = true
		button.pressed.connect(_show_page.bind(page_id))

	_is_initialized = true
	_show_page(DEFAULT_PAGE_ID)


func get_current_page_id() -> String:
	return _current_page_id


func _show_page(page_id: String) -> void:
	if not _pages.has(page_id):
		return

	for key in _pages.keys():
		var page: Control = _pages[key] as Control
		if page != null:
			page.visible = key == page_id

	for key in _nav_buttons.keys():
		var button: Button = _nav_buttons[key] as Button
		if button != null:
			button.button_pressed = key == page_id

	_current_page_id = page_id
	var page_title_label: Label = get_node_or_null("%PageTitleLabel") as Label
	if page_title_label != null:
		page_title_label.text = str(_page_titles.get(page_id, page_id.capitalize()))
