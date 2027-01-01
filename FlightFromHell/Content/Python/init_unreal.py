"""Runs when the editor opens. Makes the one material the game wants, once. Without it the game still runs, using the
engine's plain material, but nothing glows or shines."""
import unreal

FOLDER, NAME = "/Game/Flight/Materials", "M_FF"


def make(assets):
    if assets.does_asset_exist(f"{FOLDER}/{NAME}"):
        return
    lib = unreal.MaterialEditingLibrary
    mat = unreal.AssetToolsHelpers.get_asset_tools().create_asset(NAME, FOLDER, unreal.Material, unreal.MaterialFactoryNew())

    def scalar(name, value, y):
        node = lib.create_material_expression(mat, unreal.MaterialExpressionScalarParameter, -600, y)
        node.set_editor_property("parameter_name", name)
        node.set_editor_property("default_value", value)
        return node

    colour = lib.create_material_expression(mat, unreal.MaterialExpressionVectorParameter, -600, 0)
    colour.set_editor_property("parameter_name", "Color")
    colour.set_editor_property("default_value", unreal.LinearColor(.8, .8, .8, 1))
    lib.connect_material_property(colour, "", unreal.MaterialProperty.MP_BASE_COLOR)
    lib.connect_material_property(scalar("Roughness", .6, 220), "", unreal.MaterialProperty.MP_ROUGHNESS)
    lib.connect_material_property(scalar("Metallic", 0, 320), "", unreal.MaterialProperty.MP_METALLIC)

    # Glow, plus a soft rim so silhouettes stay readable against a busy room.
    glow = scalar("Glow", 0, 420)
    rim = lib.create_material_expression(mat, unreal.MaterialExpressionFresnel, -600, 540)
    rim.set_editor_property("exponent", 5.0)
    soft = lib.create_material_expression(mat, unreal.MaterialExpressionMultiply, -420, 540)
    soft.set_editor_property("const_b", .12)
    lib.connect_material_expressions(rim, "", soft, "A")
    total = lib.create_material_expression(mat, unreal.MaterialExpressionAdd, -300, 460)
    lib.connect_material_expressions(glow, "", total, "A")
    lib.connect_material_expressions(soft, "", total, "B")
    lit = lib.create_material_expression(mat, unreal.MaterialExpressionMultiply, -160, 420)
    lib.connect_material_expressions(colour, "", lit, "A")
    lib.connect_material_expressions(total, "", lit, "B")
    lib.connect_material_property(lit, "", unreal.MaterialProperty.MP_EMISSIVE_COLOR)

    lib.recompile_material(mat)
    assets.save_asset(f"{FOLDER}/{NAME}")
    unreal.log("The Flight From Hell: made M_FF")


def when_ready(_seconds):
    """This file runs while the editor is still starting, so wait until it can make assets."""
    assets = unreal.get_editor_subsystem(unreal.EditorAssetSubsystem)
    if not assets:
        return
    unreal.unregister_slate_post_tick_callback(waiting)
    try:
        make(assets)
    except Exception as problem:  # never stop the editor from opening
        unreal.log_warning(f"The Flight From Hell: couldn't make {NAME}, using the engine's plain material instead. {problem}")


waiting = unreal.register_slate_post_tick_callback(when_ready)
