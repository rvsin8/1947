"""Render a local web export using Linux WebKitGTK 4.1, GTK3 and PyGObject.

    xvfb-run -s '-screen 0 1280x1024x24' /usr/bin/python3 tools/test_webkit.py \
        build/web --mode phone --captures build/webkit-phone

Repeat with --mode desktop and a different output directory. Keep the display
unobscured, with working WebGL 2. Phone means an iPhone user agent, CSS viewport
and synthetic GDK contacts. It cannot emulate iOS Safari, hardware or notch
geometry. Use --interrupt-transfer with a split export to withhold the
second part until the loader offers a retry, then recover and continue.
Use --interrupt-session to terminate the isolated test view's WebKit process
during gameplay and verify Continue again in a fresh process.
Inspect the snapshots alongside events.jsonl and the console log.
"""
import argparse
import ctypes as c
import functools
import hashlib
import http.server
import json
import os
from pathlib import Path
import tempfile
import threading
import time


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("directory", type=Path)
    parser.add_argument("--mode", choices=("desktop", "phone"), required=True)
    parser.add_argument("--captures", type=Path, required=True)
    parser.add_argument("--interrupt-transfer", action="store_true")
    parser.add_argument("--interrupt-session", action="store_true")
    args = parser.parse_args()
    phone = args.mode == "phone"
    out = args.captures
    out.mkdir(exist_ok=True, parents=True)
    if not (args.directory / "index.html").is_file():
        parser.error("Expected a directory with index.html")
    if args.interrupt_transfer and not any(args.directory.glob("campaign-01*.bin")):
        parser.error("--interrupt-transfer needs a split campaign")
    if (out / "events.jsonl").exists():
        parser.error("Use a fresh capture directory")

    def files():
        return {
            p.relative_to(args.directory).as_posix(): hashlib.sha256(p.read_bytes()).hexdigest()
            for p in sorted(args.directory.rglob("*")) if p.is_file() and not p.is_relative_to(out)
        }

    release = files()
    # Use a clean browser profile. Same origin, same browser on page reload.
    profile = tempfile.TemporaryDirectory()
    for kind in ("CACHE", "DATA", "CONFIG"):
        os.environ[f"XDG_{kind}_HOME"] = f"{profile.name}/{kind}"

    import gi

    gi.require_version("Gtk", "3.0")
    gi.require_version("Gdk", "3.0")
    from gi import _gi
    from gi.repository import Gdk, Gtk, GLib

    # Some Linux installations ship the WebKitGTK library without introspection data.
    wk = c.CDLL("libwebkit2gtk-4.1.so.0")
    P, I, S = c.c_void_p, c.c_int, c.c_char_p
    Callback = c.CFUNCTYPE(None, P, P, P)


    def api(name, result=P, *params):
        fn = getattr(wk, name)
        fn.restype, fn.argtypes = result, params
        return fn


    start = time.monotonic()
    failures = []


    def log(name, **fields):
        record = dict(time_s=round(time.monotonic() - start, 3), event=name, **fields)
        with (out / "events.jsonl").open("a") as stream:
            print(json.dumps(record), file=stream)
        print(name, round(record["time_s"], 1), flush=True)


    def require(test, why):
        if not test:
            raise RuntimeError(why)


    def spin(seconds):
        end = time.monotonic() + seconds
        context = GLib.MainContext.default()
        while time.monotonic() < end:
            require(not failures, failures)
            context.iteration(False)
            time.sleep(0.002)


    def until(check, step=0.25):
        end = time.monotonic() + 180
        while time.monotonic() < end:
            if check():
                return
            spin(step)
        raise TimeoutError("Browser did not reach the next state")


    def js(expr):
        values = []

        @Callback
        def finish(obj, task, _):
            result = api("webkit_web_view_evaluate_javascript_finish", P, P, P, P)(obj, task, None)
            if not result:
                failures.append("JavaScript evaluation failed")
                return
            text = api("jsc_value_to_string", P, P)(result)
            try:
                values.append(json.loads(c.string_at(text)))
            finally:
                api("g_free", None, P)(text)
                api("g_object_unref", None, P)(result)

        source = f"JSON.stringify(({expr})??null)".encode()
        evaluate = api("webkit_web_view_evaluate_javascript", None, P, S, c.c_ssize_t, S, S, P, Callback, P)
        evaluate(web, source, -1, None, None, None, finish, None)
        until(lambda: values, step=0.005)
        return values[0]


    window = Gtk.Window()
    window.set_decorated(False)
    phone_size = (844, 390) if args.interrupt_transfer else (390, 844)
    window.set_default_size(*(phone_size if phone else (1280, 720)))
    web = api("webkit_web_view_new")()
    view = _gi.pygobject_new_full(web, False)
    expected_exit = False
    terminations = []

    def terminated(_, reason):
        if expected_exit and int(reason) == 2 and not terminations:  # TERMINATED_BY_API
            terminations.append(int(reason))
        else:
            failures.append("Unexpected WebKit termination: " + str(reason))

    view.connect("web-process-terminated", terminated)
    # WebKit can keep the old DOM alive while it prepares a navigation.
    # Wait for the next WEBKIT_LOAD_FINISHED signal before reading the loader.
    loads = []
    view.connect("load-changed", lambda _, event: loads.append(time.monotonic()) if int(event) == 3 else None)
    settings = api("webkit_web_view_get_settings", P, P)(web)
    for setting in ["enable_webgl", "hardware_acceleration_policy", "enable_write_console_messages_to_stdout"]:
        api("webkit_settings_set_" + setting, None, P, I)(settings, 1)
    if phone:
        ua = b"Mozilla/5.0 (iPhone; CPU iPhone OS 17_4 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.4 Mobile/15E148 Safari/604.1"
        api("webkit_settings_set_user_agent", None, P, S)(settings, ua)

    # Count actual submissions and WebGL calls, without bypassing frame pacing.
    probe = b"""
    window.qa = {frames: [], errors: [], events: [], draws: 0};
    for(const event of ['touchstart', 'touchend', 'touchmove', 'keydown', 'keyup', 'mousedown', 'mouseup']) {
        addEventListener(event, e => {
            const pt = e.changedTouches?.[0] || e;
            qa.events.push([event, e.isTrusted, e.code || pt?.clientX, pt?.clientY]);
        }, true);
    }
    addEventListener('error', e => qa.errors.push(String(e.message)));
    addEventListener('unhandledrejection', e => qa.errors.push(String(e.reason)));
    for (const name of ['drawArrays','drawElements','drawArraysInstanced','drawElementsInstanced']) {
        const proto = WebGL2RenderingContext.prototype;
        const call = proto[name];
        proto[name] = function(...args) {
            qa.draws++;
            return call.apply(this,args);
        };
    }
    addEventListener('DOMContentLoaded', () => {
        const submit = courtyardFrames.submitted.bind(courtyardFrames);
        courtyardFrames.submitted = () => {
            submit();
            qa.frames.push([performance.now(), qa.draws]);
            qa.draws = 0;
        };
    });
    """
    manager = api("webkit_web_view_get_user_content_manager", P, P)(web)
    script = api("webkit_user_script_new", P, S, I, I, P, P)(probe, 0, 0, None, None)
    api("webkit_user_content_manager_add_script", None, P, P)(manager, script)
    api("webkit_user_script_unref", None, P)(script)
    window.add(view)
    window.show_all()
    view.grab_focus()


    def snapshot(name, turn=False):
        spin(0.25)
        width, height = window.get_size()
        data = js("""({
            size:[innerWidth,innerHeight], dpr:devicePixelRatio, ua:navigator.userAgent,
            canvas:[canvas.width,canvas.height], errors:qa.errors, events:qa.events,
            turned:document.querySelector('#turn')?.offsetHeight>0, time_ms:performance.now(),
            playingFrames:qa.frames, loaded:document.querySelector('#front')?.hidden,
            transfer:performance.getEntriesByType('resource').map(r=>[r.name,r.transferSize])
        })""")
        image = Gdk.pixbuf_get_from_window(window.get_window(), 0, 0, width, height)
        image.savev(str(out / (name + ".png")), "png", [], [])
        log(name, **data)
        require(data["size"] == [width, height], "Viewport dimensions changed")
        require(not data["errors"] and data["loaded"], data)
        require(data["turned"] == turn, "Incorrect rotation prompt")
        require(data["canvas"] == [round(v * data["dpr"]) for v in data["size"]], "Stale canvas dimensions")
        return image.get_pixels()


    def resize(width, height):
        window.resize(width, height)
        until(lambda: js("[innerWidth,innerHeight]") == [width, height])
        spin(0.55)


    def contact(kind, x, y, finger=1):
        event = Gdk.Event.new(getattr(Gdk.EventType, "TOUCH_" + kind))
        event.touch.window = view.get_window()
        event.touch.time = int(time.monotonic() * 1000) & 0xffffffff
        event.touch.x = event.touch.x_root = x
        event.touch.y = event.touch.y_root = y
        event.touch.send_event = 1
        device = window.get_display().get_default_seat().get_pointer()
        event.set_device(device)
        event.set_source_device(device)
        # PyGObject exposes GdkEventTouch.sequence as an opaque boxed object.
        # Set only that slot in the synthetic event to identify concurrent contacts.
        class Touch(c.Structure):
            _fields_ = [("kind", I), ("win", P), ("send", c.c_byte), ("time", c.c_uint),
                        ("x", c.c_double), ("y", c.c_double), ("axes", P), ("state", c.c_uint),
                        ("sequence", P)]
        raw = Touch.from_address(hash(event))
        require((raw.x, raw.y) == (x, y), "Unexpected GDK event ABI")
        raw.sequence = finger
        view.event(event)
        spin(0.09)


    def tap(x, y):
        contact("BEGIN", x, y)
        contact("END", x, y)


    def click(x, y):
        for kind in (Gdk.EventType.BUTTON_PRESS, Gdk.EventType.BUTTON_RELEASE):
            event = Gdk.Event.new(kind)
            event.button.window = view.get_window()
            event.button.button = 1
            event.button.x = event.button.x_root = x
            event.button.y = event.button.y_root = y
            event.button.time = int(time.monotonic() * 1000) & 0xffffffff
            event.button.send_event = 1
            event.set_device(window.get_display().get_default_seat().get_pointer())
            view.event(event)
            spin(0.12)


    def key(name, down):
        keyval = Gdk.keyval_from_name(name)
        mapping = Gdk.Keymap.get_for_display(window.get_display())
        ok, entries = mapping.get_entries_for_keyval(keyval)
        require(ok, "No keyboard mapping for " + name)
        event = Gdk.Event.new(Gdk.EventType.KEY_PRESS if down else Gdk.EventType.KEY_RELEASE)
        event.key.window = view.get_window()
        event.key.keyval = keyval
        event.key.hardware_keycode = entries[0].keycode
        event.key.time = int(time.monotonic() * 1000) & 0xffffffff
        event.key.send_event = 1
        event.set_device(window.get_display().get_default_seat().get_keyboard())
        view.event(event)
        spin(0.12)


    def press(name):
        key(name, True)
        key(name, False)


    def frames(count):
        target = js("qa.frames.length") + count
        until(lambda: js("qa.frames.length") >= target)


    def cover():
        def ready():
            status = js("""({
                ready: document.querySelector('#front')?.hidden,
                failure: document.querySelector('#track')?.hidden,
                text: document.querySelector('#words')?.textContent,
                errors: window.qa?.errors || []
            })""")
            require(not status["failure"] and not status["errors"], status)
            return status.get("ready")

        until(ready)
        spin(1.3)


    def brightness(pixels):
        sample = pixels[::19]
        return sum(sample) / len(sample)


    def run(url):
        nonlocal expected_exit
        version = [api(f"webkit_get_{part}_version", I)() for part in ("major", "minor", "micro")]
        log("start", mode=args.mode, webkit=version, software_gl=os.getenv("LIBGL_ALWAYS_SOFTWARE"),
            files=release, interrupt_session=args.interrupt_session, interrupt_transfer=args.interrupt_transfer)
        count = len(loads)
        api("webkit_web_view_load_uri", None, P, S)(web, url.encode())
        until(lambda: len(loads) > count)
        if args.interrupt_transfer:
            until(lambda: js("document.querySelector('#again')?.offsetHeight > 0 || qa.errors.length"))
            error = js("document.querySelector('#words')?.textContent")
            require(not js("qa.errors.length") and "404" in error, "Unexpected loader failure")
            log("missing-part", text=error)
            spin(0.35)  # Let WebKit paint the retry prompt before the screenshot.
            width, height = window.get_size()
            image = Gdk.pixbuf_get_from_window(window.get_window(), 0, 0, width, height)
            image.savev(str(out / "missing.png"), "png", [], [])
            interrupted.clear()
            x, y = js("""(() => {
                const box = document.querySelector('#again').getBoundingClientRect();
                return [box.x + box.width / 2, box.y + box.height / 2];
            })()""")
            count = len(loads)
            tap(int(x), int(y))
            until(lambda: len(loads) > count)
            until(lambda: js("performance.getEntriesByType('navigation')[0]?.type === 'reload'"))
            log("retry")
            if phone:
                resize(390, 844)
        cover()
        if phone:
            snapshot("portrait", turn=True)
            resize(844, 390)
        snapshot("cover")
        tap(557, 131) if phone else press("Return")
        # A cold browser can still be fading the cover when a fixed delay
        # ends. The opening only submits 3D frames once the lane is on screen.
        frames(2)
        snapshot("intro")
        log("skip")
        tap(810, 375) if phone else press("space")
        frames(6)
        start_image = snapshot("courtyard")
        if phone:
            contact("BEGIN", 160, 292)
            contact("UPDATE", 160, 242)
            contact("BEGIN", 555, 186, 2)
            contact("UPDATE", 620, 186, 2)
            frames(2)
            snapshot("two-contacts")
            require(js("qa.events.filter(e => e[0]==='touchmove' && e[1]).length") >= 2,
                    "Missing GTK touch moves")
            contact("END", 620, 186, 2)
            contact("END", 160, 242)
        else:
            click(640, 360)
            frames(2)
            acquired = js("document.pointerLockElement === document.querySelector('#canvas')")
            log("click", locked=acquired, events=js("qa.events"), errors=js("qa.errors"))
            require(acquired and js("qa.events.some(e => e[0]==='mousedown' && e[1])"),
                    "Mouse click did not capture the pointer")
            key("w", True)
            frames(2)
            key("w", False)
            require(js("qa.events.some(e => e[0]==='keydown' && e[2]==='KeyW')"), "No W keydown")
        frames(3)
        moved = snapshot("after-movement")
        changed = sum(abs(a - b) > 20 for a, b in zip(start_image[::19], moved[::19]))
        require(changed > len(moved) / 190, "Too little picture change after walking")
        if phone:
            resize(390, 844)
            snapshot("turned", turn=True)
            resize(844, 390)
            frames(2)
            auto_pause = snapshot("rotation-pause")
            require(brightness(auto_pause) < brightness(moved) * 0.80, "No pause after rotation")
            tap(303, 128)  # Go on
            frames(2)
            moved = snapshot("resumed")
            require(brightness(moved) > brightness(auto_pause) * 1.2, "Go on did not resume")
            tap(805, 35)
        else:
            press("Escape")
        frames(3)
        paused = snapshot("paused")
        require(not js("!!document.pointerLockElement"), "Pointer remains locked during pause")
        require(brightness(paused) < brightness(moved) * 0.80, "Pause overlay missing")
        if phone:
            # Effective content viewport for 47-pixel sides and 21 pixels at bottom.
            resize(750, 369)
            frames(2)
            reduced = snapshot("reduced-viewport")
            tap(270, 120)
            frames(3)
            active = snapshot("reduced-playing")
            require(brightness(active) > brightness(reduced) * 1.2, "Cannot resume in the narrower viewport")
            tap(715, 32)
            frames(3)
            reduced_again = snapshot("reduced-paused")
            require(brightness(reduced_again) < brightness(active) * 0.8, "Cannot pause in the narrower viewport")
            resize(844, 390)
            frames(2)
            snapshot("restored-viewport")
        spin(2)
        count = len(loads)
        api("webkit_web_view_reload", None, P)(web)
        until(lambda: len(loads) > count)
        cover()
        snapshot("reload")
        require(js("performance.getEntriesByType('navigation')[0].type === 'reload'"), "No reload")
        tap(557, 111) if phone else press("Return")
        # Continue must reach 3D without another skip or any intro.
        frames(5)
        continued = snapshot("continued")
        # The courtyard keeps where the child stood, not only that she had begun (tests/checks.gd, story.gd _courtyard_place).
        # People have moved a little in between. The first view of the yard differs by twice this much.
        difference = sum(abs(a - b) for a, b in zip(moved[::19], continued[::19]))
        require(difference / len(moved[::19]) < 16, "Continue missed the place in the courtyard")
        if args.interrupt_session:
            # No onpagehide, blur, graceful quit or additional pause/save.
            # Only this temporary test profile is terminated.
            expected_exit = True
            api("webkit_web_view_terminate_web_process", None, P)(web)
            until(lambda: terminations)
            expected_exit = False
            log("terminated-during-play", reason=terminations[0])
            count = len(loads)
            api("webkit_web_view_load_uri", None, P, S)(web, url.encode())
            until(lambda: len(loads) > count)
            cover()
            snapshot("reopened")
            tap(557, 111) if phone else press("Return")
            frames(5)
            fresh = snapshot("recovered")
            change = sum(abs(a - b) for a, b in zip(moved[::19], fresh[::19]))
            require(change / len(moved[::19]) < 16, "Wrong place after WebKit termination")
        require(not failures, failures)
        require(files() == release, "The browser export changed during the run")
        log("complete", unchanged=True)


    interrupted = threading.Event()
    if args.interrupt_transfer:
        interrupted.set()


    class ExportHandler(http.server.SimpleHTTPRequestHandler):
        def do_GET(self):
            if interrupted.is_set() and self.path.startswith("/campaign-01"):
                self.send_error(404, "Deliberately unavailable during the retry test")
                return
            super().do_GET()


    handler = functools.partial(ExportHandler, directory=str(args.directory))
    with http.server.ThreadingHTTPServer(("127.0.0.1", 0), handler) as server:
        threading.Thread(target=server.serve_forever, daemon=True).start()
        try:
            run(f"http://127.0.0.1:{server.server_port}/")
        except BaseException as exc:
            log("failed", error=str(exc))
            raise
        finally:
            server.shutdown()
            window.destroy()


if __name__ == "__main__":
    main()
