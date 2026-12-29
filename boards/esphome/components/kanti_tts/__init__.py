from pathlib import Path
import esphome.codegen as cg
import esphome.config_validation as cv
from esphome.components import esp32
from esphome.const import CONF_ID

DEPENDENCIES = ["esp32", "psram"]
ns = cg.esphome_ns.namespace("kanti_tts")
Kanti = ns.class_("Kanti", cg.Component)
CONFIG_SCHEMA = cv.Schema({cv.GenerateID(): cv.declare_id(Kanti)}).extend(cv.COMPONENT_SCHEMA)


async def to_code(config):
    var = cg.new_Pvariable(config[CONF_ID])
    await cg.register_component(var, config)
    src = Path(__file__).resolve().parents[2] / "src"
    cg.add_build_flag(f'-I"{src}"')
    cg.add_build_flag("-DKANTI_COMPACT")
    esp32.include_builtin_idf_component("esp_driver_i2s")
