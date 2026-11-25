import QtQuick

// Bulge popup content opacity; the replaced popup fades out first so both never overlap
SequentialAnimation {
    id: bulgeFade
    property bool opening: false
    PauseAnimation { duration: (bulgeFade.opening && unifiedFrame.bulgeDepth > 0.5) ? 60 : 0 }
    M3NumberAnim { duration: bulgeFade.opening ? 200 : 110 }
}
