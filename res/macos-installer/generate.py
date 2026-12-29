#!/usr/bin/env python3
"""Regenere le fond et la mise en page de la fenetre d'installation macOS (DMG).

Inutile pour compiler : le build utilise directement les fichiers deja generes
(background.tiff, client.DS_Store, technician.DS_Store) via scripts/make-macos-dmg.sh.
A relancer seulement si background.html, un nom d'app ou une position change :

    pip install ds_store mac_alias pillow playwright && playwright install chromium
    python3 res/macos-installer/generate.py
"""
import datetime
import io
import os
import tempfile

from ds_store import DSStore
from mac_alias import ALIAS_EJECTABLE_DISK, ALIAS_KIND_FILE, ALIAS_NO_CNID, Alias, TargetInfo, VolumeInfo
from PIL import Image
from playwright.sync_api import sync_playwright

HERE = os.path.dirname(os.path.abspath(__file__))
EDITIONS = {  # nom de l'app = nom du volume (src/brand.rs)
    "client": "SFAIT Remote Assistant",
    "technician": "SFAIT Remote Assistant Technician",
}
ORIGIN = (400, 300)  # depuis le coin bas gauche de l'ecran
WINDOW = (660, 432)  # barre de titre comprise (28 a 32 pt)
ICON_SIZE = 112
APP_POS, DEST_POS = (174, 206), (486, 206)
HIDDEN_POS = (330, 900)  # hors de vue si le Finder affiche les fichiers caches


def background():
    """TIFF a deux resolutions (72 et 144 dpi) : net sur ecran classique et Retina."""
    pages = []
    with sync_playwright() as p:
        browser = p.chromium.launch()
        for scale in (1, 2):
            page = browser.new_page(viewport={"width": 760, "height": 520}, device_scale_factor=scale)
            page.goto("file://" + os.path.join(HERE, "background.html"))
            page.evaluate("document.fonts.ready")
            image = Image.open(io.BytesIO(page.screenshot())).convert("RGB")
            image.encoderinfo = {"compression": "tiff_lzw", "dpi": (72 * scale, 72 * scale)}
            pages.append(image)
        browser.close()
    pages[0].save(os.path.join(HERE, "background.tiff"), save_all=True, append_images=pages[1:],
                  compression="tiff_lzw", dpi=(72, 72))


def alias(volume):
    """Reference au fond par nom de volume et chemin, valable quel que soit le Mac."""
    date = datetime.datetime(2026, 1, 1, tzinfo=datetime.timezone.utc)
    return Alias(
        volume=VolumeInfo(volume, date, b"H+", ALIAS_EJECTABLE_DISK, 0, b"\0\0", posix_path="/Volumes/" + volume),
        target=TargetInfo(ALIAS_KIND_FILE, "background.tiff", ALIAS_NO_CNID, ALIAS_NO_CNID, date,
                          b"\0\0\0\0", b"\0\0\0\0", folder_name=".background",
                          carbon_path=volume + ":.background:background.tiff",
                          posix_path="/.background/background.tiff"),
    ).to_bytes()


def layout(edition, name):
    with tempfile.TemporaryDirectory() as tmp:
        path = os.path.join(tmp, "DS_Store")
        with DSStore.open(path, "w+") as d:
            d["."]["vSrn"] = ("long", 1)
            d["."]["bwsp"] = {
                "WindowBounds": "{{%d, %d}, {%d, %d}}" % (ORIGIN + WINDOW),
                "ContainerShowSidebar": False, "PreviewPaneVisibility": False, "ShowPathbar": False,
                "ShowSidebar": False, "ShowStatusBar": False, "ShowTabView": False, "ShowToolbar": False,
                "SidebarWidth": 180,
            }
            d["."]["icvp"] = {
                "viewOptionsVersion": 1, "arrangeBy": "none", "labelOnBottom": True,
                "backgroundType": 2, "backgroundImageAlias": alias(name),
                # Indispensables : sans ces couleurs, macOS 27 ignore tout le bloc.
                "backgroundColorRed": 1.0, "backgroundColorGreen": 1.0, "backgroundColorBlue": 1.0,
                "iconSize": float(ICON_SIZE), "textSize": 13.0, "gridSpacing": 100.0,
                "gridOffsetX": 0.0, "gridOffsetY": 0.0, "scrollPositionX": 0.0, "scrollPositionY": 0.0,
                "showIconPreview": True, "showItemInfo": False,
            }
            d["."]["icvl"] = (b"type", b"icnv")
            d[name + ".app"]["Iloc"] = APP_POS
            d["Applications"]["Iloc"] = DEST_POS
            for hidden in (".background", ".DS_Store", ".fseventsd"):
                d[hidden]["Iloc"] = HIDDEN_POS
        with open(path, "rb") as src, open(os.path.join(HERE, edition + ".DS_Store"), "wb") as dst:
            dst.write(src.read())


if __name__ == "__main__":
    background()
    for edition, name in EDITIONS.items():
        layout(edition, name)
