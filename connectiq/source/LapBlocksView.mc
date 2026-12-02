import Toybox.Activity;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.UserProfile;
import Toybox.WatchUi;

//! Full-screen Connect IQ DataField rendering the Lap Blocks workout UI.
class LapBlocksView extends WatchUi.DataField {

    private var _engine as BlockTrackerEngine;
    public var lastWidth as Number = 246;
    public var lastHeight as Number = 322;

    // Palette constants matching the verified Edge 540/840 visualizer
    private static const COLOR_BLUE  = 0x52A8F2;
    private static const COLOR_GREEN = 0x4CC37A;
    private static const COLOR_RED   = 0xF25F5C;

    private static const DAY_BG       = 0xFFFFFF;
    private static const DAY_INK      = 0x000000;
    private static const DAY_MUTED    = 0x52525B;
    private static const DAY_BORDER   = 0x71717A;
    private static const DAY_HAIRLINE = 0xE4E4E7;

    private static const NIGHT_BG       = 0x000000;
    private static const NIGHT_INK      = 0xFFFFFF;
    private static const NIGHT_MUTED    = 0xA1A1AA;
    private static const NIGHT_BORDER   = 0x3F3F46;
    private static const NIGHT_HAIRLINE = 0x27272A;

    // Per-frame palette and scale (set at the start of onUpdate) so helpers stay
    // under the 9-argument method limit of API 3.x devices.
    private var _bg as Number = DAY_BG;
    private var _ink as Number = DAY_INK;
    private var _muted as Number = DAY_MUTED;
    private var _border as Number = DAY_BORDER;
    private var _sx as Float = 1.0f;
    private var _sy as Float = 1.0f;

    public function initialize() {
        DataField.initialize();
        var zones = loadCyclingHrZones();
        _engine = new BlockTrackerEngine(zones);
    }

    private function loadCyclingHrZones() as Array<Number> {
        var fallback = [100, 132, 150, 165, 178, 195] as Array<Number>;
        if (UserProfile has :getHeartRateZones) {
            var z = UserProfile.getHeartRateZones(UserProfile.HR_ZONE_SPORT_BIKING);
            if (z != null && z.size() >= 6) {
                return z;
            }
        }
        return fallback;
    }

    public function scrollHistory(delta as Number) as Void {
        _engine.scrollBy(delta);
    }

    public function onWorkoutStarted() as Void {
        _engine.onWorkoutStarted();
    }

    public function onWorkoutStepComplete() as Void {
        _engine.onWorkoutStepComplete();
    }

    public function onTimerReset() as Void {
        _engine.resetAll();
    }

    public function compute(info as Activity.Info) as Void {
        if (info.timerState != null && info.timerState == Activity.TIMER_STATE_ON) {
            var p = (info has :currentPower) ? info.currentPower : null;
            var hr = (info has :currentHeartRate) ? info.currentHeartRate : null;
            var cad = (info has :currentCadence) ? info.currentCadence : null;
            _engine.tick(p, hr, cad);
        }
    }

