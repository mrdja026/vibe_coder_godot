shader_type canvas_item;
// Stage 7.2: Fatigue distortion on the typing prompt. Vertex sine wave whose
// amplitude scales with the fatigue uniform (0..1), displacement capped at 4px,
// plus a subtle alpha shimmer that reads as "blurred vision" (up to ~20%).

uniform float fatigue : hint_range(0.0, 1.0) = 0.0;

void vertex() {
	float amp = min(fatigue * 4.0, 4.0);
	VERTEX.y += sin(VERTEX.x * 0.08 + TIME * 3.0) * amp;
	VERTEX.x += cos(VERTEX.y * 0.05 + TIME * 2.2) * amp * 0.4;
}

void fragment() {
	float shimmer = 1.0 - fatigue * 0.2 * (0.5 + 0.5 * sin(TIME * 9.0 + UV.y * 40.0));
	COLOR.a *= shimmer;
}
