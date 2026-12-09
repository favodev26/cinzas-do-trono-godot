// Sample in world metres so rotated instances feel the same passing gust.
const vec2 WIND_HEADING = vec2(.895, .446);
vec2 valley_wind(vec2 metres, float seconds) {
	float along = dot(metres, WIND_HEADING);
	float across = dot(metres, vec2(-WIND_HEADING.y, WIND_HEADING.x));
	float wave = along*.245 - seconds*1.36 + .65*sin(across*.095-seconds*.27);
	float surge = .20 + .77*sin(wave) + .29*sin(along*.095-seconds*.77);
	return WIND_HEADING*surge + vec2(-WIND_HEADING.y,WIND_HEADING.x)*.15*sin(wave*.73+across*.20);
}
