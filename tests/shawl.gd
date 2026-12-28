extends RefCounted

const Exchange := preload("res://scripts/story/shawl_exchange.gd")
const Person := Exchange.Person
const Bridge := preload("res://scripts/story/which_bridge.gd")


## Sample the exchange at every physics tick. Check both sisters in a
## rotated world frame so that local and global positions cannot coincide.
static func hands(t: SceneTree) -> void:
	var street := Node3D.new()
	street.position = Vector3(432.1,-3.7,26.)
	street.rotation.y = .817
	t.root.add_child(street)
	var giver := Person.new("Devki","aunt")
	var taker := Person.new("Bimla","mother")
	street.add_child(giver)
	street.add_child(taker)
	giver.stand(Vector3.ZERO,0.)
	taker.stand(Vector3(0.,0.,Bridge.GAP),180.)
	var turn := Exchange.new(giver,taker)
	var long_step := Vector4.ZERO
	var worst := Vector4.ZERO
	var support := .0
	var missed := .0
	var last: Array[Vector3] = []
	var weight_error := .0
	var gap_time := 0.
	for tick in range(2*60,15*60):
		var at := tick/60.
		turn.pose(at)
		var from := giver.to_global(giver._arms.left.hand*giver._size)
		var to := taker.to_global(taker._arms.left.hand*taker._size)
		var parcel := turn.parcel.global_position
		var fold := turn.fabric.global_position
		var next: Array[Vector3] = [from,to,parcel,fold]
		if not last.is_empty():
			for i in 4:
				var step := next[i].distance_to(last[i])
				if step>long_step[i]:
					long_step[i] = step
					worst[i] = at
		last = next
		# Before lifting the wool Bimla has to tuck the knot into
		# her other palm. Devki takes it as the free end opens.
		var held := from if at>=Exchange.CARRY else to
		if at>4.39 and at<Exchange.CARRY:
			held = taker.to_global(taker._arms.right.hand*taker._size)
		var gap := held.distance_to(parcel)
		if gap>support:
			support = gap
			gap_time = at
		if at>7.8 and at<10.48:
			missed = maxf(missed,fold.distance_to(to))
		if at>Exchange.Shawl.AT[1]:
			var total := .0
			for i in Exchange.Shawl.POSES.size():
				total += turn.fabric.get_blend_shape_value(i)
			weight_error = maxf(weight_error,absf(1.-total))
		if tick%5==0:
			t.check((taker if at>=Exchange.OFFER else giver).held("cover")==turn.fold,"the same cloth at %.3f"%at)
			t.check((giver if at>=Exchange.CARRY else taker).held("bundle")==turn.parcel,"the same parcel at %.3f"%at)
	print("   hand and burden travel per tick ",long_step," at ",worst," parcel gap ",support," at ",gap_time," fold gap ",missed)
	t.check(maxf(long_step.x,long_step.y)<.045,"no sudden jerk of a wrist")
	t.check(maxf(long_step.z,long_step.w)<.03,"objects do not jump as they change hands")
	t.check(support<.083,"there is a hand underneath the bundle")
	t.check(missed<.068,"the fingers hold the centre fold")
	t.check(weight_error<.0001,"no missing or double-weighted cloth")
	t.check(taker.held("bundle")==null and giver.held("cover")==null,"neither woman still animates what she let go")
	t.check(taker.to_local(turn.fabric.global_position).distance_to(Exchange.Shawl.SHOULDER)<.001,"the wool comes to rest on her shoulder")
	t.check(taker._arms.right.upper.is_equal_approx(Quaternion.IDENTITY),"the empty arm is at rest")
	street.queue_free()
	await t.process_frame
