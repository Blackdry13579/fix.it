#!/usr/bin/env python3
"""Capture les écrans de la maquette HTML FixIt pour docs/report.pdf.

Prérequis : selenium + chromedriver + chromium (déjà présents dans l'environnement).
Lancement depuis la racine du projet corrigé :
    python3 docs/src/capture_mockups.py
"""
from pathlib import Path

from selenium import webdriver
from selenium.webdriver.chrome.options import Options
from selenium.webdriver.chrome.service import Service

ROOT = Path(__file__).resolve().parents[2]
MOCKUP = (ROOT / "html_mockup" / "index.html").as_uri()
OUT = ROOT / "docs" / "screenshots"
OUT.mkdir(parents=True, exist_ok=True)


def build_driver() -> webdriver.Chrome:
    options = Options()
    options.binary_location = "/usr/bin/chromium"
    options.add_argument("--headless=new")
    options.add_argument("--no-sandbox")
    options.add_argument("--disable-gpu")
    options.add_argument("--hide-scrollbars")
    options.add_argument("--force-device-scale-factor=2")
    options.add_argument("--window-size=1500,1050")
    return webdriver.Chrome(service=Service("/usr/bin/chromedriver"), options=options)


def shot(driver, name: str) -> None:
    phone = driver.find_element("css selector", "#phone")
    path = OUT / name
    phone.screenshot(str(path))
    meta = driver.execute_script(
        "return {role:S.role, screen:S.screen, param:S.param,"
        " text:document.querySelector('#view').innerText.slice(0,160)}"
    )
    print(f"écrit {path.relative_to(ROOT)} — rôle={meta['role']} écran={meta['screen']} "
          f"param={meta['param']} :: {meta['text'].splitlines()[0] if meta['text'] else ''}")


def main() -> None:
    driver = build_driver()
    try:
        driver.get(MOCKUP)
        driver.execute_script("return document.fonts.ready")
        driver.implicitly_wait(0.2)

        # 1. Bienvenue (avant connexion)
        driver.execute_script("jumpTo('welcome')")
        driver.execute_script("return document.fonts.ready")
        shot(driver, "01-bienvenue.png")

        # 2. Accueil du demandeur
        driver.execute_script("jumpTo('r-home')")
        driver.execute_script("S.loaded[(S.user?S.user.email:'')+'r-home']=1; render('')")
        shot(driver, "02-accueil-demandeur.png")

        # 3. Nouveau signalement : étape 1, position détectée
        driver.execute_script("jumpTo('r-new'); ACT.locate({})")
        driver.implicitly_wait(2.0)
        shot(driver, "03-signalement-position.png")

        # 4. Détail d'une panne côté demandeur (FX-1049, en cours)
        driver.execute_script("jumpTo('detail')")
        shot(driver, "04-detail-demandeur.png")

        # 5. Liste campus avec filtres (onglet Alertes)
        driver.execute_script("jumpTo('r-alerts'); ACT.seg({v:'campus'}); ACT.ftoggle({})")
        shot(driver, "05-alertes-campus.png")

        # 6. Accueil du technicien (charge 2/3). sideTo force le rôle,
        # jumpTo seul conserverait le rôle du demandeur.
        driver.execute_script("sideTo('t'); jumpTo('t-home'); S.loaded[(S.user?S.user.email:'')+'t-home']=1; render('')")
        shot(driver, "06-accueil-technicien.png")

        # 7. Détail côté technicien (FX-1053) : démarrer / clôturer / bloquer
        driver.execute_script("jumpTo('detail')")
        shot(driver, "07-detail-technicien.png")

        # 8. Accueil du responsable : KPI et blocages
        driver.execute_script("sideTo('m'); jumpTo('m-home'); S.loaded[(S.user?S.user.email:'')+'m-home']=1; render('')")
        shot(driver, "08-accueil-responsable.png")

        # 9. Détail côté responsable (FX-1037) : blocage, historique, affectation
        driver.execute_script("jumpTo('detail')")
        shot(driver, "09-detail-responsable.png")

        # 10. Statistiques 7 jours
        driver.execute_script("jumpTo('m-stats')")
        shot(driver, "10-statistiques.png")
    finally:
        driver.quit()


if __name__ == "__main__":
    main()
