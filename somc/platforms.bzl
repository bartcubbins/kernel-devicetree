# Sony device trees: device trees and their overlays.

PLATFORMS = {
    "asahi": struct(
        soc = "pineapple",
        devices = {
            "pdx245": [
                "somc/pineapple-asahi-pdx245_generic-overlay.dts",
                "somc/audio/somc-asahi-audio-pdx245.dts",
                "somc/display/somc-asahi-display-pdx245.dts",
            ],
        },
    ),

    "columbia": struct(
        soc = "parrot-gen1",
        devices = {
            "pdx246": [
                "somc/parrot-columbia-pdx246_generic-overlay.dts",
                "somc/audio/somc-columbia-audio-pdx246.dts",
                "somc/camera/somc-columbia-camera-pdx246.dts",
                "somc/display/somc-columbia-display-pdx246.dts",
            ],
        },
    ),

    "elbe": struct(
        soc = "parrot",
        devices = {
            "pdx257": [
                "somc/parrot-elbe-pdx257_generic-overlay.dts",
                "somc/audio/somc-elbe-audio-pdx257.dts",
                "somc/camera/somc-elbe-camera-pdx257.dts",
                "somc/display/somc-elbe-display-pdx257.dts",
            ],
        },
    ),

    "nagara": struct(
        soc = "waipio",
        devices = {
            "pdx223": [
                "somc/waipio-nagara-pdx223_generic-overlay.dts",
                "somc/audio/somc-nagara-audio-pdx223.dts",
                "somc/camera/somc-nagara-camera-pdx223.dts",
                "somc/display/somc-nagara-display-pdx223.dts",
            ],
            "pdx224": [
                "somc/waipio-nagara-pdx224_generic-overlay.dts",
                "somc/audio/somc-nagara-audio-pdx224.dts",
                "somc/camera/somc-nagara-camera-pdx224.dts",
                "somc/display/somc-nagara-display-pdx224.dts",
            ],
        },
    ),

    "yodo": struct(
        soc = "kalama",
        devices = {
            "pdx234": [
                "somc/kalama-yodo-pdx234_generic-overlay.dts",
                "somc/audio/somc-yodo-audio-pdx234.dts",
                "somc/display/somc-yodo-display-pdx234.dts",
            ],
            "pdx237": [
                "somc/kalama-yodo-pdx237_generic-overlay.dts",
                "somc/audio/somc-yodo-audio-pdx237.dts",
                "somc/display/somc-yodo-display-pdx237.dts",
            ],
        },
    ),
}
