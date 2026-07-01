#!/usr/bin/env python3

import subprocess
import sys
import tkinter as tk
from pathlib import Path


STATIC_CODE = "cccccbkedhvtgrrfrkbcblvjuhiuetbuvuchkvtukvnn"
COUNTDOWN_SECONDS = 5
PRESS_RETURN = True

ROOT = Path(__file__).resolve().parent
UI_DIR = ROOT / "UI"


class YksoftUi:
    def __init__(self) -> None:
        self.root = tk.Tk()
        self.root.title("YubiKey")
        self.root.resizable(False, False)
        self.root.configure(background="black")

        self.background = tk.PhotoImage(file=str(UI_DIR / "Background.png"))
        self.button = tk.PhotoImage(file=str(UI_DIR / "BUTTON.png"))
        self.overlay = tk.PhotoImage(file=str(UI_DIR / "OVER LAY .png"))

        self.canvas = tk.Canvas(
            self.root,
            width=self.background.width(),
            height=self.background.height(),
            highlightthickness=0,
            borderwidth=0,
            background="black",
        )
        self.canvas.pack()

        self.canvas.create_image(0, 0, image=self.background, anchor="nw")

        self.button_x = 60
        self.button_y = 186
        self.overlay_item = self.canvas.create_image(
            self.button_x - 6,
            self.button_y - 10,
            image=self.overlay,
            anchor="nw",
            tags=("touch",),
        )
        self.button_item = self.canvas.create_image(
            self.button_x,
            self.button_y,
            image=self.button,
            anchor="nw",
            tags=("touch",),
        )

        self.status_item = self.canvas.create_text(
            self.background.width() / 2,
            545,
            text="",
            fill="#f8df7b",
            font=("Helvetica", 12, "bold"),
        )

        self.canvas.tag_bind("touch", "<Button-1>", self.on_touch)
        self.canvas.tag_bind("touch", "<Enter>", lambda _event: self.canvas.config(cursor="hand2"))
        self.canvas.tag_bind("touch", "<Leave>", lambda _event: self.canvas.config(cursor=""))

        self.running = False
        self.center_window()

    def center_window(self) -> None:
        self.root.update_idletasks()
        width = self.background.width()
        height = self.background.height()
        screen_width = self.root.winfo_screenwidth()
        screen_height = self.root.winfo_screenheight()
        x = max(0, (screen_width - width) // 2)
        y = max(0, (screen_height - height) // 2)
        self.root.geometry(f"{width}x{height}+{x}+{y}")

    def set_status(self, text: str) -> None:
        self.canvas.itemconfigure(self.status_item, text=text)

    def on_touch(self, _event=None) -> None:
        if self.running:
            return

        self.running = True
        self.copy_code()
        self.set_status(f"Click field: {COUNTDOWN_SECONDS}")
        self.count_down(COUNTDOWN_SECONDS)

    def copy_code(self) -> None:
        try:
            subprocess.run(["pbcopy"], input=STATIC_CODE, text=True, check=True)
        except Exception:
            pass

    def count_down(self, seconds: int) -> None:
        if seconds <= 0:
            self.set_status("Typing...")
            self.root.withdraw()
            self.root.after(350, self.type_code)
            return

        self.set_status(f"Click field: {seconds}")
        self.root.after(1000, lambda: self.count_down(seconds - 1))

    def type_code(self) -> None:
        escaped_code = STATIC_CODE.replace("\\", "\\\\").replace('"', '\\"')
        return_line = "key code 36" if PRESS_RETURN else ""
        script = f"""
tell application "System Events"
  keystroke "{escaped_code}"
  {return_line}
end tell
"""
        try:
            subprocess.run(["osascript", "-e", script], check=True)
        except subprocess.CalledProcessError:
            self.root.deiconify()
            self.running = False
            self.set_status("Allow Accessibility")
            return

        self.root.after(250, self.root.destroy)

    def run(self) -> None:
        self.root.mainloop()


def main() -> int:
    missing = [path for path in (UI_DIR / "Background.png", UI_DIR / "BUTTON.png", UI_DIR / "OVER LAY .png") if not path.exists()]
    if missing:
        print("Missing UI asset(s):", file=sys.stderr)
        for path in missing:
            print(f"  {path}", file=sys.stderr)
        return 1

    YksoftUi().run()
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
