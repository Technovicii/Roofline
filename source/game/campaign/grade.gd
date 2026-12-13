extends RefCounted
## V5 • Chapter lighting continuity sheet. These are display settings, never
## inputs to level generation. Azimuth/elevation in degrees; haze in 1/metre.
## 'white' is the filmic reference white, not an RGB multiplier. Raising it
## reserves headroom for daylight on enamel, painted structures and snow.
const GRADES := [
	# I. Copper dawn; cool waterlight comes back under the crane booms.
	{
		"plate":0, "az":34.0, "alt":13.0, "gain":0.39, "day":0.26,
		"key":"ffbd88", "key_e":1.29, "spec":0.12, "fill":"99c4dc", "fill_e":0.29, "fill_alt":18.0,
		"ambient":"a2bdcc", "amb_e":0.36, "fog":"a6b4bc", "fog_e":0.73, "density":0.0035,
		"scatter":0.054, "aerial":0.15, "exposure":0.85, "white":1.10, "sat":0.93, "contrast":1.08
	},
	# II. Keep warm ivory in the planters and green bounce under the glazing.
	{
		"plate":1, "az":-106.0, "alt":35.0, "gain":0.43, "day":1.0,
		"key":"fff0d5", "key_e":0.99, "spec":0.12, "fill":"b1d5e5", "fill_e":0.18, "fill_alt":32.0,
		"ambient":"b3ccbf", "amb_e":0.42, "fog":"bed1c8", "fog_e":0.73, "density":0.0023,
		"scatter":0.037, "aerial":0.10, "exposure":0.79, "white":1.26, "sat":0.94, "contrast":1.07
	},
	# III. High strips in the ceiling, indirect light from the service gallery.
	{
		"plate":2, "az":90.0, "alt":62.0, "gain":0.12, "day":0.0,
		"key":"9fced6", "key_e":0.27, "spec":0.16, "fill":"e1c8ad", "fill_e":0.21, "fill_alt":34.0,
		"ambient":"9bb9c5", "amb_e":0.63, "fog":"567883", "fog_e":0.40, "density":0.0044,
		"scatter":0.0, "aerial":0.0, "exposure":0.92, "white":1.06, "sat":0.88, "contrast":1.045
	},
	# IV. Dust on the far canyon rim, blue skylight on the wall facing away.
	{
		"plate":0, "az":-79.0, "alt":33.0, "gain":0.44, "day":0.58,
		"key":"ffd6aa", "key_e":1.34, "spec":0.17, "fill":"a0bfec", "fill_e":0.27, "fill_alt":34.0,
		"ambient":"a6bad1", "amb_e":0.40, "fog":"cba591", "fog_e":0.73, "density":0.0032,
		"scatter":0.06, "aerial":0.11, "exposure":0.84, "white":1.12, "sat":0.92, "contrast":1.08
	},
	# V. The high sky stays silver, not amber. Roll off the white tower paint.
	{
		"plate":1, "az":33.0, "alt":22.0, "gain":0.36, "day":1.0,
		"key":"ffead1", "key_e":1.23, "spec":0.12, "fill":"b0cef2", "fill_e":0.25, "fill_alt":29.0,
		"ambient":"afc6de", "amb_e":0.41, "fog":"b5cade", "fog_e":0.76, "density":0.00225,
		"scatter":0.035, "aerial":0.13, "exposure":0.82, "white":1.20, "sat":0.91, "contrast":1.07
	},
	# VI. Steel and enamel should read separately even under the skylights.
	{
		"plate":1, "az":-57.0, "alt":48.0, "gain":0.38, "day":1.0,
		"key":"ffe6c7", "key_e":0.91, "spec":0.09, "fill":"aacde8", "fill_e":0.20, "fill_alt":25.0,
		"ambient":"b2c6d5", "amb_e":0.42, "fog":"a9becb", "fog_e":0.61, "density":0.0025,
		"scatter":0.028, "aerial":0.08, "exposure":0.76, "white":1.29, "sat":0.90, "contrast":1.065
	},
	# VII. Light from low furnace apertures against cooler blue-steel shadows.
	{
		"plate":2, "az":74.0, "alt":24.0, "gain":0.15, "day":0.02,
		"key":"ff9a61", "key_e":0.80, "spec":0.13, "fill":"94b5da", "fill_e":0.26, "fill_alt":41.0,
		"ambient":"afb1bf", "amb_e":0.39, "fog":"b77f6b", "fog_e":0.33, "density":0.0054,
		"scatter":0.0, "aerial":0.08, "exposure":0.81, "white":1.19, "sat":0.95, "contrast":1.085
	},
	# VIII. Diffuse squall light and salt spray at sea level, no hard sun.
	{
		"plate":1, "az":124.0, "alt":16.0, "gain":0.22, "day":0.62,
		"key":"cedeeb", "key_e":0.53, "spec":0.10, "fill":"bed0da", "fill_e":0.26, "fill_alt":48.0,
		"ambient":"aec5d5", "amb_e":0.48, "fog":"8ba3ad", "fog_e":0.73, "density":0.0058,
		"scatter":0.0, "aerial":0.14, "exposure":0.84, "white":1.21, "sat":0.84, "contrast":1.065
	},
	# IX. Moonlight on snow, glacial blue shadow and a faint auroral rebound.
	{
		"plate":2, "az":28.0, "alt":19.0, "gain":0.10, "day":0.0,
		"key":"c0d5f2", "key_e":0.65, "spec":0.14, "fill":"92daca", "fill_e":0.23, "fill_alt":23.0,
		"ambient":"a4b8da", "amb_e":0.43, "fog":"526b88", "fog_e":0.55, "density":0.00315,
		"scatter":0.0, "aerial":0.10, "exposure":0.82, "white":1.14, "sat":0.91, "contrast":1.07
	},
	# X. Clear sunrise: low sunlight picks out the metallic edges and salt pan.
	{
		"plate":0, "az":-24.0, "alt":15.0, "gain":0.395, "day":0.18,
		"key":"ffd294", "key_e":1.34, "spec":0.155, "fill":"99c5f6", "fill_e":0.36, "fill_alt":27.0,
		"ambient":"c7bec2", "amb_e":0.46, "fog":"e8b997", "fog_e":0.78, "density":0.00325,
		"scatter":0.045, "aerial":0.14, "exposure":0.84, "white":1.25, "sat":0.97, "contrast":1.075
	},
	# XI. Warm clocks and workshop windows live in slate-blue roof shadows.
	{
		"plate":0, "az":-63.0, "alt":19.0, "gain":0.20, "day":0.39,
		"key":"ffd1a4", "key_e":0.96, "spec":0.13, "fill":"b0c3f2", "fill_e":0.30, "fill_alt":41.0,
		"ambient":"aabacf", "amb_e":0.44, "fog":"98879c", "fog_e":0.64, "density":0.00512,
		"scatter":0.04, "aerial":0.11, "exposure":0.88, "white":1.16, "sat":0.95, "contrast":1.09
	},
	# XII. Soft storm bounce, enough separation in the blacks to read walls.
	{
		"plate":2, "az":51.0, "alt":31.0, "gain":0.19, "day":0.08,
		"key":"adceee", "key_e":0.91, "spec":0.17, "fill":"a5c2d3", "fill_e":0.41, "fill_alt":42.0,
		"ambient":"a5bce1", "amb_e":0.52, "fog":"637ca2", "fog_e":0.65, "density":0.0062,
		"scatter":0.0, "aerial":0.16, "exposure":0.90, "white":1.21, "sat":0.98, "contrast":1.075
	}
]
