import qs.services
import QtQuick
import Quickshell
import qs.modules.owari.onScreenDisplay

OsdValueIndicator {
    id: rotateIcon

    icon: "wb_twilight"
    name: Translation.tr("Gamma")
    from: NightLight.gammaLowerLimit / 100
    value: NightLight.gamma / 100 ?? 0.5
}
