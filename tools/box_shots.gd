extends SceneTree
## In-game screenshots at 1280x960 for the back cover, with hunters active.
##   godot --path . -s tools/box_shots.gd -- OUTDIR

func _initialize() -> void:
	_run()

func _run() -> void:
	var out: String = OS.get_cmdline_user_args()[0]
	await process_frame
	var cfg := root.get_node("Config")
	cfg.values.sharp = true
	cfg.apply_video()
	var main: Node = load("res://scenes/interface/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	for spec in [["w1s1", "a", 7.5], ["w1s3", "b", 9.0], ["w1boss", "c", 6.5], ["w1s4", "d", 8.0]]:
		main.play(main.load_stage(spec[0]), {"mode": "classic"})
		await process_frame
		var s: Node = main.session
		var bot := Bot.new(s.sim, spec[0] != "w1boss")
		bot.attach()
		var t := 0.0
		while t < spec[2]:
			s.sim.players[0].invuln = 0.0 if t > spec[2] - 0.3 else 1.0
			await create_timer(0.1).timeout
			t += 0.1
		s.sim.players[0].invuln = 0.0
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/shot_%s.png" % [out, spec[1]])
		print("shot ", spec[0])
	quit()
