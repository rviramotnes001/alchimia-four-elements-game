#!/usr/bin/env python3
"""Prepara los efectos de audio/all -> audio/sfx (ogg, recortados, normalizados) con los nombres del juego.
Uso: python3 tools/prep_sfx.py     (no borra nada de audio/all; sobrescribe audio/sfx/<nombre>.ogg)
Cada entrada: nombre -> lista de (archivo origen relativo a audio/all, ganancia en dB sobre -3 dBFS de pico).
Si hay varias, se guardan como nombre_1, nombre_2... (AudioManager elige una al azar)."""
import subprocess, sys, os
import numpy as np

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "audio")
SRC = os.path.join(ROOT, "all")
OUT = os.path.join(ROOT, "sfx")
SR = 44100
P = "Player_Movement_Samples/"
X = "96 Extra SFX/"
K = "400 Sounds Pack/"
R = "kenney_rpg-audio/Audio/"
U = "kenney_ui-audio/Audio/"

MAP = {
    # --- jugador
    "step_grass": [(P + "03_Step_grass_03.wav", -6), (X + "grass_shuffle.wav", -10), (X + "leaf_scrunch_1.wav", -12)],
    "step_stone": [(P + "08_Step_rock_02.wav", -6)],
    "step_wood": [(P + "12_Step_wood_03.wav", -6)],
    "step_water": [(P + "14_Step_water_02.wav", -6)],
    "jump": [(P + "30_Jump_03.wav", -4)],
    "land": [(P + "45_Landing_01.wav", -4), (X + "land_in_grass.wav", -8)],
    "climb": [(P + "42_Cling_climb_03.wav", -6)],
    "teleport": [(P + "88_Teleport_02.wav", -6)],
    "swim": [(P + "26_Swim_Submerged_02.wav", -8)],
    "splash_in": [(P + "52_Dive_02.wav", -3), (K + "Environment/water_splashing.wav", -6)],
    "splash_out": [(X + "splash_quick.wav", -4)],
    "sword_swing": [(P + "56_Attack_03.wav", -2), (K + "Weapons/sword_light.wav", -6)],
    "sword_hit": [(K + "Weapons/sword_clash.wav", -4), (K + "Weapons/sword_clash_2.wav", -4)],
    "player_hurt": [(P + "61_Hit_03.wav", -2)],
    "bow_draw": [(X + "wood_creak_1.wav", -8)],
    "arrow_shoot": [(K + "Other/elastic_twang.wav", -6)],
    "arrow_hit": [(K + "Weapons/harsh_thud.wav", -6)],
    "arrow_stick": [(K + "Materials/cork_stabbed.wav", -4)],
    "weapon_swap": [(K + "Weapons/weapon_equip_short.wav", -6)],
    "potion_drink": [(X + "human_gulp.wav", -6)],
    "heal": [(K + "Items/heart_collect.wav", -4)],
    "breath_gasp": [(X + "human_breathe_out.wav", -6)],
    # --- recompensas y mundo
    "coin_pickup": [(K + "Items/coin_collect.wav", -6)],
    "essence_pickup": [(K + "Items/gem_collect.wav", -6)],
    "chest_open": [(X + "chest_open.wav", -4)],
    "chest_reward": [(K + "Musical Effects/brass_chime_positive.wav", -8)],
    "checkpoint": [(K + "Musical Effects/grand_piano_chime_positive.wav", -8)],
    "chapter_done": [(K + "Musical Effects/brass_level_complete.wav", -6)],
    "secret_found": [(K + "Musical Effects/music_box_mystery.wav", -8)],
    "door_open": [(R + "doorOpen_1.ogg", -6)],
    "door_close": [(R + "doorClose_1.ogg", -6)],
    "gate_open": [(K + "Materials/stone_push_long.wav", -6)],
    "lever_pull": [(R + "metalLatch.ogg", -6)],
    "key_use": [(K + "Environment/lock_unlock.wav", -6)],
    "lock_open": [(K + "Environment/lock_unlock.wav", -6)],
    "plate_down": [(K + "Materials/metal_blunt_tap.wav", -6)],
    "rock_place": [(K + "Materials/stone_push_short.wav", -6)],
    "rock_full": [(K + "Musical Effects/harpsichord_level_complete.wav", -8)],
    "rune_hit": [(K + "Materials/glass_ping_small.wav", -8)],
    "rune_correct": [(K + "Musical Effects/vibraphone_chime_positive.wav", -8)],
    "rune_wrong": [(K + "Musical Effects/vibraphone_negative_quick.wav", -8)],
    "platform_crumble": [(X + "bricks_crunchy.wav", -6), (X + "stone_rumble.wav", -8)],
    "elevator": [(K + "Machines/hydraulic_up.wav", -8)],
    "irrigation": [(X + "water_filling_up.wav", -8)],
    "vine_grow": [(X + "leaves_rustle.wav", -8)],
    "item_pickup": [(K + "Weapons/weapon_pick_up.wav", -6)],
    "spikes": [(R + "knifeSlice.ogg", -6)],
    "hint_pop": [(K + "UI/pop_1.wav", -8)],
    "save": [(K + "Items/page_turn.wav", -8)],
    # --- agua
    "underwater_bubbles": [(K + "Environment/gurgling.wav", -10)],
    "river_loop": [(K + "Environment/water_babbling_loop.wav", -10)],
    "amb_wind": [(K + "Environment/ambient_wind.wav", -12)],
    # --- enemigos y jefe
    "enemy_hurt": [(K + "Combat and Gore/impact_wet.wav" if False else X + "impact_wet.wav", -4), (K + "Combat and Gore/splat_quick.wav", -6)],
    "enemy_die": [(K + "Combat and Gore/splat_double_quick.wav", -4)],
    "slime_squish": [(K + "Combat and Gore/squelching_1.wav", -6), (K + "Combat and Gore/squelching_2.wav", -6)],
    "drop_splat": [(K + "Environment/water_drop_medium.wav", -6)],
    "golem_step": [(X + "impact_heavy_dull.wav", -4)],
    "golem_hurt": [(X + "impact_heavy_dull_2.wav", -4)],
    "golem_slash": [(K + "Other/whoosh_1.wav", -4)],
    "golem_shockwave": [(K + "Retro/explosion_medium.wav", -6)],
    "golem_rock_fall": [(X + "bricks_drop.wav", -4)],
    "golem_rock_break": [(X + "stone_on_stone.wav", -4)],
    "golem_die": [(K + "Retro/explosion_large.wav", -4)],
    "boss_door_close": [(K + "Machines/industrial_door_close.wav", -6)],
    # --- interfaz
    "ui_move": [(U + "rollover1.ogg", -10)],
    "ui_select": [(U + "click2.ogg", -8)],
    "ui_back": [(K + "UI/cancel.wav", -8)],
    "ui_pause": [(K + "UI/toggle_on.wav", -8)],
    "ui_unpause": [(K + "UI/toggle_off.wav", -8)],
    "ui_inventory": [(K + "Items/book_open.wav", -8)],
    "ui_equip": [(K + "Items/item_equip.wav", -8)],
    "ui_error": [(K + "UI/synth_error.wav", -10)],
    "toast": [(K + "UI/pop_2.wav", -10)],
}

