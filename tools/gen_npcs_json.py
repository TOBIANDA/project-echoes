import json
import os
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, "tools"))
import build_audio


def _to_note(entry):
    if len(entry) >= 3:
        return {"beat": entry[0], "sound": entry[1], "hold_beats": entry[2]}
    return {"beat": entry[0], "sound": entry[1], "hold_beats": 0.0}


def make_rounds(pairs, count):
    out = []
    for i in range(count):
        tier = min(int(i * len(pairs) / max(count, 1)), len(pairs) - 1)
        npc_pat, pl_pat = pairs[tier]
        out.append({
            "round_number": i + 1,
            "beats_per_turn": 4,
            "npc_notes": [_to_note(e) for e in npc_pat],
            "player_notes": [_to_note(e) for e in pl_pat],
        })
    return out


def main():
    if "--json-only" not in sys.argv:
        build_audio.build_percussion_loops()

    # Musical Call-and-Response pairs: (npc_call, player_response)
    # Player notes start at beat >= 1.75 so TMPT BEAT reveals cleanly with ~1s+ visual lead time after NPC Solo Zoom!
    # 3rd element in tuple is hold_beats (FNF-style sustain ribbon using voice-emblem left/mid/right).
    elder_sub1 = [
        (
            [(1.0, "A"), (2.0, "A"), (3.0, "A"), (4.0, "A")],
            [(2.0, "A"), (3.0, "A"), (4.0, "A")],
        ),
        (
            [(1.0, "A"), (2.0, "A"), (3.0, "A"), (3.5, "A")],
            [(2.0, "A"), (2.5, "A"), (3.5, "A"), (4.0, "A")],
        ),
        (
            [(1.0, "A"), (1.5, "A"), (3.0, "A"), (4.0, "A")],
            [(1.75, "A"), (2.5, "A"), (3.25, "A"), (4.0, "A")],
        ),
        (
            [(1.0, "A"), (2.0, "A"), (2.5, "A"), (3.5, "A"), (4.0, "A")],
            [(1.75, "A"), (2.5, "A"), (3.0, "A"), (3.5, "A", 0.75)],
        ),
    ]
    elder_last = [
        (
            [(1.0, "A"), (1.5, "A"), (2.5, "A"), (3.5, "A"), (4.0, "A")],
            [(1.75, "A"), (2.25, "A"), (3.0, "A"), (3.5, "A", 0.75)],
        ),
        (
            [(1.0, "A"), (2.0, "A"), (2.5, "A"), (3.0, "A"), (4.0, "A")],
            [(1.75, "A"), (2.25, "A"), (2.75, "A"), (3.25, "A"), (3.75, "A", 0.65)],
        ),
    ]

    farmer_sub1 = [
        (
            [(1.0, "A"), (2.0, "A"), (3.0, "S"), (4.0, "S")],
            [(2.0, "S"), (3.0, "A"), (3.5, "S", 0.75)],
        ),
        (
            [(1.0, "S"), (2.0, "S"), (3.0, "A"), (4.0, "S")],
            [(2.0, "A"), (2.5, "S"), (3.5, "S"), (4.25, "A")],
        ),
        (
            [(1.0, "A"), (2.0, "S"), (2.5, "A"), (4.0, "S")],
            [(1.75, "S"), (2.5, "A"), (3.25, "S", 0.75), (4.25, "A")],
        ),
        (
            [(1.0, "S"), (1.5, "A"), (3.0, "S"), (3.5, "A")],
            [(1.75, "A"), (2.25, "S"), (3.0, "S"), (3.5, "A", 0.75)],
        ),
        (
            [(1.0, "A"), (1.5, "S"), (2.5, "A"), (3.0, "S"), (4.0, "A")],
            [(1.75, "S"), (2.25, "S"), (2.75, "A"), (3.5, "S"), (4.0, "A")],
        ),
        (
            [(1.0, "S"), (2.0, "A"), (2.5, "S"), (3.5, "S"), (4.0, "A")],
            [(1.75, "A"), (2.25, "S"), (2.75, "S"), (3.25, "A"), (3.75, "S", 0.65)],
        ),
    ]
    farmer_last = [
        (
            [(1.0, "A"), (1.5, "S"), (2.5, "A"), (3.0, "S"), (4.0, "S")],
            [(1.75, "S"), (2.25, "A"), (2.75, "S"), (3.25, "S"), (3.75, "A", 0.65)],
        ),
        (
            [(1.0, "S"), (1.5, "S"), (2.5, "A"), (3.5, "S"), (4.0, "A")],
            [(1.75, "A"), (2.25, "S"), (2.75, "A"), (3.25, "S"), (3.75, "A"), (4.25, "S")],
        ),
        (
            [(1.0, "A"), (2.0, "S"), (2.5, "A"), (3.0, "S"), (3.5, "A"), (4.0, "S")],
            [(1.75, "S"), (2.25, "A"), (2.75, "S"), (3.25, "A"), (3.75, "S", 0.65)],
        ),
    ]

    smith_sub1 = [
        (
            [(1.0, "A"), (2.0, "S"), (3.0, "D"), (4.0, "D")],
            [(2.0, "D"), (2.75, "S"), (3.5, "A", 0.75)],
        ),
        (
            [(1.0, "D"), (2.0, "S"), (3.0, "A"), (4.0, "S")],
            [(1.75, "A"), (2.5, "D"), (3.25, "S"), (3.75, "D", 0.65)],
        ),
        (
            [(1.0, "A"), (1.5, "S"), (2.5, "D"), (4.0, "S")],
            [(1.75, "D"), (2.25, "A"), (3.0, "S"), (3.5, "D", 0.75)],
        ),
        (
            [(1.0, "D"), (1.5, "D"), (2.5, "S"), (3.5, "A"), (4.0, "S")],
            [(1.75, "S"), (2.25, "A"), (2.75, "D"), (3.5, "S"), (4.0, "D")],
        ),
        (
            [(1.0, "A"), (1.5, "D"), (2.5, "S"), (3.0, "A"), (4.0, "D")],
            [(1.75, "D"), (2.25, "S"), (2.75, "D"), (3.25, "A"), (3.75, "D", 0.65)],
        ),
        (
            [(1.0, "S"), (1.5, "D"), (2.0, "A"), (3.0, "D"), (3.5, "S"), (4.0, "A")],
            [(1.75, "A"), (2.25, "S"), (2.75, "D"), (3.25, "D"), (3.75, "A"), (4.25, "S")],
        ),
        (
            [(1.0, "D"), (1.5, "S"), (2.5, "D"), (3.0, "A"), (3.5, "S"), (4.0, "D")],
            [(1.75, "A"), (2.25, "D"), (2.75, "S"), (3.25, "D"), (3.75, "S", 0.65)],
        ),
    ]
    smith_last = [
        (
            [(1.0, "A"), (1.5, "S"), (2.5, "D"), (3.0, "S"), (3.5, "A"), (4.0, "D")],
            [(1.75, "D"), (2.25, "A"), (2.75, "S"), (3.25, "D"), (3.75, "S"), (4.25, "D")],
        ),
        (
            [(1.0, "D"), (1.5, "D"), (2.5, "A"), (3.0, "S"), (3.5, "D"), (4.0, "S")],
            [(1.75, "A"), (2.25, "S"), (2.75, "D"), (3.25, "S"), (3.75, "D", 0.65)],
        ),
        (
            [(1.0, "S"), (1.5, "A"), (2.0, "D"), (3.0, "S"), (3.5, "A"), (4.0, "D")],
            [(1.75, "D"), (2.25, "S"), (2.75, "D"), (3.25, "A"), (3.75, "S"), (4.25, "D")],
        ),
        (
            [(1.0, "D"), (1.5, "S"), (2.5, "A"), (3.0, "D"), (3.5, "S"), (4.0, "A")],
            [(1.75, "A"), (2.25, "D"), (2.75, "S"), (3.25, "D"), (3.75, "F" if False else "D", 0.70)],
        ),
    ]

    leader_sub1 = [
        (
            [(1.0, "A"), (2.0, "S"), (3.0, "D"), (4.0, "F")],
            [(2.0, "F"), (2.75, "D"), (3.5, "S", 0.75)],
        ),
        (
            [(1.0, "F"), (2.0, "D"), (3.0, "S"), (4.0, "A")],
            [(1.75, "A"), (2.5, "D"), (3.25, "F", 0.75), (4.25, "S")],
        ),
        (
            [(1.0, "A"), (1.5, "S"), (2.5, "F"), (4.0, "D")],
            [(1.75, "D"), (2.25, "F"), (3.0, "S"), (3.75, "F", 0.65)],
        ),
        (
            [(1.0, "F"), (1.5, "S"), (2.5, "D"), (3.5, "A"), (4.0, "S")],
            [(1.75, "S"), (2.25, "D"), (2.75, "F"), (3.5, "A"), (4.0, "F")],
        ),
        (
            [(1.0, "D"), (1.5, "F"), (2.5, "A"), (3.0, "S"), (4.0, "F")],
            [(1.75, "A"), (2.25, "D"), (2.75, "S"), (3.5, "F", 0.75)],
        ),
        (
            [(1.0, "A"), (1.5, "F"), (2.5, "D"), (3.0, "S"), (3.5, "F"), (4.0, "D")],
            [(1.75, "F"), (2.25, "S"), (2.75, "D"), (3.25, "A"), (3.75, "F"), (4.25, "D")],
        ),
        (
            [(1.0, "F"), (1.5, "D"), (2.5, "S"), (3.0, "F"), (3.5, "D"), (4.0, "A")],
            [(1.75, "A"), (2.25, "S"), (2.75, "D"), (3.25, "F"), (3.75, "D", 0.65)],
        ),
        (
            [(1.0, "S"), (1.5, "F"), (2.0, "D"), (3.0, "A"), (3.5, "S"), (4.0, "D")],
            [(1.75, "F"), (2.25, "D"), (2.75, "F"), (3.25, "S"), (3.75, "A"), (4.25, "F")],
        ),
    ]
    leader_last = [
        (
            [(1.0, "F"), (1.5, "D"), (2.5, "S"), (3.0, "A"), (3.5, "F"), (4.0, "D")],
            [(1.75, "A"), (2.25, "F"), (2.75, "D"), (3.25, "S"), (3.75, "F", 0.65)],
        ),
        (
            [(1.0, "A"), (1.5, "S"), (2.5, "F"), (3.0, "D"), (3.5, "S"), (4.0, "A")],
            [(1.75, "F"), (2.25, "D"), (2.75, "S"), (3.25, "A"), (3.75, "D"), (4.25, "F")],
        ),
        (
            [(1.0, "D"), (1.5, "A"), (2.5, "F"), (3.0, "S"), (3.5, "D"), (4.0, "F")],
            [(1.75, "S"), (2.25, "F"), (2.75, "A"), (3.25, "D"), (3.75, "F", 0.65)],
        ),
        (
            [(1.0, "F"), (1.5, "S"), (2.0, "A"), (3.0, "D"), (3.5, "F"), (4.0, "S")],
            [(1.75, "D"), (2.25, "F"), (2.75, "D"), (3.25, "S"), (3.75, "A"), (4.25, "F")],
        ),
        (
            [(1.0, "S"), (1.5, "D"), (2.5, "F"), (3.0, "A"), (3.5, "D"), (4.0, "S")],
            [(1.75, "A"), (2.25, "S"), (2.75, "D"), (3.25, "F"), (3.75, "D", 0.65)],
        ),
    ]

    data = {
        "items": {
            "wooden_stick": {"name": "Kain Terpal", "color": "#A67C52", "icon": "res://assets/drive/ASSET/item/kainTerpal.png"},
            "stone": {"name": "Cangkul", "color": "#8E9299", "icon": "res://assets/drive/ASSET/item/cangkul.png"},
            "stone_axe": {"name": "Palu", "color": "#C47D4E", "icon": "res://assets/drive/ASSET/item/palu.png"},
            "sacred_idol": {"name": "Tongkat Suku", "color": "#D9A441", "icon": "res://assets/drive/ASSET/item/chieveStick.png"},
            "the_first_voice": {"name": "The First Voice", "color": "#FFE066", "icon": "res://assets/drive/ASSET/item/cassette.png"},
        },
        "sounds": {
            "A": {"key": "A", "vowel": "AA", "color": "#8A8A45", "freq": 261.63},
            "S": {"key": "S", "vowel": "UU", "color": "#7F8FA2", "freq": 329.63},
            "D": {"key": "D", "vowel": "II", "color": "#A34735", "freq": 392.00},
            "F": {"key": "F", "vowel": "OO", "color": "#D89C0C", "freq": 440.00},
        },
        "npcs": [
            {
                "npc_id": "elder_trader",
                "display_name": "Elder Trader",
                "stage": "Level 1 (45d + Last)",
                "bpm": 85,
                "last_stand_bpm": 95,
                "risky_bpm_bonus": 15,
                "difficulty": 1,
                "reject_line": "Hmph! Belum cukup meyakinkan! Tunjukkan sekali lagi!",
                "required_item": "wooden_stick",
                "reward_item": "stone",
                "unlocks_sound": "S",
                "accent_color": "#8E8C62",
                "rounds": make_rounds(elder_sub1, 7),
                "last_stand_rounds": make_rounds(elder_last, 2),
            },
            {
                "npc_id": "farmer",
                "display_name": "Farmer",
                "stage": "Level 2 (90d + Last)",
                "bpm": 95,
                "last_stand_bpm": 105,
                "risky_bpm_bonus": 15,
                "difficulty": 2,
                "reject_line": "Eh?! Masih kurang mantap! Ayo babak terakhir!",
                "required_item": "stone",
                "reward_item": "stone_axe",
                "unlocks_sound": "D",
                "accent_color": "#6E8B4C",
                "rounds": make_rounds(farmer_sub1, 17),
                "last_stand_rounds": make_rounds(farmer_last, 3),
            },
            {
                "npc_id": "blacksmith",
                "display_name": "Blacksmith",
                "stage": "Level 3 (135d + Last)",
                "bpm": 110,
                "last_stand_bpm": 120,
                "risky_bpm_bonus": 15,
                "difficulty": 3,
                "reject_line": "TIDAK! Belum sekeras paluku! Ini kesempatan terakhirmu!",
                "required_item": "stone_axe",
                "reward_item": "sacred_idol",
                "unlocks_sound": "F",
                "accent_color": "#8C4A3B",
                "rounds": make_rounds(smith_sub1, 30),
                "last_stand_rounds": make_rounds(smith_last, 4),
            },
            {
                "npc_id": "tribal_leader",
                "display_name": "Tribal Leader",
                "stage": "Level 4 (2m + Last)",
                "bpm": 120,
                "last_stand_bpm": 135,
                "risky_bpm_bonus": 15,
                "difficulty": 4,
                "reject_line": "KROAK!! Baru segitu?! Buktikan di babak pamungkas!",
                "required_item": "sacred_idol",
                "reward_item": "the_first_voice",
                "unlocks_sound": "",
                "accent_color": "#C9963B",
                "rounds": make_rounds(leader_sub1, 29),
                "last_stand_rounds": make_rounds(leader_last, 5),
            },
        ],
    }

    out_path = os.path.join(ROOT, "data", "npcs.json")
    with open(out_path, "w", encoding="utf-8") as f:
        json.dump(data, f, indent=2, ensure_ascii=False)

    for n in data["npcs"]:
        s1_sec = (4.0 + len(n["rounds"]) * 8.0) * (60.0 / n["bpm"])
        ls_sec = (4.0 + len(n["last_stand_rounds"]) * 8.0) * (60.0 / n["last_stand_bpm"])
        print(f"{n['npc_id']}: Sub1={len(n['rounds'])}r ({s1_sec:.1f}s @ {n['bpm']}BPM) | LastStand={len(n['last_stand_rounds'])}r ({ls_sec:.1f}s @ {n['last_stand_bpm']}BPM)")


if __name__ == "__main__":
    main()
