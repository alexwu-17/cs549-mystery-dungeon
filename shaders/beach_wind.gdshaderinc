// Wind gust timing for beach floors, shared by wind_gusts (the curly wind
// strokes) and palm_leaves (sway): two channels, each a gust of GUST_LIFE
// seconds now and then, with long quiet gaps. `frequency` 1 = one gust per
// channel about every 16-22 s; 0 = none.
const float GUST_LIFE = 3.4;

// x: gust number (for randomness), y: progress through the gust 0-1 (> 1 when
// quiet).
vec2 wind_gust(float time, float frequency, float channel) {
	if (frequency <= 0.0) return vec2(0.0, 2.0);
	float period = 16.0 / frequency * (1.0 + 0.37 * channel);
	float t = time + channel * 5.3;
	float slot = floor(t / period);
	return vec2(slot, (t - slot * period) / GUST_LIFE);
}

// 0-1 strength of a gust's fade in and out.
float wind_envelope(float u) {
	return u > 1.0 ? 0.0 : smoothstep(0.0, 0.2, u) * (1.0 - smoothstep(0.65, 1.0, u));
}

// How windy it is right now (any channel), 0-1.
float wind_now(float time, float frequency) {
	return max(wind_envelope(wind_gust(time, frequency, 0.0).y), wind_envelope(wind_gust(time, frequency, 1.0).y));
}
