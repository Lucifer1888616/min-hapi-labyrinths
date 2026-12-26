extends Node
## Drives the real game and saves frames:  godot --path . -- --shots OUTDIR

var main: Node
var out := "user://shots"

func _init(p_main: Node) -> void:
	main = p_main

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	out = args[args.find("--shots") + 1]
	DirAccess.make_dir_recursive_absolute(out)
	Save.data = Save.blank()
	_run()

func wait(s: float) -> void:
	await get_tree().create_timer(s).timeout

func snap(name: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, name])
	print("shot ", name, "  draws=", Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
		" tris=", Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))

func stage_shot(id: String, name: String, secs: float, setup := {}) -> void:
	var cfg := {"mode": "classic"}
	cfg.merge(setup)
	main.play(main.load_stage(id), cfg)
	await wait(0.1)
	var s: Session = main.session
	var bot := Bot.new(s.sim, true)
	bot.attach()
	await wait(secs)
	await snap(name)

func _run() -> void:
	await wait(0.3)
	main.show_screen("title")
	await wait(1.2)
	await snap("01_title")
	main.show_screen("menu")
	await wait(0.8)
	await snap("02_menu")
	main.show_screen("cinematic", "intro")
	await wait(1.6)
	await snap("03_cinematic")
	await stage_shot("w1s1", "04_causeway", 6.0)
	await stage_shot("w1s2", "05_stones", 5.0)
	await stage_shot("w1s3", "06_garden", 5.0)
	await stage_shot("w1s4", "07_sanctum", 5.0)
	await stage_shot("w1boss", "08_boss", 5.5)
	main.play(main.load_stage("w1s1"), {"mode": "story"})
	await wait(1.0)
	await snap("09_dialog")
	main.show_screen("gallery")
	await wait(0.3)
	main.temple.shot = "gallery_goddess"
	await wait(1.5)
	await snap("10_goddess")
	main.temple.shot = "gallery_khepru"
	await wait(1.5)
	await snap("11_khepru")
	main.show_screen("editor")
	await wait(0.4)
	await snap("12_editor")
	await stage_shot("arena1", "13_multi", 4.2, {"mode": "multi", "players": 4})
	get_tree().quit()
