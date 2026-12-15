import QtQuick
Item { property real currentWidth: 1920; property real currentHeight: 1080; function s(v) { return Math.round(v * Math.max(0.7, Math.min(1.3, currentWidth / 1920))); } }