    public function onUpdate(dc as Graphics.Dc) as Void {
        var w = dc.getWidth();
        var h = dc.getHeight();
        lastWidth = w;
        lastHeight = h;

        var sx = w / 246.0f;
        var sy = h / 322.0f;

        var isNight = (getBackgroundColor() == Graphics.COLOR_BLACK);
        var bg       = isNight ? NIGHT_BG : DAY_BG;
        var ink      = isNight ? NIGHT_INK : DAY_INK;
        var muted    = isNight ? NIGHT_MUTED : DAY_MUTED;
        var border   = isNight ? NIGHT_BORDER : DAY_BORDER;
        var hairline = isNight ? NIGHT_HAIRLINE : DAY_HAIRLINE;
        _bg = bg;
        _ink = ink;
        _muted = muted;
        _border = border;
        _sx = sx;
        _sy = sy;

        dc.setColor(bg, bg);
        dc.clear();

        var live = _engine.getLiveMetrics();
        var disp = _engine.getDisplayContext();

        // 1. TOP CARD: LAP TIMER (5..241, 5..69)
        drawCardBox(dc, px(5, sx), py(5, sy), px(236, sx), py(64, sy), px(7, sx), bg, border);

        var stepLabel = live[:stepLabel] as String;
        var targetText = live[:targetText] as String;
        var lblFont = Graphics.FONT_XTINY;
        dc.setColor(muted, Graphics.COLOR_TRANSPARENT);
        dc.drawText(px(13, sx), py(10, sy), lblFont, stepLabel, Graphics.TEXT_JUSTIFY_LEFT);
        var leftW = dc.getTextWidthInPixels(stepLabel, lblFont);

        if (targetText.length() > 0) {
            var maxTargetW = px(218, sx) - leftW - px(8, sx);
            if (maxTargetW < px(76, sx)) {
                maxTargetW = px(76, sx);
            }
            var tgtFont = pickTextFont(dc, targetText, maxTargetW);
            dc.setColor(muted, Graphics.COLOR_TRANSPARENT);
            dc.drawText(px(233, sx), py(10, sy), tgtFont, targetText, Graphics.TEXT_JUSTIFY_RIGHT);
        }

        var timerStr = live[:timerStr] as String;
        var timerFont = pickNumberFont(dc, timerStr, px(216, sx), py(40, sy));
        dc.setColor(ink, Graphics.COLOR_TRANSPARENT);
        dc.drawText(px(123, sx), py(45, sy), timerFont, timerStr, Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);

        // 2. MIDDLE ROW: 3 EQUAL 76px CARDS (5..81, 85..161, 165..241; y=73..133)
        var hasData = live[:hasData] as Boolean;
        var avgWStr = hasData ? (live[:avgW] as Number).toString() : "--";
        var avgHRStr = hasData ? (live[:avgHR] as Number).toString() : "--";
        var avgRPMStr = hasData ? (live[:avgRPM] as Number).toString() : "--";

        drawMetricCard(dc, px(5, sx), py(73, sy), px(76, sx), py(60, sy),
            "AVG W", "", avgWStr, live[:powerStatus] as Number);

        var hrBadge = "";
        if (hasData) {
            hrBadge = "Z" + _engine.getHrZone(live[:avgHR] as Number).toString();
        }
        drawMetricCard(dc, px(85, sx), py(73, sy), px(76, sx), py(60, sy),
            "AVG HR", hrBadge, avgHRStr, live[:hrStatus] as Number);

        drawMetricCard(dc, px(165, sx), py(73, sy), px(76, sx), py(60, sy),
            "AVG RPM", "", avgRPMStr, live[:cadStatus] as Number);

        // 3. BOTTOM CARD: SMART BLOCK TRACKER (5..241, 139..317)
        drawCardBox(dc, px(5, sx), py(139, sy), px(236, sx), py(178, sy), px(7, sx), bg, border);

        var rows = disp[:rows] as Array<Dictionary>;
        var canScroll = (rows.size() > 6);
        var hdrLeft = disp[:headerLeft] as String;
        var hdrRight = disp[:headerRight] as String;

        var hdrLeftFont = pickTextFont(dc, hdrLeft, px(120, sx));
        dc.setColor(ink, Graphics.COLOR_TRANSPARENT);
        dc.drawText(px(13, sx), py(151, sy), hdrLeftFont, hdrLeft, Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER);
        var hdrLeftW = dc.getTextWidthInPixels(hdrLeft, hdrLeftFont);

        var rightX = px(233, sx);
        if (canScroll) {
            drawScrollArrows(dc, px(225, sx), py(151, sy), sx, sy, muted);
            rightX = px(215, sx);
        }
        if (hdrRight.length() > 0) {
            var maxHdrRightW = rightX - (px(13, sx) + hdrLeftW + px(6, sx));
            if (maxHdrRightW < px(55, sx)) {
                maxHdrRightW = px(55, sx);
            }
            var hdrRightFont = pickTextFont(dc, hdrRight, maxHdrRightW);
            dc.setColor(muted, Graphics.COLOR_TRANSPARENT);
            dc.drawText(rightX, py(151, sy), hdrRightFont, hdrRight, Graphics.TEXT_JUSTIFY_RIGHT | Graphics.TEXT_JUSTIFY_VCENTER);
        }

        // Hairline divider
        dc.setPenWidth(1);
        dc.setColor(hairline, Graphics.COLOR_TRANSPARENT);
        dc.drawLine(px(11, sx), py(161, sy), px(235, sx), py(161, sy));

        // Centered Column Header Row (W | HR | RPM at x = 61, 125, 189; y = 171)
        dc.setColor(muted, Graphics.COLOR_TRANSPARENT);
        dc.drawText(px(61, sx), py(171, sy), Graphics.FONT_XTINY, "W", Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
        dc.drawText(px(125, sx), py(171, sy), Graphics.FONT_XTINY, "HR", Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
        dc.drawText(px(189, sx), py(171, sy), Graphics.FONT_XTINY, "RPM", Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);

        if (rows.size() == 0) {
            var emptyText = disp[:emptyText] as String;
            dc.setColor(muted, Graphics.COLOR_TRANSPARENT);
            dc.drawText(px(125, sx), py(246, sy), Graphics.FONT_XTINY, emptyText, Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
            return;
        }

        var maxOff = rows.size() - 6;
        if (maxOff < 0) { maxOff = 0; }
        var off = _engine.scrollOffset;
        if (off < 0) { off = 0; }
        if (off > maxOff) { off = maxOff; }

        var count = rows.size() - off;
        if (count > 6) { count = 6; }

        var rowFont = Graphics.FONT_TINY;
        var rowH = py(18, sy);
        if (dc.getFontHeight(rowFont) > rowH - 2) {
            rowFont = Graphics.FONT_XTINY;
        }

        for (var i = 0; i < count; i++) {
            var row = rows[off + i];
            var ry = py(182 + i * 21.5f, sy);
            var cy = ry + (rowH / 2);

            // Progressive index on left
            dc.setColor(muted, Graphics.COLOR_TRANSPARENT);
            dc.drawText(px(24, sx), cy, Graphics.FONT_XTINY, (row[:index] as Number).toString(), Graphics.TEXT_JUSTIFY_RIGHT | Graphics.TEXT_JUSTIFY_VCENTER);

            // 3-column monochrome pill (x=29..221, width=192 -> 20px right padding)
            var pillX = px(29, sx);
            var pillW = px(192, sx);
            var pillR = px(4, sx);
            dc.setColor(bg, Graphics.COLOR_TRANSPARENT);
            dc.fillRoundedRectangle(pillX, ry, pillW, rowH, pillR);
            dc.setPenWidth(1);
            dc.setColor(border, Graphics.COLOR_TRANSPARENT);
            dc.drawRoundedRectangle(pillX, ry, pillW, rowH, pillR);

            // Internal vertical dividers
            dc.setColor(hairline, Graphics.COLOR_TRANSPARENT);
            dc.drawLine(px(93, sx), ry + py(3, sy), px(93, sx), ry + rowH - py(3, sy));
            dc.drawLine(px(157, sx), ry + py(3, sy), px(157, sx), ry + rowH - py(3, sy));

            // Row metric values
            dc.setColor(ink, Graphics.COLOR_TRANSPARENT);
            dc.drawText(px(61, sx), cy, rowFont, (row[:avgW] as Number).toString(), Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
            dc.drawText(px(125, sx), cy, rowFont, (row[:avgHR] as Number).toString(), Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
            dc.drawText(px(189, sx), cy, rowFont, (row[:avgRPM] as Number).toString(), Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
        }
    }

    private function drawMetricCard(
        dc as Graphics.Dc,
        x as Number, y as Number, w as Number, h as Number,
        title as String, badge as String, valStr as String,
        status as Number
    ) as Void {
        var sx = _sx;
        var sy = _sy;
        var border = _border;
        var fillColor = _bg;
        var valInk = _ink;
        var titleInk = _muted;

        if (status == BlockTrackerEngine.STATUS_LOW) {
            fillColor = COLOR_BLUE;
            valInk = 0x000000;
            titleInk = 0x000000;
        } else if (status == BlockTrackerEngine.STATUS_IN) {
            fillColor = COLOR_GREEN;
            valInk = 0x000000;
            titleInk = 0x000000;
        } else if (status == BlockTrackerEngine.STATUS_HIGH) {
            fillColor = COLOR_RED;
            valInk = 0x000000;
            titleInk = 0x000000;
        }

        drawCardBox(dc, x, y, w, h, px(7, sx), fillColor, border);

        dc.setColor(titleInk, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x + px(6, sx), y + py(5, sy), Graphics.FONT_XTINY, title, Graphics.TEXT_JUSTIFY_LEFT);

        if (badge.length() > 0) {
            var badgeX = (status != BlockTrackerEngine.STATUS_NONE) ? (x + w - px(14, sx)) : (x + w - px(5, sx));
            dc.setColor(valInk, Graphics.COLOR_TRANSPARENT);
            dc.drawText(badgeX, y + py(5, sy), Graphics.FONT_XTINY, badge, Graphics.TEXT_JUSTIFY_RIGHT);
        }

        if (status != BlockTrackerEngine.STATUS_NONE) {
            drawStatusGlyph(dc, x + w - px(9, sx), y + py(11, sy), sx, sy, status, valInk);
        }

        var valFont = pickNumberFont(dc, valStr, w - px(10, sx), py(32, sy));
        dc.setColor(valInk, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x + (w / 2), y + py(37, sy), valFont, valStr, Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
    }

    private function drawCardBox(
        dc as Graphics.Dc,
        x as Number, y as Number, w as Number, h as Number, r as Number,
        fillColor as Number, borderColor as Number
    ) as Void {
        dc.setColor(fillColor, Graphics.COLOR_TRANSPARENT);
        dc.fillRoundedRectangle(x, y, w, h, r);
        dc.setPenWidth(1);
        dc.setColor(borderColor, Graphics.COLOR_TRANSPARENT);
        dc.drawRoundedRectangle(x, y, w, h, r);
    }

    private function drawStatusGlyph(
        dc as Graphics.Dc,
        cx as Number, cy as Number,
        sx as Float, sy as Float,
        status as Number, color as Number
    ) as Void {
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        if (status == BlockTrackerEngine.STATUS_IN) {
            dc.setPenWidth(2);
            dc.drawLine(cx - px(4, sx), cy, cx - px(1, sx), cy + py(3, sy));
            dc.drawLine(cx - px(1, sx), cy + py(3, sy), cx + px(4, sx), cy - py(3, sy));
            dc.setPenWidth(1);
        } else if (status == BlockTrackerEngine.STATUS_LOW) {
            dc.fillPolygon([
                [cx - px(4, sx), cy - py(3, sy)],
                [cx + px(4, sx), cy - py(3, sy)],
                [cx, cy + py(3, sy)]
            ]);
        } else if (status == BlockTrackerEngine.STATUS_HIGH) {
            dc.fillPolygon([
                [cx, cy - py(3, sy)],
                [cx + px(4, sx), cy + py(3, sy)],
                [cx - px(4, sx), cy + py(3, sy)]
            ]);
        }
    }

    private function drawScrollArrows(
        dc as Graphics.Dc,
        cx as Number, cy as Number,
        sx as Float, sy as Float,
        color as Number
    ) as Void {
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        // Up triangle
        dc.fillPolygon([
            [cx - px(4, sx), cy - py(3, sy)],
            [cx - px(1, sx), cy + py(2, sy)],
            [cx - px(7, sx), cy + py(2, sy)]
        ]);
        // Down triangle
        dc.fillPolygon([
            [cx + px(1, sx), cy - py(2, sy)],
            [cx + px(7, sx), cy - py(2, sy)],
            [cx + px(4, sx), cy + py(3, sy)]
        ]);
    }

    private function pickNumberFont(dc as Graphics.Dc, text as String, maxW as Number, maxH as Number) as Graphics.FontType {
        var fonts = [
            Graphics.FONT_NUMBER_THAI_HOT,
            Graphics.FONT_NUMBER_HOT,
            Graphics.FONT_NUMBER_MEDIUM,
            Graphics.FONT_NUMBER_MILD,
            Graphics.FONT_LARGE,
            Graphics.FONT_MEDIUM,
            Graphics.FONT_SMALL
        ] as Array<Graphics.FontType>;
        for (var i = 0; i < fonts.size(); i++) {
            var f = fonts[i];
            if (dc.getTextWidthInPixels(text, f) <= maxW && dc.getFontHeight(f) <= maxH) {
                return f;
            }
        }
        return Graphics.FONT_SMALL;
    }

    private function pickTextFont(dc as Graphics.Dc, text as String, maxW as Number) as Graphics.FontType {
        var fonts = [Graphics.FONT_SMALL, Graphics.FONT_TINY, Graphics.FONT_XTINY] as Array<Graphics.FontType>;
        for (var i = 0; i < fonts.size(); i++) {
            var f = fonts[i];
            if (dc.getTextWidthInPixels(text, f) <= maxW) {
                return f;
            }
        }
        return Graphics.FONT_XTINY;
    }

    private function px(v as Float or Number, sx as Float) as Number {
        return Math.round(v * sx).toNumber();
    }

    private function py(v as Float or Number, sy as Float) as Number {
        return Math.round(v * sy).toNumber();
    }
}
