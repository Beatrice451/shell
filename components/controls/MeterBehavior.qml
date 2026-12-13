import QtQuick
import qs.components

Behavior {
    id: motion

    property real pixelsPerUnit: 1
    property bool adaptive: true
    property bool animateChanges: true
    property int interval: 0

    // Sample once per new reading. Tracking the animated property continuously
    // would change the duration partway through the transition.
    onTargetValueChanged: {
        if (!adaptive || !targetProperty.object)
            return;
        const current = targetProperty.object[targetProperty.name];
        const distance = Math.abs(targetValue - current) * pixelsPerUnit;
        interval = !Number.isFinite(distance) || distance < 1 ? 0 : distance <= 5 ? 80 : 160;
    }

    enabled: !adaptive || (animateChanges && interval > 0)

    Anim {
        Binding on duration {
            when: motion.adaptive
            value: motion.interval
        }
    }
}
