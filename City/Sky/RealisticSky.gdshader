shader_type sky;
// Осмони реалистӣ: градиент + хира шудан дар уфуқ (haze) + абрҳои сафед + офтоб.
// DayNightCycle.gd рангҳо ва equivalent-ро ҳар фрейм иваз мекунад.
uniform vec3 sky_top_color : source_color = vec3(0.30, 0.55, 0.88);
uniform vec3 sky_horizon_color : source_color = vec3(0.78, 0.86, 0.93);
uniform vec3 ground_color : source_color = vec3(0.42, 0.44, 0.42);
uniform float energy = 1.0;
uniform float cloud_coverage : hint_range(0.0, 1.0) = 0.5;
uniform float cloud_brightness = 1.0;
uniform vec3 cloud_shade : source_color = vec3(0.70, 0.74, 0.80);
uniform float cloud_speed = 0.004;
uniform sampler2D cloud_noise : filter_linear_mipmap, repeat_enable;

void sky() {
	vec3 d = EYEDIR;
	float h = d.y;
	// градиенти осмон: уфуқи равшан ва туманнок, боло кабуд
	float t = pow(clamp(h, 0.0, 1.0), 0.45);
	vec3 col = mix(sky_horizon_color, sky_top_color, t);
	// зери уфуқ: ранги хокистарии шаҳр/замин
	col = mix(col, ground_color, smoothstep(0.0, -0.08, h));

	col = mix(col, sky_horizon_color, (1.0 - smoothstep(0.0, 0.10, abs(h))) * 0.35); // haze дар уфуқ
	// офтоб: диск + нури гирду атроф
	float sun_amount = 0.0;
	vec3 sun_col = vec3(1.0);
	if (LIGHT0_ENABLED) {
		float sd = dot(d, LIGHT0_DIRECTION);
		sun_col = LIGHT0_COLOR;
		float disk = smoothstep(0.99955, 0.99975, sd);
		float halo = pow(max(sd, 0.0), 180.0) * 0.55 + pow(max(sd, 0.0), 24.0) * 0.22 + pow(max(sd, 0.0), 4.0) * 0.08;
		sun_amount = disk * 18.0 + halo;
		col += sun_col * sun_amount * LIGHT0_ENERGY;
	}

	// абрҳо (барои cubemap-и рӯшноӣ сабуктар — танҳо дар экран)
	if (h > 0.0 && !AT_CUBEMAP_PASS) {
		vec2 uv = d.xz / (h + 0.12) * 0.22;
		uv += vec2(TIME * cloud_speed, TIME * cloud_speed * 0.4);
		float n = texture(cloud_noise, uv).r * 0.55 + texture(cloud_noise, uv * 2.7 + 0.31).r * 0.30 + texture(cloud_noise, uv * 6.1 + 0.73).r * 0.15;
		float c = smoothstep(1.0 - cloud_coverage, 1.0 - cloud_coverage + 0.28, n);
		c *= smoothstep(0.0, 0.14, h); // дар уфуқ абр ба haze омехта мешавад
		float edge = clamp((n - (1.0 - cloud_coverage)) * 2.2, 0.0, 1.0);
		vec3 ccol = mix(vec3(1.0) * cloud_brightness, cloud_shade * cloud_brightness, edge);
		col = mix(col, ccol, c * 0.92);
	}
	COLOR = col * energy;
}
