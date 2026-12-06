import Toybox.Attention;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Timer;
import Toybox.WatchUi;

module Messaging {

enum MessageState {
    MESSAGE_SENDING,
    MESSAGE_SENT,
    MESSAGE_FAILED
}

const messageSentDisplayMs = 1500;

// Designed for 176x176 (Instinct 3); y values are scaled for other screens.
// On the Instinct the sub-window takes the top right corner (x >= 113, y <= 62).
function scaledY(value as Lang.Number, h as Lang.Number) as Lang.Number {
    return value * h / 176;
}

// One centered line that never runs into the cut corners at the bottom of the screen:
// above y=146 (of 176) the full width is usable, below it the line gets narrower.
function drawFittedLine(dc as Graphics.Dc, y as Lang.Number, font as Graphics.FontType, text as Lang.String) as Void {
    var w = dc.getWidth();
    var h = dc.getHeight();
    var maxWidth = w - 16;
    var cut = y - scaledY(146, h);
    if (cut > 0) {
        maxWidth -= cut * 2;
    }
    var fitted = Graphics.fitTextToArea(text, font, maxWidth, Graphics.getFontHeight(font), true);
    dc.drawText(w / 2, y, font, fitted, Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
}

// MARK: Confirmation

class ConfirmMessageView extends WatchUi.View {
    private var phone as Phone;
    private var text as Lang.String;

    function initialize(phone as Phone, text as Lang.String) {
        View.initialize();
        self.phone = phone;
        self.text = text;
    }

    function onUpdate(dc as Graphics.Dc) as Void {
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_BLACK);
        dc.clear();
        var w = dc.getWidth();
        var h = dc.getHeight();
        var cx = w / 2;
        var center = Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER;

        // Question, left of the sub-window.
        var title = Lang.format(loadIfResource(Rez.Strings.messageConfirmFormat), [getPhoneName(phone)]);
        var titleArea = Graphics.fitTextToArea(title, Graphics.FONT_XTINY, w * 100 / 176, scaledY(40, h), true);
        dc.drawText(w * 60 / 176, scaledY(38, h), Graphics.FONT_XTINY, titleArea, center);

        // Message body.
        dc.drawLine(14, scaledY(66, h), w - 14, scaledY(66, h));
        var body = Graphics.fitTextToArea(text, Graphics.FONT_SMALL, w - 24, scaledY(70, h), true);
        dc.drawText(cx, scaledY(102, h), Graphics.FONT_SMALL, body, center);
        dc.drawLine(24, scaledY(140, h), w - 24, scaledY(140, h));

        drawFittedLine(dc, scaledY(154, h), Graphics.FONT_XTINY, loadIfResource(Rez.Strings.messageConfirmHint));
    }
}

class ConfirmMessageDelegate extends WatchUi.BehaviorDelegate {
    private var phone as Phone;
    private var text as Lang.String;
    private var quickIndex as Lang.Number or Null;

    function initialize(phone as Phone, text as Lang.String, quickIndex as Lang.Number or Null) {
        BehaviorDelegate.initialize();
        self.phone = phone;
        self.text = text;
        self.quickIndex = quickIndex;
    }

    function onSelect() as Lang.Boolean {
        sendMessage(phone, text, quickIndex);
        return true;
    }

    function onBack() as Lang.Boolean {
        VT.popView(WatchUi.SLIDE_RIGHT);
        return true;
    }
}

// MARK: Status ("A enviar...", "SMS enviada", "Falha no envio")

class MessageStatusView extends WatchUi.View {
    private var state as MessageState = MESSAGE_SENDING;
    private var timer as Timer.Timer or Null;
    // Why sending failed, shown under "Falha no envio".
    private var reason as StringOrResource or Null;

    function initialize() {
        View.initialize();
    }

    // A failure is final: a late "sent" must not hide it.
    function setState(newState as MessageState) as Void {
        if (state == newState || state == MESSAGE_FAILED) {
            return;
        }
        state = newState;
        WatchUi.requestUpdate();
        if (newState == MESSAGE_SENT) {
            var t = new Timer.Timer();
            t.start(method(:leave), messageSentDisplayMs, false);
            timer = t;
        }
    }

    // Shows the failure (it stays until BACK) and vibrates, in case the user looked away.
    function setFailed(failureReason as StringOrResource or Null) as Void {
        stopTimer();
        reason = failureReason;
        if (state != MESSAGE_FAILED) {
            state = MESSAGE_FAILED;
            if (Attention has :vibrate) {
                Attention.vibrate([
                    new Attention.VibeProfile(100, 300),
                    new Attention.VibeProfile(0, 150),
                    new Attention.VibeProfile(100, 300)
                ]);
            }
        }
        WatchUi.requestUpdate();
    }

    // Returns to the contact list, unless the user already left this screen.
    function leave() as Void {
        timer = null;
        if (VT.topView() == self) {
            VT.popView(WatchUi.SLIDE_RIGHT);
        }
    }

    function onHide() as Void {
        stopTimer();
    }

    private function stopTimer() as Void {
        var t = timer;
        if (t != null) {
            t.stop();
            timer = null;
        }
    }

    function onUpdate(dc as Graphics.Dc) as Void {
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_BLACK);
        dc.clear();
        var w = dc.getWidth();
        var h = dc.getHeight();
        var cx = w / 2;
        var cy = scaledY(76, h);

        var message;
        switch (state) {
            case MESSAGE_SENT: {
                dc.setPenWidth(6);
                dc.drawLine(cx - 22, cy, cx - 6, cy + 16);
                dc.drawLine(cx - 6, cy + 16, cx + 24, cy - 16);
                dc.setPenWidth(1);
                message = Rez.Strings.messageSent;
                break;
            }
            case MESSAGE_FAILED: {
                dc.setPenWidth(6);
                dc.drawLine(cx - 18, cy - 18, cx + 18, cy + 18);
                dc.drawLine(cx - 18, cy + 18, cx + 18, cy - 18);
                dc.setPenWidth(1);
                message = Rez.Strings.messageFailed;
                var detail = reason;
                if (detail == null) {
                    detail = Rez.Strings.messageFailedHint;
                }
                // Up to two short lines, inside the narrowing bottom of the screen.
                var detailText = Graphics.fitTextToArea(loadIfResource(detail), Graphics.FONT_XTINY, w - 24,
                    Graphics.getFontHeight(Graphics.FONT_XTINY) * 2 + 6, true);
                dc.drawText(cx, scaledY(148, h), Graphics.FONT_XTINY, detailText,
                    Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
                break;
            }
            default: {
                dc.drawCircle(cx, cy, 20);
                message = Rez.Strings.messageSending;
                break;
            }
        }
        drawFittedLine(dc, scaledY(116, h), Graphics.FONT_MEDIUM, loadIfResource(message));
    }
}

class MessageStatusDelegate extends WatchUi.BehaviorDelegate {
    function initialize() {
        BehaviorDelegate.initialize();
    }

    function onBack() as Lang.Boolean {
        VT.popView(WatchUi.SLIDE_RIGHT);
        return true;
    }

    function onSelect() as Lang.Boolean {
        VT.popView(WatchUi.SLIDE_RIGHT);
        return true;
    }
}

}
