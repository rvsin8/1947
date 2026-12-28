shader_type spatial;
render_mode cull_disabled;
#include "birds.gdshaderinc"
#include "seen.gdshaderinc"
uniform float die = 0.;

void fragment() {
	// The carved surface is seen from below the wood, through
	// the small gap between the block and its shadow.
	float plate = relief(UV,die);
	if (plate<.45) { discard; }
	ALBEDO = as_seen(mix(east_dye,west_dye,die)*.61);
	ROUGHNESS = .63;
}
