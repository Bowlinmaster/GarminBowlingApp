import Toybox.Application;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.WatchUi;

class BowlingWhatsNewView extends WatchUi.View {
    private var _noticeId as Number or Null;

    function initialize(noticeId as Number or Null) {
        WatchUi.View.initialize();
        _noticeId = noticeId;
    }

    function onShow() as Void {
        if (_noticeId != null) {
            try {
                Application.Storage.setValue(BOWLING_WHATS_NEW_STORAGE_KEY, _noticeId);
            } catch (ex) {
                // Keep the menu accessible if the watch cannot save the marker.
            }
        }
    }

    function onUpdate(dc as Dc) as Void {
        var x = dc.getWidth() / 2;
        var y = dc.getHeight() / 2;
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
        dc.clear();
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        var align = Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER;
        var height = dc.getHeight();
        dc.drawText(x, y - 54 * height / 280, Graphics.FONT_SMALL, bowlingString(Rez.Strings.WhatsNewTitle), align);
        dc.drawText(x, y - 12 * height / 280, Graphics.FONT_XTINY, bowlingString(Rez.Strings.WhatsNewPinEntry), align);
        dc.drawText(x, y + 13 * height / 280, Graphics.FONT_XTINY, bowlingString(Rez.Strings.WhatsNewEnablePinEntry), align);
        dc.drawText(x, y + 56 * height / 280, Graphics.FONT_XTINY, bowlingString(Rez.Strings.WhatsNewContinue), align);
    }
}

class BowlingWhatsNewDelegate extends WatchUi.BehaviorDelegate {
    private var _menu as Menu2 or Null;
    private var _delegate as Menu2InputDelegate or Null;

    function initialize(menu as Menu2 or Null, delegate as Menu2InputDelegate or Null) {
        WatchUi.BehaviorDelegate.initialize();
        _menu = menu;
        _delegate = delegate;
    }

    function onSelect() as Boolean {
        var menu = _menu;
        if (menu == null) {
            WatchUi.popView(WatchUi.SLIDE_IMMEDIATE);
        } else {
            WatchUi.switchToView(menu, _delegate, WatchUi.SLIDE_IMMEDIATE);
        }
        return true;
    }

    function onTap(event as ClickEvent) as Boolean {
        return onSelect();
    }

    function onBack() as Boolean {
        return onSelect();
    }
}
