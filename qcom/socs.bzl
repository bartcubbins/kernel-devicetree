# Qualcomm SoCs: the base device trees and their overlays.

SOCS = {
    "parrot": struct(
        dtb = "qcom/parrot.dts",
        overlays = [
            "qcom/audio/parrot-audio.dts",
            "qcom/bt/parrot-wcn3990-bt.dts",
            "qcom/camera/parrot-camera.dts",
            "qcom/data/parrot-ipa.dts",
            "qcom/display/parrot-sde.dts",
            "qcom/dsp/parrot-dsp.dts",
            "qcom/graphics/parrot-gpu.dts",
            "qcom/video/parrot-vidc.dts",
        ],
    ),

    "parrot-gen1": struct(
        dtb = "qcom/parrot-gen1.dts",
        overlays = [
            "qcom/audio/parrot-audio.dts",
            "qcom/bt/parrot-wcn3990-bt.dts",
            "qcom/camera/parrot-camera.dts",
            "qcom/data/parrot-ipa.dts",
            "qcom/display/parrot-sde.dts",
            "qcom/dsp/parrot-dsp.dts",
            "qcom/graphics/parrot-gpu.dts",
            "qcom/video/parrot-vidc.dts",
        ],
    ),

    "pineapple": struct(
        dtb = "qcom/pineapple-v2.dts",
        overlays = [
            "qcom/audio/pineapple-audio.dts",
            "qcom/bt/pineapple-kiwi-bt.dts",
            "qcom/camera/pineapple-camera-v2.dts",
            "qcom/data/pineapple-ipa.dts",
            "qcom/display/pineapple-sde.dts",
            "qcom/dsp/pineapple-dsp.dts",
            "qcom/eva/pineapple-eva-v2.dts",
            "qcom/graphics/pineapple-v2-gpu.dts",
            "qcom/mm/pineapple-mm-qrd-overlay.dts",
            "qcom/mmrm/pineapple-mmrm.dts",
            "qcom/mmrm/pineapple-mmrm-test-v2.dts",
            "qcom/synx/pineapple-synx.dts",
            "qcom/video/pineapple-vidc-v2.dts",
            "qcom/wlan/pineapple-kiwi-cnss.dts",
        ],
    ),

    "kalama": struct(
        dtb = "qcom/kalama-v2.dts",
        overlays = [
            "qcom/audio/kalama-audio.dts",
            "qcom/bt/kalama-bt.dts",
            "qcom/camera/kalama-camera.dts",
            "qcom/data/kalama-ipa.dts",
            "qcom/display/kalama-sde.dts",
            "qcom/dsp/kalama-dsp.dts",
            "qcom/eSE/kalama-v2-ese-qrd.dts",
            "qcom/eva/kalama-eva.dts",
            "qcom/graphics/kalama-v2-gpu.dts",
            "qcom/mm/kalama-mm-qrd-overlay.dts",
            "qcom/mmrm/kalama-v2-mmrm.dts",
            "qcom/mmrm/kalama-v2-mmrm-test.dts",
            "qcom/video/kalama-v2-vidc.dts",
            "qcom/wlan/kalama-cnss.dts",
        ],
    ),

    "waipio": struct(
        dtb = "qcom/waipio-v2.dts",
        overlays = [
            "qcom/audio/waipio-audio.dts",
            "qcom/bt/waipio-qca6490-bt.dts",
            "qcom/camera/waipio-camera.dts",
            "qcom/data/waipio-ipa.dts",
            "qcom/display/waipio-sde.dts",
            "qcom/dsp/waipio-dsp.dts",
            "qcom/eva/waipio-eva.dts",
            "qcom/graphics/waipio-v2-gpu.dts",
            "qcom/mmrm/waipio-v2-mmrm.dts",
            "qcom/mmrm/waipio-v2-mmrm-test.dts",
            "qcom/synx/waipio-synx.dts",
            "qcom/video/waipio-vidc.dts",
            "qcom/wlan/waipio-qca6490.dts",
        ],
    ),
}
