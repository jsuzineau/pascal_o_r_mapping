"""Prepare les fichiers servis par la version web de jsNote.

- chants.json    : export de la table Chant de la base SQLite Android
- notes/<diapason>/<midi>.mp3 : copie des sons Android, nommes par numero midi
  (les noms d'origine contiennent des # et des accents, penibles dans une URL)

A relancer apres toute modification de jsNote.sqlite ou des sons :
    python prepare_assets.py
"""
import json
import shutil
import sqlite3
from pathlib import Path

ICI = Path(__file__).resolve().parent
ASSETS = ICI.parent.parent / 'lamw' / 'jsNote' / 'assets'
DIAPASONS = {'440': 'notes_440Hz_noire', '432': 'notes_432Hz_noire'}
NOTES = ['do', 'do#', 'ré', 'mib', 'mi', 'fa', 'fa#', 'sol', 'sol#', 'la', 'sib', 'si']


def midi_from_nom(nom):
    # meme convention que uFrequence.pas : do3 = 60
    return 60 + (int(nom[-1]) - 3) * 12 + NOTES.index(nom[:-1])


def exporte_chants():
    base = sqlite3.connect((ASSETS / 'jsNote.sqlite').as_uri() + '?mode=ro', uri=True)
    chants = [{'id': id_, 'titre': titre,
               'voix': [n.strip() for n in ns if n and n.strip()]}
              for id_, titre, *ns in
              base.execute('select id, Titre, n1, n2, n3, n4 from Chant order by id')]
    base.close()
    lignes = ',\n'.join(json.dumps(c, ensure_ascii=False) for c in chants)
    (ICI / 'chants.json').write_text('[\n' + lignes + '\n]\n', encoding='utf-8', newline='\n')
    return chants


def copie_sons():
    midis = {}
    for diapason, source in DIAPASONS.items():
        cible = ICI / 'notes' / diapason
        cible.mkdir(parents=True, exist_ok=True)
        midis[diapason] = set()
        for mp3 in (ASSETS / source).glob('*.mp3'):
            midi = midi_from_nom(mp3.stem)
            shutil.copyfile(mp3, cible / f'{midi}.mp3')
            midis[diapason].add(midi)
    return midis


print(len(exporte_chants()), 'chants')
for diapason, midis in copie_sons().items():
    trous = set(range(min(midis), max(midis) + 1)) - midis
    print(diapason, 'Hz :', len(midis), 'sons, midi', min(midis), 'a', max(midis), 'manquants', trous)
