import QtQuick
import Quickshell
import Quickshell.Io
Item { id: root
 property color base: "#141313"
 property color mantle: "#141313"
 property color crust: "#141313"
 property color text: "#d1c3c8"
 property color subtext0: "#d1c3c8"
 property color subtext1: "#d1c3c8"
 property color surface0: "#d1c3c8"
 property color surface1: "#d1c3c8"
 property color surface2: "#d1c3c8"
 property color overlay0: "#d1c3c8"
 property color overlay1: "#d1c3c8"
 property color overlay2: "#d1c3c8"
 property color blue: "#d1c3c8"
 property color sapphire: "#d1c3c8"
 property color peach: "#d1c3c8"
 property color green: "#d1c3c8"
 property color red: "#d1c3c8"
 property color mauve: "#d1c3c8"
 property color pink: "#d1c3c8"
 property color yellow: "#d1c3c8"
 property color maroon: "#d1c3c8"
 property color teal: "#d1c3c8"
 Process { running: true; command: ["cat", Quickshell.env("HOME") + "/.config/matugen/colors.json"]; stdout: StdioCollector { onStreamFinished: { try { var c=JSON.parse(text).colors;
 if(c.surface) root.base=c.surface.default.color;
 if(c.surface_container_low) root.mantle=c.surface_container_low.default.color;
 if(c.background) root.crust=c.background.default.color;
 if(c.on_surface) root.text=c.on_surface.default.color;
 if(c.on_surface_variant) root.subtext0=c.on_surface_variant.default.color;
 if(c.on_surface_variant) root.subtext1=c.on_surface_variant.default.color;
 if(c.surface_container) root.surface0=c.surface_container.default.color;
 if(c.surface_container_high) root.surface1=c.surface_container_high.default.color;
 if(c.surface_container_highest) root.surface2=c.surface_container_highest.default.color;
 if(c.outline) root.overlay0=c.outline.default.color;
 if(c.outline) root.overlay1=c.outline.default.color;
 if(c.outline) root.overlay2=c.outline.default.color;
 if(c.primary) root.blue=c.primary.default.color;
 if(c.secondary) root.sapphire=c.secondary.default.color;
 if(c.tertiary) root.peach=c.tertiary.default.color;
 if(c.tertiary) root.green=c.tertiary.default.color;
 if(c.error) root.red=c.error.default.color;
 if(c.primary) root.mauve=c.primary.default.color;
 if(c.primary) root.pink=c.primary.default.color;
 if(c.tertiary) root.yellow=c.tertiary.default.color;
 if(c.error) root.maroon=c.error.default.color;
 if(c.secondary) root.teal=c.secondary.default.color;
 } catch(e) { console.warn("Capture palette:", e); } } } }
}
