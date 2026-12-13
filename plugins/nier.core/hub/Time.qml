pragma Singleton
import Quickshell
import QtQuick

Item {
    id: root
    // Set by the menu while it is on screen, so the clock is not ticking every
    // second for nothing.
    property bool active: false

    SystemClock {
        id: clock
        enabled: root.active
        precision: SystemClock.Seconds
    }

    readonly property var now: clock.date ?? new Date()
    readonly property var months: ["JANUARY", "FEBRUARY", "MARCH", "APRIL", "MAY", "JUNE", "JULY", "AUGUST", "SEPTEMBER", "OCTOBER", "NOVEMBER", "DECEMBER"]
    readonly property var days: ["SUNDAY", "MONDAY", "TUESDAY", "WEDNESDAY", "THURSDAY", "FRIDAY", "SATURDAY"]

    function pad(n, w) {
        return n.toString().padStart(w || 2, "0");
    }

    readonly property string hours: pad(now.getHours())
    readonly property string minutes: pad(now.getMinutes())
    readonly property string seconds: pad(now.getSeconds())
    readonly property int second: now.getSeconds()
    readonly property string time: hours + ":" + minutes
    readonly property string weekday: days[now.getDay()]
    readonly property string month: months[now.getMonth()]
    readonly property string dateNumeric: pad(now.getDate()) + "." + pad(now.getMonth() + 1) + "." + now.getFullYear()

    readonly property int dayOfYear: {
        const start = new Date(now.getFullYear(), 0, 0);
        return Math.floor((now - start) / 86400000);
    }
    readonly property int weekNumber: {
        const d = new Date(Date.UTC(now.getFullYear(), now.getMonth(), now.getDate()));
        const dayNum = d.getUTCDay() || 7;
        d.setUTCDate(d.getUTCDate() + 4 - dayNum);
        const yearStart = new Date(Date.UTC(d.getUTCFullYear(), 0, 1));
        return Math.ceil(((d - yearStart) / 86400000 + 1) / 7);
    }
}
