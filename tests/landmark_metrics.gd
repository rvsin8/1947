extends SceneTree
const Benchmark := preload("res://scripts/world/landmarks/benchmark.gd")


func _initialize() -> void:
	var sample: Array[int] = []
	if Benchmark.metrics(sample) != Vector2.ZERO:
		quit(1)
		return
	# Nineteen 10 ms intervals and one 110 ms stall take 300 ms.
	# The nearest-rank 95th percentile is still 10 ms.
	sample.resize(20)
	sample.fill(10000)
	sample[0] = 110000
	var result := Benchmark.metrics(sample)
	if not result.is_equal_approx(Vector2(20.0 / 0.3, 10.0)) or sample[0] != 110000:
		push_error("Incorrect mean rate, percentile or input mutation")
		quit(1)
		return
	sample[1] = 85000
	if Benchmark.metrics(sample).y != 85.0:
		push_error("Second stall missing from the percentile")
		quit(1)
		return
	print("Frame interval metrics passed.")
	quit()
