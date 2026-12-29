"""Smoke-test a served full campaign Web export. Requires playwright and Chromium.

python tools/test_web_courtyard.py http://localhost:8000 --captures /tmp/courtyard
"""
import argparse
from pathlib import Path

from playwright.sync_api import sync_playwright


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("url")
    parser.add_argument("--chromium", help="Use an installed Chromium executable")
    parser.add_argument("--captures", type=Path)
    parser.add_argument("--software-gl", action="store_true")
    args = parser.parse_args()
    flags = []
    if args.software_gl:
        flags += ["--use-gl=angle", "--use-angle=swiftshader", "--enable-unsafe-swiftshader",
                  "--disable-gpu-watchdog", "--disable-dev-shm-usage"]
    if args.captures:
        args.captures.mkdir(exist_ok=True, parents=True)

    with sync_playwright() as automation:
        browser = automation.chromium.launch(executable_path=args.chromium, args=flags)
        context = browser.new_context(
            viewport={"width": 390, "height": 844}, device_scale_factor=2,
            user_agent=automation.devices["iPhone 13"]["user_agent"], has_touch=True, is_mobile=True,
        )
        page = context.new_page()
        page.set_default_timeout(180000)
        errors = []
        page.on("pageerror", lambda error: errors.append(str(error)))
        page.on("crash", lambda _: errors.append("Browser tab crashed"))
        touch = context.new_cdp_session(page)

        def cover():
            page.goto(args.url, wait_until="domcontentloaded")
            page.locator("#front").wait_for(state="hidden")
            # Observe fences inserted after real 3D draws. Leave rendering and timing intact.
            page.evaluate("""() => {
                const frames = window.courtyardFrames;
                const submit = frames.submitted.bind(frames);
                window.testWorldFrames = 0;
                frames.submitted = () => { submit(); window.testWorldFrames++; };
            }""")

        def capture(name):
            if args.captures:
                page.screenshot(path=str(args.captures / (name + ".png")))

        def drag(x, y, dx, dy):
            for event, points in [
                ("touchStart", [{"x": x, "y": y}]), ("touchMove", [{"x": x + dx, "y": y + dy}])
            ]:
                touch.send("Input.dispatchTouchEvent", {"type": event, "touchPoints": points})
            before = page.evaluate("window.testWorldFrames")
            page.wait_for_function("n => window.testWorldFrames >= n + 2", arg=before)
            touch.send("Input.dispatchTouchEvent", {"type": "touchEnd", "touchPoints": []})

        cover()
        assert page.locator("#turn").is_visible(), "Missing portrait rotation prompt"
        page.set_viewport_size({"width": 844, "height": 390})
        page.locator("#turn").wait_for(state="hidden")
        # These coordinates are the displayed controls at the fixed landscape viewport.
        page.touchscreen.tap(557, 144)  # Begin
        # Wait for the lane in the opening. Earlier taps can hit the cover.
        page.wait_for_function("window.testWorldFrames >= 2")
        capture("intro")
        page.touchscreen.tap(815, 378)  # Skip
        after_skip = page.evaluate("window.testWorldFrames")
        page.wait_for_function("n => window.testWorldFrames >= n + 6", arg=after_skip)
        capture("courtyard")
        drag(160, 292, 0, -50)
        drag(555, 186, 65, 0)
        capture("walk-look")
        page.touchscreen.tap(804, 35)  # Pause and checkpoint
        page.wait_for_timeout(8000)
        capture("pause")
        cover()
        capture("continue-menu")
        page.touchscreen.tap(557, 115)  # Continue lies above Begin after a save
        page.wait_for_function("window.testWorldFrames >= 4")
        capture("continued")
        assert not errors, errors
        browser.close()
        print("Passed courtyard entry, touch movement and rendered Continue after reload.")


if __name__ == "__main__":
    main()
