shader_type canvas_item;
void fragment(){
	vec4 ink=COLOR;
	// The blue railcannon casing belongs to the weapon, not the armor.
	bool rail = all(equal(round(1.0 / TEXTURE_PIXEL_SIZE), vec2(56.0, 19.0)));
	if (!rail && ink.b>ink.r*1.21 && ink.b>ink.g*1.12 && ink.b>0.21){
		float v=ink.b;
		float shine=smoothstep(0.23,0.74,ink.g);
		COLOR.rgb=vec3(v,0.045+shine*0.62,0.09+shine*0.45);
	}
}