# Sonidos largos o en bucle: no se recortan la cola.
KEEP_TAIL = {"swim", "splash_in", "river_loop", "amb_wind", "underwater_bubbles", "teleport", "irrigation"}
MAX_SECONDS = {"river_loop": 30.0, "amb_wind": 30.0, "teleport": 2.5, "swim": 1.6, "splash_in": 1.4, "irrigation": 3.0}


def load(path):
    cmd = ["ffmpeg", "-v", "error", "-i", path, "-f", "f32le", "-ac", "1", "-ar", str(SR), "-"]
    raw = subprocess.run(cmd, capture_output=True, check=True).stdout
    return np.frombuffer(raw, dtype=np.float32).copy()


def trim(a, keep_tail):
    if a.size == 0:
        return a
    peak = float(np.abs(a).max())
    if peak < 1e-6:
        return a
    thr = peak * 0.02  # -34 dB
    idx = np.where(np.abs(a) > thr)[0]
    start = max(int(idx[0]) - int(0.004 * SR), 0)
    end = int(idx[-1]) + int(0.04 * SR) if not keep_tail else a.size
    return a[start:min(end, a.size)]


def process(name, path, gain_db):
    a = load(path)
    a = trim(a, name in KEEP_TAIL)
    mx = MAX_SECONDS.get(name)
    if mx:
        a = a[: int(mx * SR)]
    peak = float(np.abs(a).max()) or 1.0
    a = a * (10 ** (-3.0 / 20) / peak) * (10 ** (gain_db / 20) if name.startswith("x_") else 1.0)
    # el gain_db es relativo: -3 dBFS de pico base, ajustado por entrada
    a = a * 10 ** (gain_db / 20)
    a = np.clip(a, -1.0, 1.0)
    f = min(int(0.006 * SR), a.size // 2)
    if f > 0 and name not in ("river_loop", "amb_wind"):
        a[:f] *= np.linspace(0, 1, f)
        a[-f:] *= np.linspace(1, 0, f)
    return a


def write_ogg(a, out):
    cmd = ["ffmpeg", "-y", "-v", "error", "-f", "f32le", "-ar", str(SR), "-ac", "1", "-i", "-", "-c:a", "libvorbis", "-q:a", "5", out]
    subprocess.run(cmd, input=a.astype(np.float32).tobytes(), check=True)


def main():
    os.makedirs(OUT, exist_ok=True)
    missing = []
    done = 0
    for name, entries in MAP.items():
        good = [(os.path.join(SRC, rel), g) for rel, g in entries if os.path.exists(os.path.join(SRC, rel))]
        for rel, _g in entries:
            if not os.path.exists(os.path.join(SRC, rel)):
                missing.append(rel)
        for i, (path, g) in enumerate(good, 1):
            out_name = name if len(good) == 1 else "%s_%d" % (name, i)
            write_ogg(process(name, path, g), os.path.join(OUT, out_name + ".ogg"))
            done += 1
    print("listo: %d archivos en audio/sfx" % done)
    if missing:
        print("no encontrados:")
        for m in missing:
            print("  ", m)


if __name__ == "__main__":
    main()
