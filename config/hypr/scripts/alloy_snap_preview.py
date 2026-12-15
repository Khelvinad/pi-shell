"""Optional live magnet feedback. No window mutations or idle polling."""
import os
import subprocess
import threading
import time

def preview_rect(monitors, cursor, rect):
    """Return screen name and clipped monitor-local logical rectangle."""
    x,y,w,h = rect
    for m in monitors:
        try:
            if m.get("disabled"): continue
            scale = float(m["scale"])
            if not .1 <= scale <= 10: continue
            mw,mh = int(m["width"]),int(m["height"])
            if int(m.get("transform",0)) in (1,3,5,7): mw,mh=mh,mw
            mw,mh=round(mw/scale),round(mh/scale)
            mx,my=int(m["x"]),int(m["y"])
            if not (mx <= cursor["x"] < mx+mw and my <= cursor["y"] < my+mh): continue
            x0,y0=max(0,x-mx),max(0,y-my)
            x1,y1=min(mw,x+w-mx),min(mh,y+h-my)
            name=m.get("name")
            if isinstance(name,str) and name and x1>x0 and y1>y0:
                return name,x0,y0,x1-x0,y1-y0
        except (KeyError,ValueError,TypeError,OverflowError):
            continue
    return None

class Preview:
    def __init__(self):
        self.condition=threading.Condition()
        self.pending=None
        self.dirty=False
        self.last=None
        self.sent_at=0
        self.worker=None

    def update(self, rect):
        now=time.monotonic()
        if rect == self.last and (rect is None or now-self.sent_at < .5):
            return
        if rect is not None and self.last is not None and now-self.sent_at < .1:
            return
        self.last=rect
        self.sent_at=now
        with self.condition:
            self.pending=rect
            self.dirty=True
            if self.worker is None:
                self.worker=threading.Thread(target=self._run, daemon=True)
                self.worker.start()
            self.condition.notify()

    def _run(self):
        while True:
            with self.condition:
                while not self.dirty:
                    # Reclaim the worker after a drag rather than retain a thread forever.
                    if not self.condition.wait(timeout=2) and not self.dirty:
                        self.worker=None
                        return
                rect=self.pending
                self.dirty=False
            args=["qs","-p",os.path.expanduser("~/.config/quickshell"),"ipc","call","alloySnap"]
            args += ["clear"] if rect is None else ["show",*map(str,rect)]
            try:
                subprocess.run(args,stdout=subprocess.DEVNULL,stderr=subprocess.DEVNULL,timeout=.3)
            except (OSError,subprocess.SubprocessError):
                pass
