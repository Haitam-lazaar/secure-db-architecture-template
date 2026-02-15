import random
import os
from faker import Faker
from datetime import datetime, timedelta

# CONFIGURATION
SCRIPT_DIR = os.path.dirname(os.path.abspath(__file__))
OUTPUT_FILE = os.path.normpath(os.path.join(SCRIPT_DIR, "../sql/02_install_full.sql"))

NUM_ACTEURS = 50
NUM_NAVETTES = 10
NUM_MISSIONS = 20

fake = Faker()

def escape_sql(text):
    return text.replace("'", "''")

print(f"Generating Seed Data into {OUTPUT_FILE}...")

with open(OUTPUT_FILE, "w", encoding="utf-8") as f: 
    f.write("USE ORION7;\nGO\n\n")

    f.write("SET NOCOUNT ON;\n")
    f.write("SET QUOTED_IDENTIFIER ON;\n")  # <--- REQUIRED for Filtered Indexes
    f.write("SET ANSI_NULLS ON;\n")        # <--- REQUIRED for Filtered Indexes
    f.write("GO\n\n")

    f.write("-- ORION-7 REFERENCE DATA (GENERATED)\n")

    # 1. DESTINATIONS
    destinations = [
        ("Terre", "Planete", 0, 0.0, 500000), ("Mars", "Planete", 12, 15.5, 20000), 
        ("Titan", "Lune", 75, 25.0, 5000), ("Station ORION-7", "Station", 0, 0.0, 100000)
    ]
    for dest in destinations:
        f.write(f"INSERT INTO Destinations (nom, type_destination, delai_comm_minutes, taxes_douanieres, quota_max_kg) VALUES ('{dest[0]}', '{dest[1]}', {dest[2]}, {dest[3]}, {dest[4]});\n")

    # 2. CERTIFICATIONS
    certs = ["C-X1", "C-X2", "ISO-Space", "Bio-Hazard"]
    for c in certs: 
        f.write(f"INSERT INTO Certifications (libelle) VALUES ('{c}');\n")

    # 3. NAVETTES (Minimal Set for Demo)
    owners = ['NAXA', 'SpaceX-Nova']
    shuttles = []
    for _ in range(NUM_NAVETTES):
        imm = f"SH-{random.randint(1000, 9999)}"
        shuttles.append(imm)
        f.write(f"INSERT INTO Navettes VALUES ('{imm}', '{random.choice(owners)}', {random.randrange(1000, 50000, 500)}, {random.randint(1, 5)});\n")

    # 4. ACTEURS (Mixed Types)
    types = ['Astronaute', 'Ingenieur', 'IA']
    for i in range(NUM_ACTEURS):
        atype = random.choices(types, weights=[40, 40, 20], k=1)[0]
        if atype == 'IA':
            sql = f"INSERT INTO Acteurs VALUES ('IA-{fake.word().upper()}-{random.randint(100,999)}', '{atype}', 'KERNEL-{fake.uuid4()[:8]}', 'v{random.randint(2,9)}.0');"
        else:
            sql = f"INSERT INTO Acteurs VALUES ('{escape_sql(fake.name())}', '{atype}', NULL, NULL);"
        f.write(sql + "\n")

    f.write("\nPRINT 'Reference Data Loaded Successfully';\nGO\n")

print("Done! seed file created.")