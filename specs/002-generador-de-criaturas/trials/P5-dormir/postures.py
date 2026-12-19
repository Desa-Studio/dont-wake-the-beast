"""The postures of trial P5: angles per joint of the rig (rig.py), in degrees, and shifts in studs.

Every posture lies with its legs to the creature's right (+x), so the same views show them.
"""

POSTURES = {
    # The rig with nothing turned: it must come out as the standing creature of the fiche.
    "stand": {"title": "De pie", "copies": "Comprobación del esqueleto", "pose": {}},
    "vientre": {
        "title": "1 · Sobre el vientre",
        "copies": "Copia el descanso de jabalíes y cerdos: pecho y vientre en el suelo, las manos recogidas bajo el"
        " pecho, las dos patas traseras hacia un lado y toda la mandíbula apoyada.",
        "pose": {
            "Chest": {"ty": -1.08, "rz": 4.0},
            "Belly": {"ry": 6.0, "rz": 10.0},
            "Paunch": {"sy": 0.94, "ty": -0.12},
            "Hips": {"ry": 6.0, "rz": 22.0, "rx": 6.0},
            "Neck": {"rx": -35.0, "ry": -8.0},
            "Head": {"rx": 50.0},
            "ArmL": {"rx": -30.0},
            "ForearmL": {"rx": 100.0},
            "HoofFL": {"rx": -110.0},
            "ArmR": {"rx": -26.0},
            "ForearmR": {"rx": 96.0},
            "HoofFR": {"rx": -110.0},
            "ThighR": {"rx": 20.0, "rz": -18.0},
            "ShankR": {"rx": -31.0},
            "HoofBR": {"rx": 82.0},
            "ThighL": {"rx": 70.0, "rz": 50.0},
            "ShankL": {"rx": -20.0},
        },
    },
    "lado": {
        "title": "2 · De lado",
        "copies": "Copia el sueño profundo de cerdos y jabalíes: tumbado sobre un costado, las patas de abajo en el"
        " suelo, las de arriba dobladas y caídas sobre ellas, la cabeza sobre la mejilla.",
        "pose": {
            "Chest": {"ty": -1.18, "rz": 90.0},
            "Belly": {"rx": 4.0},
            "Paunch": {"tx": -0.12},
            "Hips": {"rx": 6.0},
            "Tail": {"rz": -50.0},
            "Neck": {"ry": 22.0},
            "Head": {"ry": -6.0, "rz": 12.0},
            "Beard": {"rz": -60.0},
            "Tuft": {"rz": -50.0},
            "ArmL": {"rx": 10.0},
            "ForearmL": {"rx": 25.0},
            "HoofFL": {"rx": -25.0},
            "ArmR": {"turns": [("y", 60.0), ("z", -46.0), ("x", -5.0)]},
            "ForearmR": {"rx": 50.0},
            "HoofFR": {"rx": -30.0},
            "ThighL": {"rx": 5.0},
            "ShankL": {"rx": -15.0},
            "HoofBL": {"rx": 10.0},
            "ThighR": {"turns": [("y", -60.0), ("z", -46.0), ("x", 15.0)]},
            "ShankR": {"rx": -50.0},
            "HoofBR": {"rx": 25.0},
        },
    },
    "recogida": {
        "title": "3 · Recogida, con el hocico al costado",
        "copies": "Copia cómo duermen bisontes y ciervos: echado sobre el vientre, el lomo en curva y la cabeza"
        " vuelta hacia atrás, apoyada en el hombro y la mano de ese lado.",
        "pose": {
            "Chest": {"ty": -1.08, "rz": 4.0, "ry": -6.0},
            "Belly": {"ry": 10.0, "rz": 10.0},
            "Paunch": {"sy": 0.94, "ty": -0.12},
            "Hips": {"ry": 10.0, "rz": 22.0, "rx": 6.0},
            "Neck": {"turns": [("y", -62.0), ("x", -22.0), ("z", -5.0)]},
            "Head": {"turns": [("x", 22.0), ("y", -55.0)]},
            "ArmL": {"rx": -30.0},
            "ForearmL": {"rx": 100.0},
            "HoofFL": {"rx": -110.0},
            "ArmR": {"rx": -26.0},
            "ForearmR": {"rx": 96.0},
            "HoofFR": {"rx": -110.0},
            "ThighR": {"rx": 20.0, "rz": -18.0},
            "ShankR": {"rx": -31.0},
            "HoofBR": {"rx": 82.0},
            "ThighL": {"rx": 70.0, "rz": 50.0},
            "ShankL": {"rx": -20.0},
        },
    },
}

FINAL = ("vientre", "lado", "recogida")
