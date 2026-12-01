shader_type sky;

uniform vec3 top_color : source_color = vec3(0.13, 0.43, 0.78);
uniform vec3 horizon_color : source_color = vec3(0.76, 0.89, 0.98);
uniform vec3 cloud_color : source_color = vec3(0.98, 0.98, 1.0);
uniform vec3 sun_direction = vec3(0.0, 0.8, 0.6);
uniform float cloud_strength : hint_range(0.0, 1.5) = 0.8;
uniform float stars_strength : hint_range(0.0, 1.0) = 0.0;
uniform float sun_strength : hint_range(0.0, 1.0) = 1.0;

float hash21(vec2 p) {
    return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453123);
}

float noise21(vec2 p) {
    vec2 i = floor(p);
    vec2 f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    float a = hash21(i);
    float b = hash21(i + vec2(1.0, 0.0));
    float c = hash21(i + vec2(0.0, 1.0));
    float d = hash21(i + vec2(1.0, 1.0));
    return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

float cloud_noise(vec2 p) {
    float value = noise21(p) * 0.58;
    value += noise21(p * 2.05 + vec2(4.7, 2.3)) * 0.29;
    value += noise21(p * 4.1 + vec2(1.2, 8.4)) * 0.13;
    return value;
}

void sky() {
    vec3 direction = normalize(EYEDIR);
    float height = clamp(direction.y * 0.5 + 0.5, 0.0, 1.0);
    float sky_blend = smoothstep(0.02, 0.88, height);
    vec3 sky_tone = mix(horizon_color, top_color, sky_blend);

    vec2 cloud_uv = direction.xz / max(direction.y + 0.48, 0.16);
    cloud_uv *= 1.42;
    cloud_uv += vec2(TIME * 0.006, TIME * 0.0018);
    float cloud_field = cloud_noise(cloud_uv);
    float cloud_mask = smoothstep(0.57, 0.73, cloud_field);
    cloud_mask *= smoothstep(0.025, 0.20, direction.y);
    cloud_mask *= cloud_strength;
    sky_tone = mix(sky_tone, cloud_color, clamp(cloud_mask * 0.82, 0.0, 0.92));

    vec3 sun_dir = normalize(sun_direction);
    float sun_alignment = max(dot(direction, sun_dir), 0.0);
    float sun_disc = smoothstep(0.99945, 0.99982, sun_alignment);
    float sun_glow = pow(sun_alignment, 34.0) * 0.22;
    sky_tone += vec3(1.0, 0.76, 0.48) * (sun_disc * 0.9 + sun_glow) * sun_strength;

    vec2 star_angles = vec2(atan(direction.z, direction.x), asin(clamp(direction.y, -1.0, 1.0)));
    vec2 star_cell = floor(star_angles * vec2(180.0, 120.0));
    float star_random = hash21(star_cell);
    float night_mask = smoothstep(-0.08, 0.22, direction.y) * stars_strength;
    float star = step(0.9978, star_random) * night_mask;
    float twinkle = 0.65 + 0.35 * sin(TIME * 2.2 + star_random * 90.0);
    sky_tone += vec3(0.70, 0.82, 1.0) * star * twinkle * 0.8;

    COLOR = sky_tone;
}