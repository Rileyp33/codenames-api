# Plays a two-player game in real browsers against the live web app and API.
import json, sys, urllib.request
from playwright.sync_api import sync_playwright
SITE, API = "https://codenames-rp-web-4d3c16a027f4.herokuapp.com", "https://codenames-rp-api-64d9c79f9cbb.herokuapp.com"
errors = []
with sync_playwright() as p:
    browser = p.chromium.launch()
    def page(width, height, scheme):
        g = browser.new_context(viewport={"width": width, "height": height}, color_scheme=scheme).new_page()
        g.on("pageerror", lambda e: errors.append(str(e)[:300]))
        g.on("console", lambda m: errors.append(m.text[:300]) if m.type == "error" else None)
        g.goto(SITE, timeout=60000); g.get_by_text("New Game", exact=True).wait_for(timeout=30000)
        return g
    def tap(g, text):
        g.get_by_text(text, exact=True).last.click(); g.wait_for_timeout(900)
    def enter(g, field, text):
        # Click and type like a person: filling by script hides focus bugs.
        g.get_by_placeholder(field).last.click(); g.keyboard.type(text)
    def check(ok, what):
        print("ok  " if ok else "FAILED", what)
        if not ok: print(errors); sys.exit(1)
    a = page(1440, 900, "light")
    tap(a, "New Game"); enter(a, "Codename", "webcheck"); tap(a, "Create Game")
    a.get_by_text("Field Operative").wait_for(timeout=20000); tap(a, "Field Operative"); tap(a, "Join Game")
    a.get_by_text("Codename:  webcheck").wait_for(timeout=20000)
    game = a.url.split("/game/")[1].split("/")[0]; check(True, f"desktop player created game {game}")
    z = page(390, 844, "dark")
    tap(z, "Join Game"); enter(z, "Game ID", game); enter(z, "Codename", "webcheck"); tap(z, "Select Role")
    z.get_by_text("Spymaster", exact=True).last.wait_for(timeout=20000); tap(z, "Spymaster"); tap(z, "Join Game")
    z.get_by_text("Codename:  webcheck").wait_for(timeout=20000); check(True, "phone-size player joined")
    z.wait_for_timeout(2500); a.wait_for_timeout(1500)
    cells = json.load(urllib.request.urlopen(f"{API}/api/v1/local_games/{game}?codename=webcheck"))["cells"]
    reds = [c["word"] for c in cells if c["color"] == "red-agent"]
    def flip(word):
        a.evaluate("""w => { let n = [...document.querySelectorAll('div')].filter(d => !d.children.length && d.textContent === w && d.offsetParent).pop(); while (n && n.tabIndex < 0) n = n.parentElement; n.click() }""", word); a.wait_for_timeout(500)
    for word in reds[:2]: flip(word)
    a.reload(); a.get_by_text("Codename:  webcheck").wait_for(timeout=20000); a.wait_for_timeout(3000); check(True, "game survives a page refresh")
    for word in reds[2:]: flip(word)
    for g, who in ((a, "desktop"), (z, "phone")):
        g.get_by_text("Red team wins!").wait_for(timeout=15000); check(True, f"{who} player sees the win")
    score = a.get_by_label("Reset score").inner_text(); check("red 1 up" in score.lower(), "the win is on the cup bar")
    a.get_by_text("Reveal All", exact=True).last.click(); a.get_by_text("Hide", exact=True).last.wait_for(timeout=5000)
    check(z.get_by_text("Reveal All", exact=True).count() > 0, "reveal all works and stays on one screen")
    a.wait_for_timeout(1500); a.get_by_text("Next Game", exact=True).last.click()
    a.wait_for_url(lambda u: f"/game/{game}/" not in u, timeout=15000); following = a.url.split("/game/")[1].split("/")[0]
    z.wait_for_url(lambda u: f"/game/{following}/" in u, timeout=15000); check(True, f"both players moved to game {following}")
    late = page(390, 844, "light"); late.goto(f"{SITE}/game/{game}/webcheck/operative")
    late.get_by_text("Join next game", exact=True).last.click(timeout=20000)
    late.wait_for_url(lambda u: f"/game/{following}/" in u, timeout=15000); check(True, "a player who missed the move can still join")
    check(not errors, "no browser errors")
