pragma Singleton
import QtQuick
import Quickshell

// Material 3 motion tokens
Singleton {
    readonly property list<real> emphasizedDecel: [0.05, 0.7, 0.1, 1, 1, 1]
    readonly property list<real> emphasizedAccel: [0.3, 0, 0.8, 0.15, 1, 1]
    readonly property list<real> standard: [0.2, 0, 0, 1, 1, 1]
    readonly property int short: 200
    readonly property int medium: 350
    readonly property int long: 500
}
