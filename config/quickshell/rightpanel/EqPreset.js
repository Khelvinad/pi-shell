.pragma library
// EQ presets for the 8-band PipeWire filter (see pipewire.conf.d/90-qs-eq.conf)

// Slider values per preset (0..1, 0.5 = 0 dB); shared by MediaPanel and MediaServices
var presets = {
        "Flat":        [0.50,0.50,0.50,0.50,0.50,0.50,0.50,0.50],
        "Bass+":       [0.88,0.78,0.60,0.48,0.42,0.38,0.36,0.34],
        "Pop":         [0.55,0.62,0.68,0.72,0.64,0.58,0.55,0.52],
        "Rock":        [0.72,0.64,0.44,0.40,0.50,0.62,0.68,0.64],
        "Vocal":       [0.40,0.42,0.56,0.76,0.78,0.66,0.50,0.42],
        "Treble+":     [0.34,0.38,0.42,0.48,0.58,0.70,0.82,0.88],
        "Electronic":  [0.82,0.70,0.42,0.38,0.46,0.60,0.75,0.84]
};

var freqs = [60, 150, 400, 1000, 2400, 6000, 12000, 16000];
